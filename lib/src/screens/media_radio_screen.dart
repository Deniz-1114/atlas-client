import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../utils/formatters.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'settings_dialog.dart';

class MediaRadioScreen extends StatefulWidget {
  const MediaRadioScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<MediaRadioScreen> createState() => _MediaRadioScreenState();
}

class _MediaRadioScreenState extends State<MediaRadioScreen> {
  bool _radio = true;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    if (widget.controller.radioStations.isEmpty) widget.controller.loadRadio();
    if (widget.controller.mediaFiles.isEmpty) widget.controller.loadMedia();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addStation() async {
    final name = TextEditingController();
    final url = TextEditingController();
    final genre = TextEditingController();
    final country = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add radio station'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Station name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: url,
              decoration: const InputDecoration(labelText: 'Stream URL'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: genre,
              decoration: const InputDecoration(labelText: 'Genre (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: country,
              decoration: const InputDecoration(
                labelText: 'Country (optional)',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add station'),
          ),
        ],
      ),
    );
    if (result == true) {
      try {
        await widget.controller.addRadioStation(
          name: name.text.trim(),
          url: url.text.trim(),
          genre: genre.text.trim(),
          country: country.text.trim(),
        );
        if (mounted) showAtlasMessage(context, 'Radio station added.');
      } catch (error) {
        if (mounted) showAtlasMessage(context, error.toString(), error: true);
      }
    }
    name.dispose();
    url.dispose();
    genre.dispose();
    country.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final stations = controller.radioStations.where((station) {
      final query = _query.toLowerCase();
      return query.isEmpty ||
          station.name.toLowerCase().contains(query) ||
          station.genre.toLowerCase().contains(query) ||
          station.country.toLowerCase().contains(query);
    }).toList();
    final files = controller.mediaFiles.where((file) {
      return _query.isEmpty ||
          file.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 900;
        final padding = wide ? 64.0 : 20.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            padding,
            wide ? 28 : 20,
            padding,
            wide ? 158 : 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Radio & Media',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Internet radio and files shared by your server',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                    ),
                  ),
                  if (_radio)
                    FilledButton.tonalIcon(
                      onPressed: _addStation,
                      icon: const Icon(Icons.add),
                      label: const Text('Add radio'),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Radio'),
                    icon: Icon(Icons.radio),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Local media'),
                    icon: Icon(Icons.folder_open),
                  ),
                ],
                selected: <bool>{_radio},
                onSelectionChanged: (selection) =>
                    setState(() => _radio = selection.first),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: _radio
                      ? 'Search radio stations'
                      : 'Search local media',
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 22),
              if (_radio) ...<Widget>[
                if (controller.radioStations.isEmpty &&
                    controller.serverError != null)
                  AtlasErrorState(
                    message: controller.serverError!,
                    onRetry: controller.loadRadio,
                    onSettings: () => showAtlasSettings(context, controller),
                  )
                else if (controller.radioStations.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(50),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (stations.isEmpty)
                  const AtlasEmptyState(
                    icon: Icons.radio_outlined,
                    title: 'No radio stations found',
                    message: 'Try another search or add a station manually.',
                  )
                else
                  _RadioList(
                    stations: stations,
                    onPlay: (station) => playLink(
                      context,
                      controller,
                      PlayableLink(
                        title: station.name,
                        subtitle: <String>[
                          station.genre,
                          station.country,
                        ].where((value) => value.isNotEmpty).join(' · '),
                        url: station.url,
                        imageUrl: station.logo,
                      ),
                    ),
                  ),
              ] else ...<Widget>[
                if (controller.mediaFiles.isEmpty &&
                    controller.serverError != null)
                  AtlasErrorState(
                    message: controller.serverError!,
                    onRetry: controller.loadMedia,
                    onSettings: () => showAtlasSettings(context, controller),
                  )
                else if (controller.mediaFiles.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(50),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (files.isEmpty)
                  const AtlasEmptyState(
                    icon: Icons.folder_off_outlined,
                    title: 'No media files found',
                    message:
                        'Files added to the Atlas media folder will appear here.',
                  )
                else
                  _MediaFileList(
                    files: files,
                    onPlay: (file) => playLink(
                      context,
                      controller,
                      PlayableLink(
                        title: file.name,
                        subtitle: formatBytes(file.sizeBytes),
                        url: file.url,
                      ),
                    ),
                    onDelete: file.deletable
                        ? (file) async {
                            try {
                              await controller.deleteMedia(file.id);
                              if (mounted)
                                showAtlasMessage(
                                  context,
                                  'Media file deleted.',
                                );
                            } catch (error) {
                              if (mounted)
                                showAtlasMessage(
                                  context,
                                  error.toString(),
                                  error: true,
                                );
                            }
                          }
                        : null,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _RadioList extends StatelessWidget {
  const _RadioList({required this.stations, required this.onPlay});
  final List<RadioStation> stations;
  final ValueChanged<RadioStation> onPlay;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stations.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final station = stations[index];
        return Container(
          decoration: BoxDecoration(
            color: context.atlas.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.atlas.outline),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: context.atlas.surfaceHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: AtlasNetworkImage(station.logo, icon: Icons.radio),
            ),
            title: Text(
              station.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              <String>[
                if (station.genre.isNotEmpty) station.genre,
                if (station.country.isNotEmpty) station.country,
                if (station.codec.isNotEmpty) station.codec,
                if (station.bitrate > 0) '${station.bitrate} kbps',
              ].join(' · '),
              maxLines: 2,
            ),
            trailing: IconButton(
              tooltip: 'Play radio',
              onPressed: () => onPlay(station),
              icon: Icon(
                Icons.play_circle_fill,
                color: context.atlas.primary,
                size: 30,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MediaFileList extends StatelessWidget {
  const _MediaFileList({
    required this.files,
    required this.onPlay,
    required this.onDelete,
  });
  final List<MediaFile> files;
  final ValueChanged<MediaFile> onPlay;
  final ValueChanged<MediaFile>? onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: files.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final file = files[index];
        final audio = file.kind == 'audio';
        return ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.atlas.outline),
          ),
          leading: CircleAvatar(
            backgroundColor: audio
                ? context.atlas.violet.withOpacity(0.15)
                : context.atlas.sky.withOpacity(0.15),
            child: Icon(
              audio ? Icons.audio_file_outlined : Icons.video_file_outlined,
              color: audio ? context.atlas.violet : context.atlas.sky,
            ),
          ),
          title: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            <String>[
              if (file.folder.isNotEmpty) file.folder,
              formatBytes(file.sizeBytes),
            ].join(' · '),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                tooltip: 'Play',
                onPressed: () => onPlay(file),
                icon: const Icon(Icons.play_arrow),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => onDelete!(file),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
        );
      },
    );
  }
}
