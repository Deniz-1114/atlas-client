import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import 'detail_screen.dart';
import 'settings_dialog.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _filter = 'all';
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MediaItem> get _visibleItems {
    return widget.controller.libraryItems.where((item) {
      final matchesFilter =
          _filter == 'all' ||
          (_filter == 'movie' && item.type == 'movie') ||
          (_filter == 'series' && item.type != 'movie');
      final matchesQuery =
          _query.isEmpty ||
          item.title.toLowerCase().contains(_query) ||
          item.originalTitle.toLowerCase().contains(_query);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final items = _visibleItems;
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
                          'My List',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${controller.libraryItems.length} saved titles, ready when you are',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh library',
                    onPressed: controller.loadLibrary,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Filter your list',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <String>['all', 'movie', 'series']
                      .map(
                        (value) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              value == 'all'
                                  ? 'All'
                                  : value == 'movie'
                                  ? 'Movies'
                                  : 'Series & anime',
                            ),
                            selected: _filter == value,
                            onSelected: (selected) {
                              if (selected) setState(() => _filter = value);
                            },
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 26),
              if (controller.libraryItems.isEmpty)
                AtlasEmptyState(
                  icon: Icons.video_library_outlined,
                  title: 'Your list is empty',
                  message:
                      'Add movies, series and anime from Discover and they will appear here.',
                  action: FilledButton.icon(
                    onPressed: () => controller.selectTab(0),
                    icon: const Icon(Icons.explore_outlined),
                    label: const Text('Discover titles'),
                  ),
                )
              else if (items.isEmpty)
                const AtlasEmptyState(
                  icon: Icons.search_off,
                  title: 'No matching titles',
                  message: 'Try another filter or search term.',
                )
              else
                _LibraryGrid(
                  items: items,
                  width: constraints.maxWidth - padding * 2,
                  onTap: (item) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => MediaDetailsScreen(
                        controller: controller,
                        item: item,
                      ),
                    ),
                  ),
                ),
              if (controller.serverError != null &&
                  controller.libraryItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AtlasErrorState(
                    message: controller.serverError!,
                    onRetry: controller.loadLibrary,
                    onSettings: () => showAtlasSettings(context, controller),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LibraryGrid extends StatelessWidget {
  const _LibraryGrid({
    required this.items,
    required this.width,
    required this.onTap,
  });

  final List<MediaItem> items;
  final double width;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    final count = width > 1200
        ? 6
        : width > 900
        ? 5
        : width > 650
        ? 4
        : width > 420
        ? 3
        : 2;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count,
        crossAxisSpacing: 14,
        mainAxisSpacing: 22,
        childAspectRatio: 0.50,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => MediaPosterCard(
        items[index],
        width: null,
        onTap: () => onTap(items[index]),
      ),
    );
  }
}
