import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../config.dart';
import '../main.dart';
import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
import '../widgets/spotify.dart';
import 'player_screen.dart';

/// "Kërko" në versionin për App Store / Google Play: i njëjti UI,
/// por muzika vjen nga skedarët e përdoruesit ose nga lidhje direkte skedarësh.
class LibrarySearchScreen extends StatefulWidget {
  const LibrarySearchScreen({super.key});

  @override
  State<LibrarySearchScreen> createState() => _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends State<LibrarySearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  static bool _isLink(String s) {
    final u = Uri.tryParse(s.trim());
    return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _submit(String input) async {
    final t = input.trim();
    if (t.isEmpty) return;
    if (_isLink(t)) {
      _focus.unfocus();
      DownloadManager.instance.downloadFromUrl(Uri.parse(t));
      _ctrl.clear();
      setState(() => _query = '');
      AppShell.of(context).goTo(1); // shfaqet te Muzika → "Po shkarkohen"
      return;
    }
    _focus.unfocus();
  }

  Future<void> _importFiles() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: Platform.isIOS ? FileType.custom : FileType.audio,
        allowedExtensions: Platform.isIOS ? kAudioExtensions : null,
      );
      if (picked.isEmpty) return;
      // Kopjo përkohësisht (funksionon edhe për skedarët nga iCloud/Drive), pastaj importo.
      final tmp = await getTemporaryDirectory();
      final files = <({String path, String name})>[];
      for (final f in picked) {
        final t = File('${tmp.path}/${DateTime.now().microsecondsSinceEpoch}-${f.name}');
        final sink = t.openWrite();
        await sink.addStream(f.readAsByteStream());
        await sink.close();
        files.add((path: t.path, name: f.name));
      }
      final n = await DownloadManager.instance.importFiles(files);
      for (final f in files) {
        try {
          File(f.path).deleteSync();
        } catch (_) {}
      }
      if (!mounted) return;
      if (n == 0) {
        _snack('Nuk u shtua asnjë këngë');
      } else {
        _snack(n == 1 ? 'U shtua 1 këngë' : 'U shtuan $n këngë');
        AppShell.of(context).goTo(1);
      }
    } catch (e) {
      if (mounted) _snack('Skedarët nuk u hapën');
    }
  }

  Future<void> _pasteLink() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (_isLink(text)) {
      await _submit(text);
    } else {
      _ctrl.clear();
      _focus.requestFocus();
      if (mounted) _snack('Ngjit këtu lidhjen e një skedari mp3 ose m4a');
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    final searchField = TextField(
      controller: _ctrl,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      onSubmitted: _submit,
      onChanged: (v) => setState(() => _query = v.trim()),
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
                onPressed: () {
                  _ctrl.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close, color: Colors.black87),
              )
            : IconButton(
                tooltip: 'Ngjit lidhjen',
                onPressed: _pasteLink,
                icon: const Icon(Icons.content_paste_rounded, color: Colors.black54, size: 20),
              ),
        hintText: 'Këngë, artistë ose lidhje skedari',
        hintStyle: const TextStyle(color: Color(0xFF535353), fontWeight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
      ),
    );

    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final all = DownloadManager.instance.music;
        final q = _query.toLowerCase();
        final matches = q.isEmpty || _isLink(_query)
            ? <DownloadItem>[]
            : all.where((e) => e.title.toLowerCase().contains(q) || e.author.toLowerCase().contains(q)).toList();

        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, top + 8, 16, 0),
              sliver: const SliverToBoxAdapter(child: PageHeader('Kërko')),
            ),
            SliverPersistentHeader(pinned: true, delegate: _PinnedField(child: searchField)),
            if (q.isEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: [
                      _ActionRow(
                        icon: Icons.folder_open_rounded,
                        title: 'Importo nga Files',
                        subtitle: 'iCloud, Google Drive, telefoni',
                        onTap: _importFiles,
                      ),
                      _ActionRow(
                        icon: Icons.link_rounded,
                        title: 'Shkarko nga lidhja',
                        subtitle: 'Ngjit lidhjen e një skedari mp3 ose m4a',
                        onTap: _pasteLink,
                      ),
                    ],
                  ),
                ),
              ),
              if (all.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Text('Shtuar së fundi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ),
                SliverList.builder(
                  itemCount: all.length.clamp(0, 6),
                  itemBuilder: (context, i) => _LibraryRow(item: all[i]),
                ),
              ],
            ] else if (_isLink(_query))
              SliverToBoxAdapter(
                child: _ActionRow(
                  icon: Icons.download_rounded,
                  title: 'Shkarko këtë lidhje',
                  subtitle: _query,
                  onTap: () => _submit(_query),
                ),
              )
            else if (matches.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
                  child: Column(
                    children: [
                      Text('Nuk u gjet asgjë për "$_query"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      const Text('Shto muzikë me "Importo nga Files".', style: TextStyle(color: RuajColors.muted)),
                    ],
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: matches.length,
                itemBuilder: (context, i) => _LibraryRow(item: matches[i]),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
    );
  }
}

class _PinnedField extends SliverPersistentHeaderDelegate {
  _PinnedField({required this.child});
  final Widget child;

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
        color: RuajColors.bg,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        alignment: Alignment.center,
        child: child,
      );

  @override
  bool shouldRebuild(covariant _PinnedField old) => old.child != child;
}

/// Rresht veprimi në stilin e rezultateve (katror i gjelbër + titull + nëntitull).
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3BE08A), Color(0xFF1F4A33)],
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: RuajColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: RuajColors.muted),
          ],
        ),
      ),
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({required this.item});
  final DownloadItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openItem(context, item, music: true),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            SongCover(item: item, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    [if (item.author.isNotEmpty) item.author, item.container.toUpperCase(), formatBytes(item.totalBytes)]
                        .join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: RuajColors.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.play_circle_outline, color: RuajColors.accent),
          ],
        ),
      ),
    );
  }
}
