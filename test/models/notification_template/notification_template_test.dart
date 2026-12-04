import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';

void main() {
  group('NotificationTemplate.fromJson', () {
    test('lê chave, textos, toggle e data de atualização', () {
      final template = NotificationTemplate.fromJson({
        'key': 'SERVICE_ORDER_READY',
        'body': 'Olá {cliente}, seu {aparelho} está pronto!',
        'defaultBody': 'Olá {cliente}, seu {aparelho} está pronto!',
        'enabled': false,
        'updatedAt': '2026-12-03T10:15:30',
      });

      expect(template.key, 'SERVICE_ORDER_READY');
      expect(template.body, 'Olá {cliente}, seu {aparelho} está pronto!');
      expect(template.defaultBody, template.body);
      expect(template.enabled, isFalse);
      expect(template.updatedAt, DateTime(2026, 12, 3, 10, 15, 30));
      expect(template.type, NotificationTemplateKey.serviceOrderReady);
      expect(template.title, 'Aparelho pronto');
      expect(template.sortOrder, 1);
    });

    test('aceita corpo sem updatedAt e chave desconhecida', () {
      final template = NotificationTemplate.fromJson({
        'key': 'UNKNOWN',
        'body': 'texto',
        'defaultBody': 'texto',
      });

      expect(template.updatedAt, isNull);
      expect(template.type, isNull);
      expect(template.title, 'UNKNOWN');
      expect(template.sortOrder, NotificationTemplateKey.values.length);
    });

    test('trata enabled ausente como desabilitado', () {
      final template = NotificationTemplate.fromJson({
        'key': NotificationTemplateKey.serviceOrderCreated.apiValue,
        'body': 'x',
      });

      expect(template.enabled, isFalse);
    });
  });

  group('NotificationTemplate.render', () {
    const variables = NotificationTemplateVariables(
      customer: 'Maria Silva',
      order: '1001',
      device: 'Televisor Samsung UN50',
      amount: Money.fromCents(123456),
      balance: Money.fromCents(3000),
      accessories: 'carregador, capa e película',
      defect: 'Não liga',
      report: 'Troca da placa principal',
      warranty: '12/03/2026',
    );

    test('substitui todos os placeholders suportados como a API', () {
      const template = NotificationTemplate(
        key: 'SERVICE_ORDER_READY',
        body:
            'Olá {cliente}, seu {aparelho} (OS #{os}) está pronto! '
            'Valor: {valor}. Saldo: {saldo}. '
            'Acessórios: {acessorios}. Defeito: {defeito}. '
            'Laudo: {laudo}. Garantia: {garantia}.',
        enabled: true,
      );

      expect(
        template.render(variables),
        'Olá Maria Silva, seu Televisor Samsung UN50 (OS #1001) está pronto! '
        'Valor: R\$ 1.234,56. Saldo: R\$ 30,00. '
        'Acessórios: carregador, capa e película. Defeito: Não liga. '
        'Laudo: Troca da placa principal. Garantia: 12/03/2026.',
      );
    });

    test('mantém placeholders desconhecidos intactos', () {
      expect(variables.applyTo('Oi {clientee}'), 'Oi {clientee}');
    });

    test('descreve o aparelho ignorando partes vazias', () {
      expect(
        NotificationTemplateVariables.describeDevice('Celular', '', 'A10'),
        'Celular A10',
      );
      expect(
        NotificationTemplateVariables.describeDevice(null, ' ', null),
        'aparelho',
      );
    });

    test('formatAccessories segue a regra "a, b e c" da API', () {
      expect(
        NotificationTemplateVariables.formatAccessories(const []),
        'nenhum acessório',
      );
      expect(
        NotificationTemplateVariables.formatAccessories(const [null, '  ']),
        'nenhum acessório',
      );
      expect(
        NotificationTemplateVariables.formatAccessories(const ['carregador']),
        'carregador',
      );
      expect(
        NotificationTemplateVariables.formatAccessories(const [
          'carregador',
          'capa',
        ]),
        'carregador e capa',
      );
      expect(
        NotificationTemplateVariables.formatAccessories(const [
          'carregador',
          'capa',
          'película',
        ]),
        'carregador, capa e película',
      );
    });

    test('formatAccessories remove repetidos após trim mantendo a ordem', () {
      expect(
        NotificationTemplateVariables.formatAccessories(const [
          'carregador',
          ' carregador ',
          'carregador',
        ]),
        'carregador',
      );
      expect(
        NotificationTemplateVariables.formatAccessories(const [
          'capa',
          'carregador',
          'capa',
          'película',
        ]),
        'capa, carregador e película',
      );
    });

    test('orDefault usa o padrão quando o campo está vazio', () {
      expect(
        NotificationTemplateVariables.orDefault(null, 'defeito não informado'),
        'defeito não informado',
      );
      expect(
        NotificationTemplateVariables.orDefault('   ', 'laudo não informado'),
        'laudo não informado',
      );
      expect(
        NotificationTemplateVariables.orDefault(
          '  Não liga  ',
          'defeito não informado',
        ),
        'Não liga',
      );
    });

    test('formatWarranty usa dd/MM/yyyy e "sem garantia" sem data', () {
      expect(
        NotificationTemplateVariables.formatWarranty(DateTime(2026, 3, 12)),
        '12/03/2026',
      );
      expect(
        NotificationTemplateVariables.formatWarranty(null),
        'sem garantia',
      );
    });
  });

  group('NotificationTemplateUpdate', () {
    test('serializa apenas os campos informados', () {
      expect(const NotificationTemplateUpdate(body: 'novo').toJson(), {
        'body': 'novo',
      });
      expect(const NotificationTemplateUpdate(enabled: false).toJson(), {
        'enabled': false,
      });
      expect(const NotificationTemplateUpdate.restoreDefault().toJson(), {
        'restoreDefault': true,
      });
      expect(
        const NotificationTemplateUpdate(body: 'novo', enabled: true).toJson(),
        {'body': 'novo', 'enabled': true},
      );
    });

    test('recusa body junto com restoreDefault', () {
      expect(
        () => NotificationTemplateUpdate(body: 'novo', restoreDefault: true),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
