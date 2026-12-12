import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/ui/splash_screen.dart';
import 'features/tuner/data/audio_input_service.dart';
import 'features/tuner/data/pitch_analyzer.dart';
import 'features/tuner/presentation/tuner_bloc/tuner_bloc.dart';
import 'features/tuner/presentation/tuner_bloc/tuner_event.dart';
import 'features/tuner/presentation/tuner_screen.dart';

void main() {
  EquatableConfig.stringify = true;
  runApp(const TunerApp());
}

class TunerApp extends StatefulWidget {
  const new({super.key});

  @override
  State<TunerApp> createState() => _TunerAppState();
}

class _TunerAppState extends State<TunerApp> {
  static const _splashDuration = Duration(milliseconds: 1400);

  Timer? _splashTimer;
  var _showSplash = true;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(_splashDuration, () {
      if (mounted) {
        setState(() => _showSplash = false);
      }
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TunerBloc>(
      create: (_) => TunerBloc(
        audio: AudioInputService(),
        createAnalyzer: createPitchAnalyzer,
      )..add(const TunerStarted()),
      child: MaterialApp(
        title: 'Тюнер',
        debugShowCheckedModeBanner: false,
        theme: buildTunerTheme(),
        themeMode: .dark,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: _showSplash ? const SplashScreen(key: ValueKey('splash')) : const TunerScreen(key: ValueKey('tuner')),
        ),
      ),
    );
  }
}
