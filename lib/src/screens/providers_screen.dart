import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import 'settings_dialog.dart';

class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<ProvidersScreen> createState() => _ProvidersScreenState();
}

class _ProvidersScreenState extends State<ProvidersScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.providers.isEmpty) widget.controller.loadProviders();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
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
                          'Providers',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Sources used by Atlas to resolve your media',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh providers',
                    onPressed: controller.loadProviders,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.atlas.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.bolt, color: context.atlas.primary, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '${controller.providers.length} providers configured',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Atlas tries the available sources automatically when you press Play.',
                            style: TextStyle(
                              color: context.atlas.onPrimaryContainer,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (controller.providers.isEmpty &&
                  controller.serverError != null)
                AtlasErrorState(
                  message: controller.serverError!,
                  onRetry: controller.loadProviders,
                  onSettings: () => showAtlasSettings(context, controller),
                )
              else if (controller.providers.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(50),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                _ProviderGrid(
                  providers: controller.providers,
                  width: constraints.maxWidth - padding * 2,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProviderGrid extends StatelessWidget {
  const _ProviderGrid({required this.providers, required this.width});
  final List<ProviderInfo> providers;
  final double width;

  @override
  Widget build(BuildContext context) {
    final count = width > 1100
        ? 4
        : width > 760
        ? 3
        : width > 480
        ? 2
        : 1;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: count == 1 ? 4.5 : 1.8,
      ),
      itemCount: providers.length,
      itemBuilder: (context, index) {
        final provider = providers[index];
        final category = provider.category.isEmpty
            ? 'General'
            : provider.category;
        final title = provider.title.isEmpty ? provider.name : provider.title;
        final domain = provider.domain;
        final icon = _iconFor(provider.icon);
        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: context.atlas.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.atlas.outline),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.atlas.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: context.atlas.primary, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      <String>[
                        category,
                        if (domain.isNotEmpty) domain,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.atlas.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.check_circle_outline,
                color: context.atlas.success,
                size: 19,
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _iconFor(String icon) {
    switch (icon) {
      case 'anime':
        return Icons.auto_awesome_outlined;
      case 'tv':
        return Icons.tv_outlined;
      case 'music':
        return Icons.music_note_outlined;
      default:
        return Icons.bolt_outlined;
    }
  }
}
