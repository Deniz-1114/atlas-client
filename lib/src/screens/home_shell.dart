import 'package:flutter/material.dart';

import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'discover_screen.dart';
import 'library_screen.dart';
import 'live_tv_screen.dart';
import 'media_radio_screen.dart';
import 'providers_screen.dart';
import 'settings_dialog.dart';
import 'youtube_music_screen.dart';

class AtlasHomeShell extends StatelessWidget {
  const AtlasHomeShell({super.key, required this.controller});

  final AtlasController controller;

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(Icons.explore_outlined, Icons.explore, 'Discover'),
    _NavItem(Icons.play_circle_outline, Icons.play_circle, 'YouTube'),
    _NavItem(Icons.video_library_outlined, Icons.video_library, 'My List'),
    _NavItem(Icons.live_tv_outlined, Icons.live_tv, 'Live TV'),
    _NavItem(Icons.radio_outlined, Icons.radio, 'Radio & Media'),
    _NavItem(Icons.bolt_outlined, Icons.bolt, 'Providers'),
  ];

  @override
  Widget build(BuildContext context) {
    final index = controller.selectedTab < 0
        ? 0
        : controller.selectedTab >= _items.length
        ? _items.length - 1
        : controller.selectedTab;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final pages = <Widget>[
          DiscoverScreen(controller: controller),
          YouTubeMusicScreen(controller: controller),
          LibraryScreen(controller: controller),
          LiveTvScreen(controller: controller),
          MediaRadioScreen(controller: controller),
          ProvidersScreen(controller: controller),
        ];
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                _TopBar(
                  controller: controller,
                  wide: wide,
                  items: _items,
                  selectedIndex: index,
                  onSelected: controller.selectTab,
                ),
                if (!wide) const Divider(height: 1),
                Expanded(
                  child: IndexedStack(index: index, children: pages),
                ),
                MiniPlayer(controller: controller),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: controller.selectTab,
                  height: 76,
                  destinations: _items
                      .map(
                        (item) => NavigationDestination(
                          icon: Icon(item.outlined),
                          selectedIcon: Icon(item.filled),
                          label: item.label == 'Radio & Media'
                              ? 'Media'
                              : item.label,
                        ),
                      )
                      .toList(),
                ),
        );
      },
    );
  }
}

class _NavItem {
  const _NavItem(this.outlined, this.filled, this.label);
  final IconData outlined;
  final IconData filled;
  final String label;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.wide,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AtlasController controller;
  final bool wide;
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (wide)
      return _DesktopTopBar(
        controller: controller,
        items: items,
        selectedIndex: selectedIndex,
        onSelected: onSelected,
      );
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: context.atlas.surfaceLow,
      child: Row(
        children: <Widget>[
          const AtlasLogo(size: 34),
          const SizedBox(width: 10),
          Text(
            'Atlas',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 12),
          AtlasStatusChip(controller: controller),
          const Spacer(),
          IconButton(
            tooltip: controller.isDark
                ? 'Switch to light theme'
                : 'Switch to dark theme',
            onPressed: () => controller.setDark(!controller.isDark),
            icon: Icon(
              controller.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Server and appearance settings',
            onPressed: () => showAtlasSettings(context, controller),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
    );
  }
}

class _DesktopTopBar extends StatelessWidget {
  const _DesktopTopBar({
    required this.controller,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AtlasController controller;
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.atlas;
    final pillColor = controller.isDark
        ? const Color(0xFF242424)
        : const Color(0xFFFFFFFF);
    final pillBorder = controller.isDark
        ? const Color(0xFF31302F)
        : palette.outline;
    return Container(
      height: 100,
      padding: const EdgeInsets.fromLTRB(64, 24, 64, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: pillColor.withOpacity(0.75),
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: pillBorder),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                const AtlasLogo(size: 32),
                const SizedBox(width: 10),
                Text(
                  'Atlas',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (var index = 0; index < items.length; index++)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: TextButton.icon(
                              onPressed: () => onSelected(index),
                              style: TextButton.styleFrom(
                                foregroundColor: index == selectedIndex
                                    ? palette.primary
                                    : palette.muted,
                                backgroundColor: index == selectedIndex
                                    ? palette.primaryContainer
                                    : Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                minimumSize: const Size(0, 36),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: Icon(
                                index == selectedIndex
                                    ? items[index].filled
                                    : items[index].outlined,
                                size: 17,
                              ),
                              label: Text(
                                items[index].label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AtlasStatusChip(controller: controller),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: controller.isDark
                      ? 'Switch to light theme'
                      : 'Switch to dark theme',
                  onPressed: () => controller.setDark(!controller.isDark),
                  icon: Icon(
                    controller.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 19,
                  ),
                ),
                IconButton(
                  tooltip: 'Atlas settings',
                  onPressed: () => showAtlasSettings(context, controller),
                  icon: const Icon(Icons.settings_outlined, size: 19),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
