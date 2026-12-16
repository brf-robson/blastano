import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instância de [SharedPreferences], carregada em `main()` e injetada via
/// override no `ProviderScope`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider precisa ser sobrescrito no ProviderScope.',
  ),
);
