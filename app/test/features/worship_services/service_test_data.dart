import 'package:blastano/features/worship_services/domain/service_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

// Ids inventados, no formato que o repertório grava.
const songA = 'a0000000-0000-4000-8000-000000000001';
const songB = 'b0000000-0000-4000-8000-000000000002';

/// Recusa por causa de [field].
Matcher refuses(ServiceField field) => throwsA(
  isA<InvalidServiceFieldException>().having((e) => e.field, 'campo', field),
);
