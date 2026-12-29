import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/storage/preferences_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Carregado antes do primeiro frame para que o perfil salvo já esteja
  // disponível no roteamento inicial (sem "piscar" a tela de seleção).
  final preferences = await SharedPreferences.getInstance();

  runApp(appRoot(preferences: preferences));
}

/// O app com os providers. Os testes usam a mesma raiz, com [overrides].
Widget appRoot({
  required SharedPreferences preferences,
  List<Override> overrides = const [],
}) => ProviderScope(
  // Sem a repetição automática do Riverpod: ela segura a tela em
  // "carregando" por 38 s antes de entregar o erro. Os dados estão no próprio
  // aparelho e o Drift devolve sempre o mesmo erro de abertura, então repetir
  // sozinho não resolve. Um provider que use a rede pode ligar a sua.
  retry: (_, _) => null,
  overrides: [
    sharedPreferencesProvider.overrideWithValue(preferences),
    ...overrides,
  ],
  child: const BlastanoApp(),
);
