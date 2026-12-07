import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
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
              padding: const EdgeInsets.only(top: 18, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ios ? text.toUpperCase() : text,
                    style: TextStyle(
                      fontSize: ios ? 13 : 14,
                      fontWeight: ios ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: ios ? 0.4 : 0,
                      color: ios ? RuajColors.muted : RuajColors.accent,
                    ),
                  ),
                  if (right != null) Text(right, style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                ],
              ),
            );

        return ListView(
          padding: EdgeInsets.fromLTRB(16, top + (ios ? 10 : 8), 16, 24),
          children: [
            SizedBox(
              height: ios ? 44 : 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Shkarkimet',
                  style: ios
                      ? const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5)
                      : const TextStyle(fontSize: 22),
                ),
              ),
            ),
            SizedBox(height: ios ? 8 : 4),
            ios
                ? CupertinoSearchTextField(
                    placeholder: 'Kërko në skedarët e ruajtur',
                    style: const TextStyle(color: RuajColors.text),
                    backgroundColor: RuajColors.surface2,
                    onChanged: (v) => setState(() => _query = v),
                  )
                : SearchBar(
                    hintText: 'Kërko në shkarkimet',
                    leading: const Icon(Icons.search),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: const WidgetStatePropertyAll(RuajColors.surface2),
                    onChanged: (v) => setState(() => _query = v),
                  ),
            const SizedBox(height: 12),
            ios
                ? CupertinoSlidingSegmentedControl<_Filter>(
                    groupValue: _filter,
                    backgroundColor: RuajColors.surface2,
                    thumbColor: const Color(0xFF3A404C),
                    onValueChanged: (f) => setState(() => _filter = f ?? _Filter.all),
                    children: const {
                      _Filter.all: Text('Të gjitha'),
                      _Filter.video: Text('Video'),
                      _Filter.audio: Text('Muzikë'),
                    },
                  )
                : Wrap(
                    spacing: 8,
                    children: [
                      for (final f in _Filter.values)
                        FilterChip(
                          label: Text(const {_Filter.all: 'Të gjitha', _Filter.video: 'Video', _Filter.audio: 'Muzikë'}[f]!),
                          selected: _filter == f,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _filter = f),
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
              ios ? 'Të ruajtura · punojnë pa rrjet' : 'Të ruajtura · pa rrjet',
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
          Text('Hap një video te Shfletuesi dhe shtyp "Shkarko".',
              textAlign: TextAlign.center, style: TextStyle(color: RuajColors.muted)),
        ],
      ),
    );
  }
}
