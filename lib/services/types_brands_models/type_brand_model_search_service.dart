import 'package:dio/dio.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';

class TypeBrandModelSearchService {
  TypeBrandModelSearchService(this._api);

  final ApiClient _api;

  Future<Result<Page<Type>>> searchTypes(
    String? query, {
    int page = 0,
    int size = 15,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/type/search',
        data: {'query': query, 'page': page, 'size': size},
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => Type.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  Future<Result<Page<Brand>>> searchBrands(
    String? query, {
    int page = 0,
    int size = 15,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/brand/search',
        data: {'query': query, 'page': page, 'size': size},
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => Brand.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  /// Modelos da marca. Com [typeId], mantém o contrato de tipos
  /// (`inSelectedType`/`typeNames` dos outros tipos, `includeOtherTypes`);
  /// sem `typeId` (tipo ainda não escolhido), envia sem `typeId` e recebe os
  /// modelos da marca em todos os tipos.
  Future<Result<Page<Model>>> searchModels(
    int? typeId,
    int brandId,
    String? query, {
    int page = 0,
    int size = 15,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/model/search',
        data: {
          if (typeId != null) 'typeId': typeId,
          'brandId': brandId,
          'query': query,
          'page': page,
          'size': size,
          if (typeId != null) 'includeOtherTypes': true,
        },
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => Model.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  /// Registro com o mesmo nome ou parecidos com [name], antes de criar.
  ///
  /// Silenciosa: é uma checagem auxiliar, então a falha não vira mensagem
  /// global (`GlobalErrorInterceptor`) e o chamador segue com a criação.
  Future<Result<CatalogSimilarity>> findSimilar(
    CatalogKind kind,
    String name, {
    int? brandId,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/catalogs/similar',
        data: {'kind': kind.apiValue, 'name': name, 'brandId': brandId},
        options: Options(extra: {'silent': true}),
      ),
      decode: (data) => CatalogSimilarity.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Type>> createType(String name) {
    return _api.send(
      (dio) => dio.post<dynamic>('/v1/type', data: {'type': name}),
      expectedStatus: {201},
      decode: (data) => Type.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Brand>> createBrand(String name) {
    return _api.send(
      (dio) => dio.post<dynamic>('/v1/brand', data: {'brand': name}),
      expectedStatus: {201},
      decode: (data) => Brand.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Model>> createModel(String name) {
    return _api.send(
      (dio) => dio.post<dynamic>('/v1/model', data: {'model': name}),
      expectedStatus: {201},
      decode: (data) => Model.fromJson(asJsonMap(data)),
    );
  }
}
