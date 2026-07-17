import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'services/audio_service.dart';
import 'screens/shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final audio = AudioService();
  await audio.initialize();

  runApp(
    ProviderScope(
      overrides: [
        audioServiceProvider.overrideWithValue(audio),
      ],
      child: const ElifbaPlayApp(),
    ),
  );
}

class ElifbaPlayApp extends ConsumerStatefulWidget {
  const ElifbaPlayApp({super.key});

  @override
  ConsumerState<ElifbaPlayApp> createState() => _ElifbaPlayAppState();
}

class _ElifbaPlayAppState extends ConsumerState<ElifbaPlayApp>
    with WidgetsBindingObserver {
  bool _musicStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Tarayıcı autoplay politikası nedeniyle müzik ilk kullanıcı
  /// dokunuşuyla başlatılır.
  void _startMusicOnFirstTouch(PointerDownEvent _) {
    if (_musicStarted) return;
    _musicStarted = true;
    ref.read(audioServiceProvider).startBackgroundMusic();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = ref.read(audioServiceProvider);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        audio.pauseBackground();
      case AppLifecycleState.resumed:
        audio.resumeBackground();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ElifbaPlay',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _startMusicOnFirstTouch,
        child: const AppShell(),
      ),
    );
  }
}
