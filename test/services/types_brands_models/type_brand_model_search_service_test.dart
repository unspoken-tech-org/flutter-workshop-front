import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/http/interceptors/global_error_interceptor.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/services/types_brands_models/type_brand_model_search_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

void main() {
  TypeBrandModelSearchService serviceWith(StubHttpClientAdapter adapter) =>
      TypeBrandModelSearchService(ApiClient(testDio(adapter)));

  group('findSimilar', () {
    test('envia kind, name e brandId e lê os parecidos na ordem', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'existing': null,
          'similar': [
            {'id': 12, 'name': 'electrolux', 'deviceCount': 873},
            {'id': 3, 'name': 'eletro', 'deviceCount': 1},
          ],
        },
      );

      final result = await serviceWith(
        adapter,
      ).findSimilar(CatalogKind.brand, 'eletroluxx');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/v1/catalogs/similar');
      expect(request.data, {
        'kind': 'BRAND',
        'name': 'eletroluxx',
        'brandId': null,
      });
      final similarity = result.valueOrNull!;
      expect(similarity.existing, isNull);
      expect(similarity.similar.map((m) => (m.id, m.name, m.deviceCount)), [
        (12, 'electrolux', 873),
        (3, 'eletro', 1),
      ]);
    });

    test('modelo envia a marca e lê o registro existente', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'existing': {'id': 5, 'name': 'stk13', 'deviceCount': 4},
          'similar': <Object>[],
        },
      );

      final result = await serviceWith(
        adapter,
      ).findSimilar(CatalogKind.model, 'STK-13', brandId: 7);

      expect(adapter.requests.single.data, {
        'kind': 'MODEL',
        'name': 'STK-13',
        'brandId': 7,
      });
      expect(result.valueOrNull!.existing!.id, 5);
      expect(result.valueOrNull!.similar, isEmpty);
    });

    test('falha do servidor não vira mensagem global', () async {
      final messages = <UiMessage>[];
      final dio = testDio(StubHttpClientAdapter.json(status: 500))
        ..interceptors.add(GlobalErrorInterceptor(onMessage: messages.add));

      final result = await TypeBrandModelSearchService(
        ApiClient(dio),
      ).findSimilar(CatalogKind.type, 'ventilador');

      expect(result, isA<Err<CatalogSimilarity>>());
      expect(messages, isEmpty);
    });
  });

  group('searchModels', () {
    Map<String, Object?> page(List<Object?> content) => {
      'content': content,
      'last': true,
      'totalPages': 1,
      'totalElements': content.length,
      'size': 15,
      'number': 0,
    };

    test('pede os modelos de outros tipos e mantém a ordem da API', () async {
      final adapter = StubHttpClientAdapter.json(
        data: page([
          {
            'idModel': 9,
            'model': 'stk13',
            'inSelectedType': false,
            'typeNames': ['aspirador vertical', 'aspirador'],
          },
          {
            'idModel': 2,
            'model': 'stk12',
            'inSelectedType': true,
            'typeNames': <String>[],
          },
        ]),
      );

      final result = await serviceWith(adapter).searchModels(1, 7, 'stk');

      expect(adapter.requests.single.path, '/v1/model/search');
      expect(adapter.requests.single.data, {
        'typeId': 1,
        'brandId': 7,
        'query': 'stk',
        'page': 0,
        'size': 15,
        'includeOtherTypes': true,
      });
      final models = result.valueOrNull!.content;
      expect(models.map((m) => m.idModel), [9, 2]);
      expect(models.first.inSelectedType, isFalse);
      expect(models.first.typeNames, ['aspirador vertical', 'aspirador']);
      expect(models.last.inSelectedType, isTrue);
    });

    test('sem typeId envia sem o campo e usa typeId opcional', () async {
      final adapter = StubHttpClientAdapter.json(
        data: page([
          {
            'idModel': 9,
            'model': 'stk13',
            'inSelectedType': false,
            'typeNames': ['aspirador vertical', 'aspirador'],
          },
        ]),
      );

      final result = await serviceWith(adapter).searchModels(null, 7, 'stk');

      final request = adapter.requests.single;
      expect(request.path, '/v1/model/search');
      expect(request.data, {
        'brandId': 7,
        'query': 'stk',
        'page': 0,
        'size': 15,
      });
      final data = request.data as Map<String, Object?>;
      expect(data.containsKey('typeId'), isFalse);
      expect(result.valueOrNull!.content.single.inSelectedType, isFalse);
    });

    test('sem os campos novos o modelo é do tipo selecionado', () async {
      final adapter = StubHttpClientAdapter.json(
        data: page([
          {'idModel': 2, 'model': 'stk12'},
        ]),
      );

      final result = await serviceWith(adapter).searchModels(1, 7, 'stk');

      final model = result.valueOrNull!.content.single;
      expect(model.inSelectedType, isTrue);
      expect(model.typeNames, isEmpty);
    });
  });
}
