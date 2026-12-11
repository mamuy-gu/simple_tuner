import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/tuner/data/audio_input_service.dart';
import 'features/tuner/data/pitch_analyzer.dart';
import 'features/tuner/presentation/tuner_bloc/tuner_bloc.dart';
import 'features/tuner/presentation/tuner_bloc/tuner_event.dart';
import 'features/tuner/presentation/tuner_screen.dart';

void main() {
  runApp(const TunerApp());
}

class TunerApp extends StatelessWidget {
  const new({super.key});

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
        home: const TunerScreen(),
      ),
    );
  }
}
