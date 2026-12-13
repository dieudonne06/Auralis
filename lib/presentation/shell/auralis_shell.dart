import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../screens/artist_screen.dart';
import '../screens/discover_screen.dart';
import '../screens/equalizer_screen.dart';
import '../screens/library_screen.dart';
import '../screens/player_screen.dart';
import '../screens/settings_screen.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/mini_player.dart';
import '../widgets/now_playing_panel.dart';
import '../widgets/theme_switcher.dart';
import '../widgets/ui_bits.dart';

enum ShellTab { player, library, discover, equalizer, settings }

extension on ShellTab {
  String get label => switch (this) {
        ShellTab.player => 'Lecteur',
        ShellTab.library => 'Bibliothèque',
        ShellTab.discover => 'Découverte',
        ShellTab.equalizer => 'Égaliseur',
        ShellTab.settings => 'Paramètres',
      };

  IconData get icon => switch (this) {
        ShellTab.player => Icons.play_circle_outline_rounded,
        ShellTab.library => Icons.library_music_outlined,
        ShellTab.discover => Icons.explore_outlined,
        ShellTab.equalizer => Icons.tune_rounded,
        ShellTab.settings => Icons.palette_outlined,
      };

  IconData get activeIcon => switch (this) {
        ShellTab.player => Icons.play_circle_rounded,
        ShellTab.library => Icons.library_music_rounded,
        ShellTab.discover => Icons.explore_rounded,
        ShellTab.equalizer => Icons.tune_rounded,
        ShellTab.settings => Icons.palette_rounded,
      };
}

class AuralisShell extends StatefulWidget {
  const AuralisShell({super.key});

  @override
  State<AuralisShell> createState() => _AuralisShellState();
}

class _AuralisShellState extends State<AuralisShell> {
  ShellTab _tab = ShellTab.player;
  String? _artist;
  ShellTab _tabBeforeArtist = ShellTab.library;

  void _select(ShellTab tab) {
    setState(() {
      _tab = tab;
    });
  }

  void _openArtist(String artist) {
    setState(() {
      if (_artist == null) _tabBeforeArtist = _tab;
      _artist = artist;
    });
  }

  void _closeArtist() {
    setState(() {
      _artist = null;
      _tab = _tabBeforeArtist;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AuralisTokens>()!;
    final player = context.watch<PlayerController>();
    final settings = context.watch<SettingsController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 980;
        final showPanel = constraints.maxWidth >= 1220;

        Widget content;
        if (_artist != null) {
          content = ArtistScreen(
            artist: _artist!,
            compact: !desktop,
            onBack: _closeArtist,
            onSelectArtist: (artist) => setState(() => _artist = artist),
          );
        } else {
          content = switch (_tab) {
            ShellTab.player => PlayerScreen(
                compact: !desktop,
                onOpenArtist: _openArtist,
                onOpenDiscover: () => _select(ShellTab.discover),
              ),
            ShellTab.library => LibraryScreen(
                compact: !desktop,
                onOpenArtist: _openArtist,
              ),
            ShellTab.discover => DiscoverScreen(
                compact: !desktop,
                onOpenArtist: _openArtist,
              ),
            ShellTab.equalizer => EqualizerScreen(compact: !desktop),
            ShellTab.settings => SettingsScreen(compact: !desktop),
          };
        }

        if (desktop) {
          final isPlayer = _tab == ShellTab.player && _artist == null;
          return Scaffold(
            body: Stack(
              children: [
                Row(
                  children: [
                    _DesktopSidebar(
                      tab: _tab,
                      onSelect: (tab) {
                        setState(() => _artist = null);
                        _select(tab);
                      },
                      onOpenPlayer: () {
                        setState(() => _artist = null);
                        _select(ShellTab.player);
                      },
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: isPlayer && showPanel
                                ? Row(
                                    children: [
                                      Expanded(child: content),
                                      SizedBox(
                                        width: 344,
                                        child: NowPlayingPanel(onOpenArtist: _openArtist),
                                      ),
                                    ],
                                  )
                                : content,
                          ),
                          if (!isPlayer && _artist == null)
                            MiniPlayer(onOpenPlayer: () => _select(ShellTab.player)),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: EdgeRhythmOverlay(
                      playing: player.isPlaying,
                      style: settings.edgeStyle,
                      accent: tokens.accent.withValues(alpha: 0.55),
                      secondary: tokens.hiRes.withValues(alpha: 0.4),
                      reduceMotion: settings.reduceMotion,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    children: [
                      Expanded(child: content),
                      if (_tab != ShellTab.player || _artist != null)
                        MiniPlayer(
                          dense: true,
                          onOpenPlayer: () => setState(() {
                            _artist = null;
                            _select(ShellTab.player);
                          }),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: EdgeRhythmOverlay(
                    playing: player.isPlaying,
                    style: settings.edgeStyle,
                    accent: tokens.accent.withValues(alpha: 0.45),
                    secondary: tokens.hiRes.withValues(alpha: 0.3),
                    reduceMotion: settings.reduceMotion,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _MobileNavBar(
            tab: _tab,
            onSelect: (tab) {
              setState(() => _artist = null);
              _select(tab);
            },
          ),
        );
      },
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.tab,
    required this.onSelect,
    required this.onOpenPlayer,
  });

  final ShellTab tab;
  final ValueChanged<ShellTab> onSelect;
  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final library = context.watch<LibraryController>();
    final player = context.watch<PlayerController>();

    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest.withValues(alpha: 0.92),
        border: Border(right: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: AuralisLogo(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: _PlaySessionButton(player: player, onTap: onOpenPlayer),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _SidebarItem(
                  icon: ShellTab.player.icon,
                  activeIcon: ShellTab.player.activeIcon,
                  label: 'Lecteur en cours',
                  active: tab == ShellTab.player,
                  onTap: onOpenPlayer,
                ),
                _SidebarItem(
                  icon: ShellTab.library.icon,
                  activeIcon: ShellTab.library.activeIcon,
                  label: 'Bibliothèque',
                  active: tab == ShellTab.library,
                  badge: '${library.count}',
                  onTap: () => onSelect(ShellTab.library),
                ),
                _SidebarItem(
                  icon: ShellTab.discover.icon,
                  activeIcon: ShellTab.discover.activeIcon,
                  label: 'Découverte',
                  active: tab == ShellTab.discover,
                  onTap: () => onSelect(ShellTab.discover),
                ),
                _SidebarItem(
                  icon: ShellTab.equalizer.icon,
                  activeIcon: ShellTab.equalizer.activeIcon,
                  label: 'Égaliseur Studio',
                  active: tab == ShellTab.equalizer,
                  onTap: () => onSelect(ShellTab.equalizer),
                ),
                _SidebarItem(
                  icon: ShellTab.settings.icon,
                  activeIcon: ShellTab.settings.activeIcon,
                  label: 'Paramètres Thèmes',
                  active: tab == ShellTab.settings,
                  onTap: () => onSelect(ShellTab.settings),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'AMBIANCE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: const ThemeDots(size: 20, compact: false),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'VISUALISEUR',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(
                    height: 44,
                    child: Consumer<SettingsController>(
                      builder: (context, settings, child) => AudioVisualizer(
                        playing: player.isPlaying,
                        style: settings.visualizerStyle,
                        accent: tokens.accent,
                        secondary: tokens.hiRes,
                        reduceMotion: settings.reduceMotion,
                        bars: 26,
                        height: 44,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _EngineCard(),
          ),
        ],
      ),
    );
  }
}

class _PlaySessionButton extends StatelessWidget {
  const _PlaySessionButton({required this.player, required this.onTap});

  final PlayerController player;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final track = player.current;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.play_circle_fill_rounded, size: 26, color: tokens.accent),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      track?.title ?? 'Aucune lecture',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      track?.artist ?? 'Ouvre le lecteur',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: active ? tokens.accent.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  active ? activeIcon : icon,
                  size: 19,
                  color: active ? tokens.accent : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: active ? tokens.accent : scheme.onSurface,
                    ),
                  ),
                ),
                if (badge != null)
                  Text(
                    badge!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: active ? tokens.accent : scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EngineCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final player = context.watch<PlayerController>();
    final track = player.current;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_rounded, size: 15, color: tokens.hiRes),
              const SizedBox(width: 6),
              Text(
                'MOTEUR AUDIO HI-RES',
                style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            track == null
                ? 'FLAC 24-bit · 96 kHz · Prêt'
                : '${track.format} · ${track.qualityLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              StatusDot(color: player.isPlaying ? tokens.accent : scheme.outline, size: 6),
              const SizedBox(width: 6),
              Text(
                player.isPlaying ? 'SORTIE ACTIVE' : 'EN ATTENTE',
                style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileNavBar extends StatelessWidget {
  const _MobileNavBar({required this.tab, required this.onSelect});

  final ShellTab tab;
  final ValueChanged<ShellTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8))),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.transparent,
          indicatorColor: scheme.primaryContainer.withValues(alpha: 0.32),
          selectedIndex: tab.index,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (index) => onSelect(ShellTab.values[index]),
          destinations: [
            for (final item in ShellTab.values)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.activeIcon),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}
