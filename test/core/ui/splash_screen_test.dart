import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_tuner/core/theme/app_theme.dart';
import 'package:simple_tuner/core/ui/splash_screen.dart';

void main() {
  testWidgets('shows the tuner mark and name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTunerTheme(),
        home: const SplashScreen(),
      ),
    );

    expect(find.text('Тюнер'), findsOneWidget);
    expect(find.text('Хроматический тюнер'), findsOneWidget);
    expect(find.byIcon(Icons.speed_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
