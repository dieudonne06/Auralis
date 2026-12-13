import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_settings.dart';
import '../controllers/settings_controller.dart';
import '../widgets/ui_bits.dart';

class EqualizerPanel extends StatelessWidget {
  const EqualizerPanel({super.key, this.compact = false, this.showHeader = true});

  final bool compact;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final bands = settings.eqBands;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Égaliseur 5 bandes',
                      style: compact ? theme.textTheme.titleMedium : theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      settings.eqEnabled ? 'Traitement libmpv · temps réel' : 'Égaliseur désactivé',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: settings.eqEnabled ? tokens.hiRes : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: settings.eqEnabled,
                onChanged: (value) => settings.setEqEnabled(value),
                activeTrackColor: tokens.accent.withValues(alpha: 0.6),
              ),
            ],
          ),
        if (showHeader) const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in SettingsController.eqPresets.keys)
              PillChip(
                label: preset,
                dense: true,
                selected: settings.eqPreset == preset,
                onTap: () => settings.setEqPreset(preset),
              ),
            PillChip(
              label: 'Réinitialiser',
              icon: Icons.restart_alt_rounded,
              dense: true,
              onTap: settings.resetEqualizer,
            ),
          ],
        ),
        const SizedBox(height: 14),
        GlassPanel(
          radius: 14,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 16,
            vertical: compact ? 10 : 14,
          ),
          child: Column(
            children: [
              for (var i = 0; i < AppSettings.eqFrequencies.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _EqBand(
                  frequency: AppSettings.eqFrequencies[i],
                  value: bands[i],
                  enabled: settings.eqEnabled,
                  onChanged: (value) => settings.setEqBand(i, value),
                  compact: compact,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            StatusDot(color: settings.eqEnabled ? tokens.hiRes : scheme.outline),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                settings.eqEnabled
                    ? 'Filtres appliqués au moteur audio Hi-Res.'
                    : 'Les réglages sont conservés mais non appliqués.',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            Text(
              settings.eqPreset,
              style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
            ),
          ],
        ),
      ],
    );
  }
}

class _EqBand extends StatelessWidget {
  const _EqBand({
    required this.frequency,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.compact = false,
  });

  final double frequency;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Row(
      children: [
        SizedBox(
          width: compact ? 48 : 54,
          child: Text(
            formatFrequency(frequency),
            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: tokens.accent,
              inactiveTrackColor: scheme.surfaceContainerHighest,
              thumbColor: enabled ? tokens.accent : scheme.outline,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              activeTickMarkColor: tokens.accent.withValues(alpha: 0.4),
              inactiveTickMarkColor: scheme.onSurfaceVariant.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: value.clamp(-12, 12),
              min: -12,
              max: 12,
              divisions: 24,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ),
        SizedBox(
          width: compact ? 46 : 52,
          child: Text(
            formatGain(value),
            textAlign: TextAlign.right,
            style: theme.textTheme.labelSmall?.copyWith(
              color: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
