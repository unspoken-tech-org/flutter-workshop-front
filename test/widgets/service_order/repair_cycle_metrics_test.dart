import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/service_order/repair_cycle_metrics.dart';

void main() {
  group('RepairCycleMetrics.formatDays', () {
    test('arredonda para o inteiro mais próximo', () {
      expect(RepairCycleMetrics.formatDays(3.4), '3 dias');
      expect(RepairCycleMetrics.formatDays(3.6), '4 dias');
      expect(RepairCycleMetrics.formatDays(4.25), '4 dias');
    });

    test('usa singular quando o inteiro arredondado é 1', () {
      expect(RepairCycleMetrics.formatDays(1.0), '1 dia');
      expect(RepairCycleMetrics.formatDays(1.2), '1 dia');
      expect(RepairCycleMetrics.formatDays(0.6), '1 dia');
    });

    test('usa plural em zero e demais valores', () {
      expect(RepairCycleMetrics.formatDays(0), '0 dias');
      expect(RepairCycleMetrics.formatDays(2.4), '2 dias');
    });

    test('informa ausência de amostra', () {
      expect(RepairCycleMetrics.formatDays(null), 'Sem amostra');
    });
  });
}
