import 'package:blastano/app/app.dart';
import 'package:blastano/core/storage/preferences_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abre o app com preferências simuladas e um tamanho de tela.
Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> storedValues = const {},
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(storedValues);
  final preferences = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const BlastanoApp(),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}
