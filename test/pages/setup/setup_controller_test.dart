import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/setup/setup_controller.dart';

import '../../support/fakes/fake_auth_service.dart';

void main() {
  group('SetupController.authenticate', () {
    test('remove espaços antes e depois da API key', () async {
      final authService = FakeAuthService();
      final controller = SetupController(authService: authService);

      final ok = await controller.authenticate('  my-secret-key\n');

      expect(ok, isTrue);
      expect(authService.lastApiKey, 'my-secret-key');
    });
  });
}
