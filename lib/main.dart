// L'API « legacy » de window_manager reste la plus simple pour configurer la
// fenêtre principale ; la nouvelle API native sera adoptée lors de la migration.
// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/legacy.dart';

import 'app.dart';
import 'data/repositories/library_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/artwork_service.dart';
import 'data/services/audio_service.dart';
import 'data/services/local_metadata_service.dart';
import 'data/services/lyrics_service.dart';
import 'data/services/online_catalog_service.dart';
import 'presentation/controllers/library_controller.dart';
import 'presentation/controllers/player_controller.dart';
import 'presentation/controllers/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    MediaKit.ensureInitialized(libmpv: _bundledLibmpvPath());
  } catch (error) {
    runApp(_MissingDependencyApp(details: '$error'));
    return;
  }
  await _configureDesktopWindow();

  final settingsRepository = SettingsRepository();
  final libraryRepository = LibraryRepository();
  final artworkService = ArtworkService();
  final lyricsService = LyricsService();
  final catalogService = OnlineCatalogService();
  final audioService = AudioService();
  final metadataService = LocalMetadataService(artworkService);

  final settings = await settingsRepository.load();
  final tracks = await libraryRepository.load();

  final settingsController = SettingsController(
    repository: settingsRepository,
    initial: settings,
  );
  final libraryController = LibraryController(
    repository: libraryRepository,
    metadataService: metadataService,
    initial: tracks,
  );
  final playerController = PlayerController(
    audio: audioService,
    library: libraryController,
    settings: settingsController,
    lyricsService: lyricsService,
    artworkService: artworkService,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<ArtworkService>.value(value: artworkService),
        Provider<LyricsService>.value(value: lyricsService),
        Provider<OnlineCatalogService>.value(value: catalogService),
        ChangeNotifierProvider<SettingsController>.value(value: settingsController),
        ChangeNotifierProvider<LibraryController>.value(value: libraryController),
        ChangeNotifierProvider<PlayerController>.value(value: playerController),
      ],
      child: const AuralisApp(),
    ),
  );
}

/// Sur Linux, libmpv peut être livré dans `lib/` à côté de l'exécutable par
/// `tool/fetch_linux_libmpv.sh`. On transmet son chemin explicite à media_kit.
String? _bundledLibmpvPath() {
  if (!Platform.isLinux) return null;
  final executableDir = File(Platform.resolvedExecutable).parent;
  for (final candidate in const ['lib/libmpv.so.2', 'libmpv.so.2', 'lib/libmpv.so.1']) {
    final file = File('${executableDir.path}/$candidate');
    if (file.existsSync()) return file.path;
  }
  return null;
}

class _MissingDependencyApp extends StatelessWidget {
  const _MissingDependencyApp({required this.details});

  final String details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF11131B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.headphones_rounded, size: 42),
                  const SizedBox(height: 18),
                  const Text(
                    'Moteur audio introuvable',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Auralis utilise libmpv pour la lecture audio. Sur Linux, installe '
                    'le paquet système ou récupère libmpv dans le bundle du projet.',
                    style: TextStyle(height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  const SelectableText(
                    'sudo apt install libmpv2\n./tool/fetch_linux_libmpv.sh\nflutter run -d linux',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    details,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _configureDesktopWindow() async {
  if (!Platform.isLinux && !Platform.isWindows) return;
  await windowManager.ensureInitialized();
  const options = WindowOptions(
    size: Size(1440, 960),
    minimumSize: Size(1080, 720),
    center: true,
    title: 'Auralis',
    backgroundColor: Color(0xFF11131B),
    titleBarStyle: TitleBarStyle.normal,
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
  });
}
