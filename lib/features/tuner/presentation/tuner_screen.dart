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

/// Single-screen tuner UI.
class TunerScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  var _wasInTune = false;

  @override
  Widget build(BuildContext context) {
    return BlocListener<TunerBloc, TunerState>(
      listener: _onStateChanged,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Тюнер'),
          actions: [
            IconButton(
              onPressed: _showHelp,
              tooltip: 'Справка',
              icon: const Icon(Icons.info_outline),
            ),
          ],
        ),
        body: BlocBuilder<TunerBloc, TunerState>(
          builder: (context, state) {
            final preset = state.preset;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _InstrumentPicker(preset: preset),
                        const SizedBox(height: 12),
                        _TuningPicker(preset: preset),
                        if (preset.openStrings.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _StringPicker(state: state),
                        ],
                        const SizedBox(height: 16),
                        _Gauge(state: state),
                        const SizedBox(height: 12),
                        _ReadoutCard(state: state),
                        const SizedBox(height: 16),
                        _ActionButton(state: state),
                        if (state is TunerPermissionDenied && !kIsWeb) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              unawaited(openAppSettings());
                            },
                            icon: const Icon(Icons.settings_outlined),
                            label: const Text('Открыть настройки'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _onStateChanged(
    BuildContext context,
    TunerState state,
  ) {
    final isInTune = state is TunerListening && state.isInTune;
    if (isInTune && !_wasInTune) {
      unawaited(HapticFeedback.lightImpact());
    }
    _wasInTune = isInTune;
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _HelpSheet(),
    );
  }
}

class _InstrumentPicker extends StatelessWidget {
  const new({required this.preset});

  final TuningPreset preset;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TunerBloc>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<Instrument>(
        showSelectedIcon: false,
        segments: [
          for (final instrument in Instrument.values)
            ButtonSegment<Instrument>(
              value: instrument,
              label: Text(instrument.label),
            ),
        ],
        selected: {preset.instrument},
        onSelectionChanged: (selection) {
          final instrument = selection.first;
          final next = presetsFor(instrument).first;
          bloc.add(TunerPresetSelected(next.id));
        },
      ),
    );
  }
}

class _TuningPicker extends StatelessWidget {
  const new({required this.preset});

  final TuningPreset preset;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TunerBloc>();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final candidate in presetsFor(preset.instrument))
          FilterChip(
            label: Text(candidate.title),
            selected: candidate.id == preset.id,
            onSelected: (_) => bloc.add(TunerPresetSelected(candidate.id)),
          ),
      ],
    );
  }
}

class _StringPicker extends StatelessWidget {
  const new({required this.state});

  final TunerState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TunerBloc>();
    final labels = state.preset.stringLabels;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilterChip(
          label: const Text('Авто'),
          selected: state.selectedStringIndex == null,
          onSelected: (_) => bloc.add(const TunerStringSelected(null)),
        ),
        for (var i = 0; i < labels.length; i++)
          FilterChip(
            label: Text(labels[i]),
            selected: state.selectedStringIndex == i,
            onSelected: (_) => bloc.add(TunerStringSelected(i)),
          ),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const new({required this.state});

  final TunerState state;

  @override
  Widget build(BuildContext context) {
    final current = state;
    final listening = current is TunerListening ? current : null;
    final cents = listening?.smoothedCents;
    return ArcNeedleGauge(
      cents: cents,
      isInTune: listening?.isInTune ?? false,
      hasSignal: cents != null,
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
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 176),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              reading.spn,
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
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
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${reading.frequency.toStringAsFixed(1)} Гц',
              style: theme.textTheme.titleMedium,
            ),
            Text(
              centsText,
              style: theme.textTheme.titleMedium?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (isInTune)
              Row(
                mainAxisSize: MainAxisSize.min,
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
  const new({required this.state});

  final TunerState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TunerBloc>();
    final current = state;
    if (current is TunerListening) {
      return FilledButton.icon(
        onPressed: () => bloc.add(const TunerStopped()),
        icon: const Icon(Icons.stop_rounded),
        label: const Text('Остановить'),
      );
    }
    if (current is TunerInitial && current.isStarting) {
      return FilledButton.icon(
        onPressed: null,
        icon: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: const Text('Запуск...'),
      );
    }
    final isRetry = current is TunerPermissionDenied || current is TunerError;
    return FilledButton.icon(
      onPressed: () => bloc.add(const TunerStarted()),
      icon: Icon(isRetry ? Icons.refresh : Icons.mic),
      label: Text(isRetry ? 'Повторить' : 'Начать'),
    );
  }
}

class _HelpSheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Как настроить', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(
            '1. Нажмите «Начать» и разрешите доступ к микрофону.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '2. Выберите инструмент и строй.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '3. Сыграйте струну и настраивайте её, пока стрелка не окажется в зелёной зоне.',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
