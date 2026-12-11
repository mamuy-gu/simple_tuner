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

  @override
  Widget build(BuildContext context) {
    return BlocListener<TunerBloc, TunerState>(
      listenWhen: (previous, current) => _isInTune(current) && !_isInTune(previous),
      listener: (context, state) => unawaited(HapticFeedback.lightImpact()),
      child: Scaffold(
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
                    BlocSelector<TunerBloc, TunerState, _ActionKind>(
                      selector: (state) => switch (state) {
                        TunerListening() => .stop,
                        TunerInitial(isStarting: true) => .starting,
                        TunerPermissionDenied() => .retry,
                        TunerError() => .retry,
                        TunerInitial() => .start,
                      },
                      builder: (context, kind) => _ActionButton(kind: kind),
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
            title: 'Микрофон выключен',
            body: 'Нажмите «Начать» и поднесите инструмент к микрофону.',
          ),
          TunerPermissionDenied(permanentlyDenied: final permanentlyDenied) => _StatusMessage(
            icon: Icons.mic_off,
            title: 'Нет доступа к микрофону',
            body: permanentlyDenied
                ? kIsWeb
                      ? 'Разрешите доступ в настройках браузера.'
                      : 'Разрешите доступ в настройках приложения.'
                : 'Разрешите доступ к микрофону, чтобы начать настройку.',
          ),
          TunerError(message: final message) => _StatusMessage(
            icon: Icons.error_outline,
            title: 'Ошибка',
            body: message,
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
      crossAxisAlignment: .start,
      children: [
        Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 16),
          trailing!,
        ],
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
      crossAxisAlignment: .start,
      children: [
        Row(
          crossAxisAlignment: .end,
          children: [
            Text(
              reading.spn,
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: .w700,
              ),
            ),
            const SizedBox(width: 12),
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
        const SizedBox(height: 8),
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
                mainAxisSize: .min,
                children: [
                  Icon(Icons.check_circle, size: 18, color: statusColor),
                  const SizedBox(width: 4),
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
        if (activeStringLabel != null) ...[
          const SizedBox(height: 10),
          Text(
            'Струна: $activeStringLabel${isAutoString ? ' · авто' : ''}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const new({required this.kind});

  final _ActionKind kind;

  @override
  Widget build(BuildContext context) {
    return switch (kind) {
      _ActionKind.stop => FilledButton.icon(
        onPressed: () => context.read<TunerBloc>().add(const TunerStopped()),
        icon: const Icon(Icons.stop_rounded),
        label: const Text('Остановить'),
      ),
      _ActionKind.starting => FilledButton.icon(
        onPressed: null,
        icon: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: const Text('Запуск...'),
      ),
      _ActionKind.retry => FilledButton.icon(
        onPressed: () => context.read<TunerBloc>().add(const TunerStarted()),
        icon: const Icon(Icons.refresh),
        label: const Text('Повторить'),
      ),
      _ActionKind.start => FilledButton.icon(
        onPressed: () => context.read<TunerBloc>().add(const TunerStarted()),
        icon: const Icon(Icons.mic),
        label: const Text('Начать'),
      ),
    };
  }
}

enum _ActionKind { stop, starting, retry, start }
