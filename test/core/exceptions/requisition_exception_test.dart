import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/exceptions/requisition_exception.dart';

void main() {
  group('RequisitionException.fromJson', () {
    test('usa mensagem padrão e código vazio quando a API devolve null', () {
      final ex = RequisitionException.fromJson(<String, dynamic>{
        'message': null,
        'code': null,
      });

      expect(ex.message, isNotEmpty);
      expect(ex.code, isEmpty);
    });
  });
}
