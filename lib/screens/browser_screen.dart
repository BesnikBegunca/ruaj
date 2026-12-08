import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/download_item.dart';
import '../services/youtube_service.dart';
import '../theme.dart';
import '../main.dart';
import '../services/download_manager.dart';

const _home = 'https://m.youtube.com';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  late final WebViewController _web;
  final _urlCtrl = TextEditingController();
  final _focus = FocusNode();
  String _url = _home;
  String? _videoId;
  String? _prefetchId;
  VideoDetails? _info;
  int _progress = 0;
  bool _canGoBack = false;
  Timer? _poll;

  String? _themeJs;

  /// Shton stilin e gjelbër/të errët në faqen e YouTube (vetëm brenda Ruaj).
  Future<void> _applyTheme() async {
    final js = _themeJs ?? await _buildThemeJs();
    _themeJs = js;
    try {
      await _web.runJavaScript(js);
    } catch (_) {}
  }

  static Future<String> _buildThemeJs() async {
    final css = await rootBundle.loadString('assets/web/youtube_theme.css');
    final encoded = jsonEncode(css);
    return '''(function(){
      try {
        var s = document.getElementById('ruaj-theme');
        if (!s) {
          s = document.createElement('style');
          s.id = 'ruaj-theme';
          (document.head || document.documentElement).appendChild(s);
        }
        if (s.textContent.length === 0) s.textContent = $encoded;
        document.documentElement.setAttribute('dark', 'true');
      } catch (e) {}
    })();''';
  }

  @override
  void initState() {
    super.initState();
    // Tema e errët e YouTube (PREF f6=400) para se të hapet faqja.
    WebViewCookieManager().setCookie(const WebViewCookie(
      name: 'PREF',
      value: 'f6=400',
      domain: '.youtube.com',
      path: '/',
    ));
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF121212))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: (u) {
          _onUrl(u);
          _applyTheme();
        },
        onPageFinished: (u) {
          _onUrl(u);
          _applyTheme();
        },
        onUrlChange: (c) => _onUrl(c.url),
      ))
      ..loadRequest(Uri.parse(_home));
    _urlCtrl.text = _displayUrl(_home);
    // YouTube është aplikacion "single-page": kontrollojmë URL-në edhe periodikisht.
    _poll = Timer.periodic(const Duration(seconds: 1), (_) async {
      final u = await _web.currentUrl();
      _onUrl(u);
      _applyTheme(); // YouTube rindërton faqen; sigurohemi që stili mbetet.
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _urlCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _displayUrl(String u) {
    final uri = Uri.tryParse(u);
    return uri?.host.isNotEmpty == true ? uri!.host : u;
  }

  Future<void> _onUrl(String? u) async {
    if (u == null || !mounted) return;
    final back = await _web.canGoBack();
    final id = YoutubeService.videoIdFromUrl(u);
    if (!mounted) return;
    if (u != _url || id != _videoId || back != _canGoBack) {
      setState(() {
        _url = u;
        _videoId = id;
        _canGoBack = back;
        if (!_focus.hasFocus) _urlCtrl.text = _displayUrl(u);
      });
    }
    if (id != null && id != _prefetchId) {
      _prefetchId = id;
      _info = YoutubeService.instance.cached(id);
      // Merr formatet që tani, që paneli "Shkarko si" të hapet pa pritur.
      YoutubeService.instance.details(id).then((d) {
        if (mounted && _videoId == id) setState(() => _info = d);
      }, onError: (Object _) {});
    }
  }

  void _go(String input) {
    final t = input.trim();
    if (t.isEmpty) return;
    Uri uri;
    if (t.startsWith('http://') || t.startsWith('https://')) {
      uri = Uri.parse(t);
    } else if (t.contains('.') && !t.contains(' ')) {
      uri = Uri.parse('https://$t');
    } else {
      uri = Uri.parse('https://m.youtube.com/results?search_query=${Uri.encodeQueryComponent(t)}');
    }
    _focus.unfocus();
    _web.loadRequest(uri);
  }

  Future<void> _pasteLink() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final id = YoutubeService.videoIdFromUrl(text.trim());
    if (!mounted) return;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nuk ka lidhje videoje në clipboard')),
      );
      return;
    }
    DownloadManager.instance.quickDownload(id, titleHint: YoutubeService.instance.cached(id)?.title);
    AppShell.of(context).goTo(1);
  }

  /// Shkarkon menjëherë videon e hapur (pa panel zgjedhjeje).
  Future<void> _download() async {
    final id = _videoId;
    if (id == null) return;
    var title = YoutubeService.instance.cached(id)?.title;
    if (title == null) {
      final t = await _web.getTitle();
      title = t?.replaceAll(RegExp(r'\s*-\s*YouTube\s*$'), '').trim();
    }
    DownloadManager.instance.quickDownload(id, titleHint: title);
  }

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final top = MediaQuery.paddingOf(context).top;

    final urlBar = Container(
      height: ios ? 40 : 48,
      decoration: BoxDecoration(
        color: RuajColors.surface2,
        borderRadius: BorderRadius.circular(ios ? 12 : 24),
      ),
      padding: EdgeInsets.only(left: ios ? 12 : 16, right: 4),
      child: Row(
        children: [
          Icon(ios ? CupertinoIcons.lock_fill : Icons.lock_outline, size: 15, color: RuajColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _urlCtrl,
              focusNode: _focus,
              style: const TextStyle(fontSize: 15, color: RuajColors.text),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Kërko ose shkruaj adresën',
                hintStyle: TextStyle(color: RuajColors.muted),
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              onTap: () => _urlCtrl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtrl.text.length),
              onSubmitted: _go,
            ),
          ),
          IconButton(
            tooltip: 'Rifresko',
            onPressed: () => _web.reload(),
            icon: Icon(ios ? CupertinoIcons.arrow_clockwise : Icons.refresh, size: 18, color: RuajColors.muted),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        Column(
          children: [
            SizedBox(height: top + (ios ? 6 : 8)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: ios ? 4 : 12),
              child: Row(
                children: [
                  if (ios)
                    IconButton(
                      tooltip: 'Mbrapa',
                      onPressed: _canGoBack ? () => _web.goBack() : null,
                      icon: const Icon(CupertinoIcons.chevron_back),
                    ),
                  Expanded(child: urlBar),
                  IconButton(
                    tooltip: 'Ngjit lidhjen',
                    onPressed: _pasteLink,
                    icon: Icon(ios ? CupertinoIcons.doc_on_clipboard : Icons.content_paste),
                  ),
                  if (!ios)
                    IconButton(
                      tooltip: 'Kreu',
                      onPressed: () => _web.loadRequest(Uri.parse(_home)),
                      icon: const Icon(Icons.home_outlined),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 2,
              child: _progress < 100
                  ? LinearProgressIndicator(value: _progress / 100, minHeight: 2)
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: PopScope(
                canPop: !_canGoBack,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) _web.goBack();
                },
                child: WebViewWidget(controller: _web),
              ),
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: AnimatedSlide(
            offset: _videoId != null ? Offset.zero : const Offset(0, 2),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _downloadBar(ios),
          ),
        ),
      ],
    );
  }

  /// Butoni "Shkarko" me gjerësi të plotë dhe madhësinë në MB.
  /// Një klik = shkarkim i menjëhershëm; kur po shkarkohet, të çon te Shkarkimet.
  Widget _downloadBar(bool ios) {
    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final id = _videoId;
        final m = DownloadManager.instance;
        final busy = id != null && m.active.any((e) => e.videoId == id);
        final saved = id != null && m.done.any((e) => e.videoId == id);
        final info = _info != null && _info!.id == id ? _info : null;
        final opt = info == null ? null : (defaultOption(info, MediaKind.video) ?? defaultOption(info, MediaKind.audio));

        String label;
        IconData icon;
        if (busy) {
          label = 'Po shkarkohet… · Shiko';
          icon = ios ? CupertinoIcons.arrow_down_circle : Icons.downloading;
        } else if (saved) {
          label = 'E shkarkuar · Shkarko përsëri';
          icon = ios ? CupertinoIcons.checkmark_alt : Icons.download_done;
        } else {
          label = opt == null ? 'Shkarko' : 'Shkarko · ${formatBytes(opt.bytes)}';
          icon = ios ? CupertinoIcons.arrow_down_to_line : Icons.download;
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 8))],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: id == null ? null : (busy ? () => AppShell.of(context).goTo(1) : _download),
              style: FilledButton.styleFrom(
                backgroundColor: busy ? RuajColors.accentContainer : RuajColors.accent,
                foregroundColor: busy ? RuajColors.onAccentContainer : RuajColors.onAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              icon: Icon(icon, size: 22),
              label: Text(label),
            ),
          ),
        );
      },
    );
  }
}
