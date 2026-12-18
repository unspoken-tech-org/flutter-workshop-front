import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/validation/catalog_validation_error.dart';

void main() {
  group('catalogValidationErrorMessage', () {
    ValidationFailure failure(
      String message, {
      String code = 'erro.validacao',
    }) => ValidationFailure(message: message, code: code, statusCode: 400);

    test('lista um campo inexistente com mensagem amigável', () {
      final message = catalogValidationErrorMessage(
        failure(
          "Tipo 'Furadeira' não existe no catálogo; "
          'selecione ou crie pelo campo',
        ),
      );

      expect(message, isNotNull);
      expect(message, contains('Tipo'));
      expect(message, contains('não existe no catálogo'));
      expect(message, contains('Selecione ou crie'));
    });

    test('lista múltiplos campos inexistentes de forma legível', () {
      final message = catalogValidationErrorMessage(
        failure(
          "Tipo 'X' não existe no catálogo; selecione ou crie pelo campo; "
          "Marca 'Y' não existe no catálogo; selecione ou crie pelo campo; "
          "Modelo 'Z' não existe no catálogo; selecione ou crie pelo campo",
        ),
      );

      expect(message, contains('Tipo, Marca e Modelo não existem no catálogo'));
      expect(message, contains('Selecione ou crie cada item'));
    });

    test('ignora mensagens de obrigatoriedade do Bean Validation', () {
      expect(
        catalogValidationErrorMessage(
          failure('O tipo do aparelho é obrigatório'),
        ),
        isNull,
      );
      expect(
        catalogValidationErrorMessage(
          failure('O modelo do aparelho é obrigatório'),
        ),
        isNull,
      );
    });

    test('extrai o campo do prefixo, não do valor entre aspas', () {
      final message = catalogValidationErrorMessage(
        failure(
          "Tipo 'Lavadora Marca X Modelo Y' não existe no catálogo; "
          'selecione ou crie pelo campo',
        ),
      );

      expect(message, isNotNull);
      expect(message, contains('Tipo não existe no catálogo'));
      expect(message, isNot(contains('Marca')));
      expect(message, isNot(contains('Modelo')));
    });

    test('ignora outros códigos e mensagens fora do catálogo', () {
      expect(
        catalogValidationErrorMessage(
          failure("Tipo 'X' não existe no catálogo", code: 'outro.codigo'),
        ),
        isNull,
      );
      expect(
        catalogValidationErrorMessage(failure('Cliente inválido')),
        isNull,
      );
      expect(catalogValidationErrorMessage(const NetworkFailure()), isNull);
    });
  });
}
