import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/music/note_mapper.dart';
import '../domain/tuning_preset.dart';
import 'tuner_bloc/tuner_bloc.dart';
import 'tuner_bloc/tuner_event.dart';
import 'tuner_bloc/tuner_state.dart';
import 'widgets/arc_needle_gauge.dart';

bool _isInTune(TunerState state) => state is TunerListening && state.isInTune;

/// Single-screen tuner UI.
class TunerScreen extends StatelessWidget {
  const new({super.key});

  void _retryAfterFailure(BuildContext context) {
    final bloc = context.read<TunerBloc>();
    final state = bloc.state;
    if (state is TunerPermissionDenied || state is TunerError) {
      bloc.add(const TunerStarted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const .all(16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                spacing: 12.0,
                crossAxisAlignment: .stretch,
                children: [
                  BlocSelector<TunerBloc, TunerState, Instrument>(
                    selector: (state) => state.preset.instrument,
                    builder: (context, instrument) => _InstrumentPicker(instrument: instrument),
                  ),
                  BlocSelector<TunerBloc, TunerState, ({Instrument instrument, TuningId presetId})>(
                    selector: (state) => (instrument: state.preset.instrument, presetId: state.preset.id),
                    builder: (context, selection) => _TuningPicker(
                      instrument: selection.instrument,
                      presetId: selection.presetId,
                    ),
                  ),
                  BlocSelector<TunerBloc, TunerState, ({TuningId presetId, int? selectedStringIndex})>(
                    selector: (state) => (presetId: state.preset.id, selectedStringIndex: state.selectedStringIndex),
                    builder: (context, selection) {
                      final preset = kTuningPresets.firstWhere(
                        (candidate) => candidate.id == selection.presetId,
                      );
                      if (preset.openStrings.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return _StringPicker(
                        preset: preset,
                        selectedStringIndex: selection.selectedStringIndex,
                      );
                    },
                  ),
                  BlocSelector<TunerBloc, TunerState, ({bool enabled, bool isStarting})>(
                    selector: (state) => (
                      enabled: state.noiseSuppressionEnabled,
                      isStarting: state is TunerInitial && state.isStarting,
                    ),
                    builder: (context, selection) => MergeSemantics(
                      child: Row(
                        spacing: 8.0,
                        mainAxisAlignment: .end,
                        children: [
                          const Icon(Icons.noise_aware),
                          const Text('Шумоподавление'),
                          Switch.adaptive(
                            value: selection.enabled,
                            onChanged: selection.isStarting
                                ? null
                                : (enabled) => context.read<TunerBloc>().add(
                                    TunerNoiseSuppressionToggled(enabled),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  BlocSelector<TunerBloc, TunerState, ({double? cents, bool isInTune, bool hasSignal})>(
                    selector: (state) {
                      final listening = state is TunerListening ? state : null;
                      final cents = listening?.smoothedCents;
                      return (
                        cents: cents,
                        isInTune: listening?.isInTune ?? false,
                        hasSignal: cents != null,
                      );
                    },
                    builder: (context, data) => _Gauge(
                      cents: data.cents,
                      isInTune: data.isInTune,
                      hasSignal: data.hasSignal,
                    ),
                  ),
                  BlocBuilder<TunerBloc, TunerState>(
                    builder: (context, state) => _ReadoutCard(state: state),
                  ),
                  if (!kIsWeb)
                    BlocSelector<TunerBloc, TunerState, bool>(
                      selector: (state) => state is TunerPermissionDenied,
                      builder: (context, isDenied) => isDenied
                          ? OutlinedButton.icon(
                              onPressed: () => unawaited(openAppSettings()),
                              icon: const Icon(Icons.settings_outlined),
                              label: const Text('Открыть настройки'),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return BlocListener<TunerBloc, TunerState>(
      listenWhen: (previous, current) => _isInTune(current) && !_isInTune(previous),
      listener: (context, state) => unawaited(HapticFeedback.lightImpact()),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _retryAfterFailure(context),
        child: screen,
      ),
    );
  }
}

class _InstrumentPicker extends StatelessWidget {
  const new({required this.instrument});

  final Instrument instrument;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: SegmentedButton<Instrument>(
        showSelectedIcon: false,
        segments: [
          for (final value in Instrument.values)
            ButtonSegment<Instrument>(
              value: value,
              label: Text(value.label),
            ),
        ],
        selected: {instrument},
        onSelectionChanged: (selection) {
          final next = presetsFor(selection.first).first;
          context.read<TunerBloc>().add(TunerPresetSelected(next.id));
        },
      ),
    );
  }
}

class _TuningPicker extends StatelessWidget {
  const new({required this.instrument, required this.presetId});

  final Instrument instrument;
  final TuningId presetId;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final candidate in presetsFor(instrument))
          FilterChip(
            label: Text(candidate.title),
            selected: candidate.id == presetId,
            onSelected: (_) => context.read<TunerBloc>().add(TunerPresetSelected(candidate.id)),
          ),
      ],
    );
  }
}

class _StringPicker extends StatelessWidget {
  const new({required this.preset, required this.selectedStringIndex});

  final TuningPreset preset;
  final int? selectedStringIndex;

  @override
  Widget build(BuildContext context) {
    final labels = preset.stringLabels;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilterChip(
          label: const Text('Авто'),
          selected: selectedStringIndex == null,
          onSelected: (_) => context.read<TunerBloc>().add(const TunerStringSelected(null)),
        ),
        for (var i = 0; i < labels.length; i++)
          FilterChip(
            label: Text(labels[i]),
            selected: selectedStringIndex == i,
            onSelected: (_) => context.read<TunerBloc>().add(TunerStringSelected(i)),
          ),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const new({required this.cents, required this.isInTune, required this.hasSignal});

  final double? cents;
  final bool isInTune;
  final bool hasSignal;

  @override
  Widget build(BuildContext context) {
    return ArcNeedleGauge(
      cents: cents,
      isInTune: isInTune,
      hasSignal: hasSignal,
    );
  }
}

class _ReadoutCard extends StatelessWidget {
  const new({required this.state});

  final TunerState state;

  @override
  Widget build(BuildContext context) {
    final current = state;
    final listening = current is TunerListening ? current : null;
    final reading = listening?.reading;
    final cents = listening?.smoothedCents;

    return Card(
      child: Padding(
        padding: const .all(16.0),
        child: switch (current) {
          TunerInitial(isStarting: true) => const _StatusMessage(
            icon: Icons.hourglass_top,
            title: 'Запуск микрофона...',
            body: 'Разрешите доступ, если браузер или система его запросят.',
            trailing: CircularProgressIndicator(),
          ),
          TunerInitial() => const _StatusMessage(
            icon: Icons.mic_none,
            title: 'Микрофон включается...',
            body: 'Запрашиваем доступ к микрофону.',
          ),
          TunerPermissionDenied(permanentlyDenied: final permanentlyDenied) => _StatusMessage(
            icon: Icons.mic_off,
            title: 'Нет доступа к микрофону',
            body: permanentlyDenied
                ? kIsWeb
                      ? 'Разрешите доступ в настройках браузера.'
                      : 'Разрешите доступ в настройках приложения.'
                : 'Коснитесь экрана, чтобы запросить доступ к микрофону.',
          ),
          TunerError(message: final message) => _StatusMessage(
            icon: Icons.error_outline,
            title: 'Ошибка',
            body: '$message. Коснитесь экрана, чтобы повторить.',
          ),
          TunerListening() when reading == null => const _StatusMessage(
            icon: Icons.graphic_eq,
            title: 'Слушаю...',
            body: 'Поднесите инструмент к микрофону и сыграйте струну.',
          ),
          TunerListening() => _NoteReadout(
            reading: reading!,
            cents: cents ?? reading.cents,
            isInTune: listening?.isInTune ?? false,
            activeStringLabel: listening?.activeStringLabel,
            isAutoString: listening?.isAutoString ?? true,
          ),
        },
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 16.0,
      crossAxisAlignment: .start,
      children: [
        Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        Expanded(
          child: Column(
            spacing: 6.0,
            crossAxisAlignment: .start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _NoteReadout extends StatelessWidget {
  const new({
    required this.reading,
    required this.cents,
    required this.isInTune,
    required this.activeStringLabel,
    required this.isAutoString,
  });

  final PitchReading reading;
  final double cents;
  final bool isInTune;
  final String? activeStringLabel;
  final bool isAutoString;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = gaugeStatusColor(
      cents: cents,
      isInTune: isInTune,
      hasSignal: true,
      colorScheme: colorScheme,
    );
    final centsText = '${cents >= 0 ? '+' : '−'}${cents.abs().toStringAsFixed(1)} ¢';

    return Column(
      spacing: 8.0,
      crossAxisAlignment: .start,
      children: [
        Row(
          spacing: 12.0,
          crossAxisAlignment: .end,
          children: [
            Text(
              reading.spn,
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: .w700,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const .only(bottom: 8),
                child: Text(
                  reading.russianOctave,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: .center,
          children: [
            Text(
              '${reading.frequency.toStringAsFixed(1)} Гц',
              style: theme.textTheme.titleMedium,
            ),
            Text(
              centsText,
              style: theme.textTheme.titleMedium?.copyWith(
                color: statusColor,
                fontWeight: .w700,
              ),
            ),
            if (isInTune)
              Row(
                spacing: 4.0,
                mainAxisSize: .min,
                children: [
                  Icon(Icons.check_circle, size: 18, color: statusColor),
                  Text(
                    'В строе',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (activeStringLabel != null)
          Text(
            'Струна: $activeStringLabel${isAutoString ? ' · авто' : ''}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
