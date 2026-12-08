import 'package:flutter/material.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
import '../widgets/spotify.dart';
import 'player_screen.dart';

enum _Filter { all, video, audio }

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  bool _match(DownloadItem i) {
    if (_filter == _Filter.video && i.kind != MediaKind.video) return false;
    if (_filter == _Filter.audio && !DownloadManager.isMusic(i)) return false;
    if (_query.isNotEmpty && !i.title.toLowerCase().contains(_query.toLowerCase())) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final top = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final m = DownloadManager.instance;
        final active = m.active.where(_match).toList();
        final failed = m.failed.where(_match).toList();
        final saved = m.done.where(_match).toList();

        Widget sectionLabel(String text, [String? right]) => Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    text,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RuajColors.text),
                  ),
                  if (right != null) Text(right, style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                ],
              ),
            );

        return ListView(
          padding: EdgeInsets.fromLTRB(16, top + (ios ? 10 : 8), 16, 24),
          children: [
            const PageHeader('Shkarkimet'),
            const SizedBox(height: 8),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(color: Colors.black, fontSize: 15),
              cursorColor: Colors.black,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, color: Colors.black87),
                hintText: 'Kërko në shkarkimet',
                hintStyle: const TextStyle(color: Color(0xFF535353), fontWeight: FontWeight.w600),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final f in _Filter.values)
                  PillChip(
                    label: const {_Filter.all: 'Të gjitha', _Filter.video: 'Video', _Filter.audio: 'Muzikë'}[f]!,
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
              ],
            ),
            if (active.isNotEmpty) ...[
              sectionLabel('Në progres · ${active.length}'),
              Container(
                decoration: BoxDecoration(color: RuajColors.surface, borderRadius: BorderRadius.circular(ios ? 14 : 16)),
                child: Column(children: active.map((i) => ActiveDownloadTile(key: ValueKey(i.id), item: i)).toList()),
              ),
            ],
            if (failed.isNotEmpty) ...[
              sectionLabel('Dështuan'),
              ...failed.map((i) => FailedDownloadTile(key: ValueKey(i.id), item: i)),
            ],
            sectionLabel(
              'Të ruajtura',
              '${saved.length} skedarë · ${formatBytes(m.totalStoredBytes)}',
            ),
            if (saved.isEmpty)
              const _EmptyState()
            else
              ...saved.map((i) => SavedTile(
                    key: ValueKey(i.id),
                    item: i,
                    onTap: () => openItem(context, i),
                  )),
          ],
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.download_for_offline_outlined, size: 48, color: RuajColors.muted),
          SizedBox(height: 12),
          Text('Ende nuk ke shkarkuar asgjë', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          SizedBox(height: 4),
          Text('Kërko një këngë te "Kërko" dhe shtyp shigjetën e shkarkimit.',
              textAlign: TextAlign.center, style: TextStyle(color: RuajColors.muted)),
        ],
      ),
    );
  }
}
