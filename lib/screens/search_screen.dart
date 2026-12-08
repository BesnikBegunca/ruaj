import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../services/youtube_service.dart';
import '../theme.dart';
import '../widgets/spotify.dart';
import 'player_screen.dart';

/// Ekrani "Kërko": kërkim i muzikës me pamjen e aplikacionit dhe shkarkim me një klik.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _Category {
  const _Category(this.title, this.query, this.color, this.icon);
  final String title;
  final String query;
  final Color color;
  final IconData icon;
}

const _categories = [
  _Category('Shqip', 'muzikë shqip hite', Color(0xFFDC148C), Icons.favorite_rounded),
  _Category('Pop', 'pop hits', Color(0xFF8D67AB), Icons.auto_awesome_rounded),
  _Category('Hip-Hop', 'hip hop hits', Color(0xFFBA5D07), Icons.mic_external_on_rounded),
  _Category('Rap shqip', 'rap shqip', Color(0xFF477D95), Icons.graphic_eq_rounded),
  _Category('Dasma', 'këngë dasme shqip', Color(0xFFE8115B), Icons.celebration_rounded),
  _Category('Lo-fi', 'lofi music', Color(0xFF148A08), Icons.nightlight_round),
  _Category('Rock', 'rock classics', Color(0xFFE13300), Icons.bolt_rounded),
  _Category('Relaks', 'relaxing music', Color(0xFF1E3264), Icons.spa_rounded),
];

class _SearchScreenState extends State<SearchScreen> {
  static const _recentKey = 'ruaj.recentSearches';

  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  List<String> _recent = [];
  String _query = '';
  List<SearchResult> _results = [];
  SearchPage? _page;
  bool _loading = false;
  bool _loadingMore = false;
  bool _noMore = false;
  Object? _error;
  int _searchToken = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _recent = p.getStringList(_recentKey) ?? []);
    });
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _saveRecent(String q) async {
    _recent = [q, ..._recent.where((e) => e.toLowerCase() != q.toLowerCase())].take(8).toList();
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_recentKey, _recent);
  }

  Future<void> _clearRecent() async {
    setState(() => _recent = []);
    final p = await SharedPreferences.getInstance();
    await p.remove(_recentKey);
  }

  Future<void> _search(String input, {bool remember = true}) async {
    final q = input.trim();
    if (q.isEmpty) return;
    _focus.unfocus();
    if (_ctrl.text != q) _ctrl.text = q;

    // Një lidhje e ngjitur: shkarkohet direkt.
    final id = YoutubeService.videoIdFromUrl(q);
    if (id != null) {
      DownloadManager.instance.quickDownload(id);
      _ctrl.clear();
      setState(() => _query = '');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('U shtua te Shkarkimet')));
      return;
    }

    final token = ++_searchToken;
    setState(() {
      _query = q;
      _loading = true;
      _error = null;
      _results = [];
      _page = null;
      _noMore = false;
    });
    if (remember) _saveRecent(q);
    try {
      final page = await YoutubeService.instance.search(q);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _page = page;
        _results = page.items;
        _loading = false;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (e) {
      if (!mounted || token != _searchToken) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final page = _page;
    if (page == null || _loadingMore || _noMore || _loading) return;
    final token = _searchToken;
    setState(() => _loadingMore = true);
    try {
      final next = await page.next();
      if (!mounted || token != _searchToken) return;
      setState(() {
        if (next == null || next.items.isEmpty) {
          _noMore = true;
        } else {
          final seen = _results.map((e) => e.id).toSet();
          _results = [..._results, ...next.items.where((e) => !seen.contains(e.id))];
          _page = next;
        }
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _clearSearch() {
    _ctrl.clear();
    _searchToken++;
    setState(() {
      _query = '';
      _results = [];
      _page = null;
      _error = null;
      _loading = false;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) _search(text, remember: YoutubeService.videoIdFromUrl(text) == null);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    final searchField = TextField(
      controller: _ctrl,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      onSubmitted: _search,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w600),
      cursorColor: Colors.black,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search, color: Colors.black87, size: 26),
        suffixIcon: _ctrl.text.isNotEmpty
            ? IconButton(
                tooltip: 'Pastro',
                onPressed: _clearSearch,
                icon: const Icon(Icons.close, color: Colors.black87),
              )
            : IconButton(
                tooltip: 'Ngjit lidhjen',
                onPressed: _paste,
                icon: const Icon(Icons.content_paste_rounded, color: Colors.black54, size: 20),
              ),
        hintText: 'Këngë, artistë ose lidhje',
        hintStyle: const TextStyle(color: Color(0xFF535353), fontWeight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
      ),
    );

    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 0),
          sliver: const SliverToBoxAdapter(child: PageHeader('Kërko')),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedSearch(child: searchField),
        ),
        if (_query.isEmpty) ..._browse() else ..._resultsSlivers(),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  // ---- Pa kërkim: kërkimet e fundit + kategoritë ----
  List<Widget> _browse() => [
        if (_recent.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Kërkimet e fundit', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: _clearRecent,
                    style: TextButton.styleFrom(foregroundColor: RuajColors.muted),
                    child: const Text('Pastro'),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _recent) PillChip(label: r, selected: false, onTap: () => _search(r)),
                ],
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text('Shfleto sipas zhanrit', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(
            itemCount: _categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 100,
            ),
            itemBuilder: (context, i) {
              final c = _categories[i];
              return Material(
                color: c.color,
                borderRadius: BorderRadius.circular(6),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _search(c.query, remember: false),
                  child: Stack(
                    children: [
                      Positioned(
                        left: 12,
                        top: 12,
                        right: 40,
                        child: Text(c.title,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                      Positioned(
                        right: -10,
                        bottom: -8,
                        child: Transform.rotate(
                          angle: 0.42,
                          child: Icon(c.icon, size: 64, color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ];

  // ---- Rezultatet ----
  List<Widget> _resultsSlivers() {
    if (_loading) {
      return const [
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.only(top: 64), child: Center(child: CircularProgressIndicator())),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
            child: Column(
              children: [
                const Icon(Icons.wifi_off_rounded, size: 48, color: RuajColors.muted),
                const SizedBox(height: 12),
                const Text('Kërkimi nuk u krye', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Kontrollo internetin dhe provo përsëri.', style: TextStyle(color: RuajColors.muted)),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: () => _search(_query, remember: false), child: const Text('Provo përsëri')),
              ],
            ),
          ),
        ),
      ];
    }
    if (_results.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
            child: Column(
              children: [
                Text('Nuk u gjet asgjë për "$_query"',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Provo me fjalë të tjera.', style: TextStyle(color: RuajColors.muted)),
              ],
            ),
          ),
        ),
      ];
    }
    return [
      const SliverToBoxAdapter(child: SizedBox(height: 8)),
      SliverList.builder(
        itemCount: _results.length,
        itemBuilder: (context, i) => _ResultRow(result: _results[i]),
      ),
      if (_loadingMore)
        const SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        ),
    ];
  }
}

class _PinnedSearch extends SliverPersistentHeaderDelegate {
  _PinnedSearch({required this.child});
  final Widget child;

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: RuajColors.bg,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedSearch old) => old.child != child;
}

/// Rresht rezultati: kopertinë, titull, artist • kohëzgjatje, butoni i shkarkimit.
class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.result});
  final SearchResult result;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final m = DownloadManager.instance;
        DownloadItem? active;
        DownloadItem? done;
        for (final e in m.items) {
          if (e.videoId != result.id) continue;
          if (e.isActive) active ??= e;
          if (e.isDone) done ??= e;
        }

        Widget trailing;
        if (active != null) {
          trailing = SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  value: active.totalBytes == 0 ? null : active.progress,
                  backgroundColor: RuajColors.track,
                ),
              ),
            ),
          );
        } else if (done != null) {
          trailing = const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.check_circle_rounded, color: RuajColors.accent, size: 28),
          );
        } else {
          trailing = IconButton(
            tooltip: 'Shkarko',
            onPressed: () => m.quickDownload(result.id, titleHint: result.title),
            icon: const Icon(Icons.arrow_circle_down_outlined, color: RuajColors.text, size: 28),
          );
        }

        final ready = done;
        return InkWell(
          onTap: () {
            if (ready != null) {
              openItem(context, ready, music: DownloadManager.isMusic(ready));
            } else if (active == null) {
              m.quickDownload(result.id, titleHint: result.title);
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.network(
                    result.thumb,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const RingArt(size: 56),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ready != null ? RuajColors.accent : RuajColors.text,
                          )),
                      const SizedBox(height: 3),
                      Text(
                        [result.author, formatDuration(result.duration)].where((e) => e.isNotEmpty).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: RuajColors.muted),
                      ),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        );
      },
    );
  }
}
