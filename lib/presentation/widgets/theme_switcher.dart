import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../controllers/settings_controller.dart';

class ThemeDots extends StatelessWidget {
  const ThemeDots({super.key, this.size = 20, this.compact = true});

  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final id in AuralisThemeId.values)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
              child: Tooltip(
                message: '${id.label} · ${id.tagline}',
                child: GestureDetector(
                  onTap: () => settings.setTheme(id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: AuralisTheme.accentOf(id),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: settings.themeId == id
                            ? scheme.onSurface
                            : Colors.white.withValues(alpha: 0.1),
                        width: settings.themeId == id ? 2 : 1,
                      ),
                      boxShadow: settings.themeId == id
                          ? [
                              BoxShadow(
                                color: AuralisTheme.accentOf(id).withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ThemeGrid extends StatelessWidget {
  const ThemeGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth > 480;
        final width = twoColumns ? (constraints.maxWidth - 10) / 2 : constraints.maxWidth;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final id in AuralisThemeId.values)
              SizedBox(
                width: width,
                child: _ThemeCard(
                  id: id,
                  selected: settings.themeId == id,
                  onTap: () => settings.setTheme(id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.id, required this.selected, required this.onTap});

  final AuralisThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = AuralisTheme.accentOf(id);
    return Material(
      color: selected ? scheme.surfaceContainerHigh : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : scheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 10),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(id.label, style: theme.textTheme.titleSmall),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: accent),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                id.tagline,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
