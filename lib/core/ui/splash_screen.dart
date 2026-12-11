import 'package:material_ui/material_ui.dart';

/// Full-screen startup splash with a tuner-themed mark.
class SplashScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: .min,
          spacing: 24.0,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: .82, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: _TunerMark(colorScheme: colorScheme),
            ),
            Column(
              spacing: 8.0,
              children: [
                Text(
                  'Тюнер',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: .w700),
                ),
                Text(
                  'Хроматический тюнер',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

class _TunerMark extends StatelessWidget {
  const new({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        shape: .circle,
        gradient: LinearGradient(
          begin: .topLeft,
          end: .bottomRight,
          colors: [colorScheme.primary, colorScheme.tertiary],
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 40,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Stack(
        alignment: .center,
        children: [
          Icon(
            Icons.speed_rounded,
            size: 58,
            color: colorScheme.onPrimary,
          ),
          Positioned(
            right: 24,
            bottom: 24,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                shape: .circle,
              ),
              child: Icon(
                Icons.music_note_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
