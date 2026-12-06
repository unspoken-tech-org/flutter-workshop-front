import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

void main() {
  group('StatusEnum', () {
    test('fromDbName retorna unknown para valores desconhecidos e null', () {
      expect(StatusEnum.fromDbName('STATUS_FUTURO'), StatusEnum.unknown);
      expect(StatusEnum.fromDbName(''), StatusEnum.unknown);
      expect(StatusEnum.fromDbName(null), StatusEnum.unknown);
    });

    test('selectableValues não inclui unknown', () {
      expect(StatusEnum.selectableValues, isNot(contains(StatusEnum.unknown)));
      expect(StatusEnum.selectableValues.length, StatusEnum.values.length - 1);
    });
  });
}
