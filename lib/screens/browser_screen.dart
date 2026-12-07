import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/youtube_service.dart';
import '../theme.dart';
import '../widgets/download_sheet.dart';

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
  String? _announcedId;
  int _progress = 0;
  bool _canGoBack = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(RuajColors.bg)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: _onUrl,
        onPageFinished: _onUrl,
        onUrlChange: (c) => _onUrl(c.url),
      ))
      ..loadRequest(Uri.parse(_home));
    _urlCtrl.text = _displayUrl(_home);
    // YouTube është aplikacion "single-page": kontrollojmë URL-në edhe periodikisht.
    _poll = Timer.periodic(const Duration(seconds: 1), (_) async {
      final u = await _web.currentUrl();
      _onUrl(u);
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
    if (id != null && id != _announcedId && !isCupertino(context)) {
      _announcedId = id;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text('U gjet 1 video në këtë faqe'),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
          action: SnackBarAction(label: 'Shiko', onPressed: _openSheet),
        ));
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
    showDownloadSheet(context, id);
  }

  void _openSheet() {
    final id = _videoId;
    if (id != null) showDownloadSheet(context, id);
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
          right: 16,
          bottom: 16,
          child: AnimatedScale(
            scale: _videoId != null ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: ios ? _iosButton() : _androidFab(),
          ),
        ),
      ],
    );
  }

  Widget _iosButton() => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: CupertinoButton(
          color: RuajColors.accent,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.fromLTRB(18, 14, 22, 14),
          onPressed: _openSheet,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.arrow_down_to_line, color: RuajColors.onAccent, size: 20),
              SizedBox(width: 8),
              Text('Shkarko', style: TextStyle(color: RuajColors.onAccent, fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Widget _androidFab() => FloatingActionButton.extended(
        heroTag: 'dl',
        onPressed: _openSheet,
        backgroundColor: RuajColors.accent,
        foregroundColor: RuajColors.onAccent,
        icon: const Icon(Icons.download),
        label: const Text('Shkarko', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      );
}
