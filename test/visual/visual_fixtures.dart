import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';

import '../support/fixtures/service_order_fixture.dart';

/// OS completa ("vitrine") para capturar a tela de detalhes, abas e modais
/// com contatos, pagamentos, histórico do aparelho e outros aparelhos do cliente.
ServiceOrder makeRichOsDetails() {
  return buildServiceOrder(
    id: 1001,
    status: StatusEnum.ready,
    problem: 'Não liga após queda de energia; fonte sem tensão no secundário',
    observation: 'Cliente solicitou aviso por WhatsApp antes da retirada.',
    budget: 'Troca da placa fonte e revisão dos capacitores de saída.',
    budgetFee: const Money.fromCents(5000),
    serviceValue: const Money.fromCents(28000),
    budgetFeeCollected: true,
    urgency: true,
    warrantyDays: 90,
    warrantyUntil: DateTime(2026, 12, 20),
    inWarranty: true,
    accessories: const [
      ServiceOrderAccessory(id: 1, name: 'Cabo de força'),
      ServiceOrderAccessory(id: 2, name: 'Controle remoto'),
      ServiceOrderAccessory(id: 3, name: 'Base de mesa'),
    ],
    customer: const ServiceOrderCustomer(
      id: 10,
      name: 'Maria Fernanda Silva',
      cpf: '12345678901',
      phones: [
        ServiceOrderCustomerPhone(id: 1, number: '11999990000', main: true),
        ServiceOrderCustomerPhone(id: 2, number: '11988881111', main: false),
      ],
    ),
    payments: [
      ServiceOrderPayment(
        id: 1,
        paymentValue: const Money.fromCents(10000),
        paymentType: 'PIX',
        category: 'SERVICE',
        paymentDate: DateTime(2026, 11, 22, 14, 30),
        receivedBy: 'Carlos',
      ),
    ],
    customerContacts: [
      ServiceOrderContact(
        id: 1,
        type: 'WHATSAPP',
        hasMadeContact: true,
        lastContact: DateTime(2026, 11, 21, 10, 15),
        conversation: 'Orçamento enviado e aprovado pelo cliente.',
        technicianName: 'Carlos',
        phone: '11999990000',
      ),
      ServiceOrderContact(
        id: 2,
        type: 'PHONE',
        hasMadeContact: true,
        lastContact: DateTime(2026, 11, 24, 16, 40),
        conversation: 'Avisado que o aparelho está pronto para retirada.',
        technicianName: 'Carlos',
        phone: '11999990000',
      ),
    ],
    otherOrdersOfSameDevice: [
      buildServiceOrderSummary(
        id: 842,
        customerName: 'Maria Fernanda Silva',
        status: StatusEnum.delivered,
        problem: 'Atualização de firmware e limpeza interna',
        entryDate: DateTime(2026, 3, 10, 9, 0),
        departureDate: DateTime(2026, 3, 14, 17, 0),
      ),
    ],
    otherCustomerDevices: const [
      ServiceOrderOtherDevice(
        id: 502,
        code: 'AP-502',
        type: 'Micro-ondas',
        brand: 'Electrolux',
        model: 'ME41X',
        lastOrderId: 990,
        lastOrderStatus: StatusEnum.delivered,
      ),
      ServiceOrderOtherDevice(
        id: 503,
        code: 'AP-503',
        type: 'Cafeteira',
        brand: 'Nespresso',
        model: 'Essenza Mini',
        lastOrderId: 1005,
        lastOrderStatus: StatusEnum.inProgress,
      ),
    ],
  );
}

/// Lista "vitrine" (Kitchen Sink) com 6 cards cobrindo os principais status,
/// badges (urgência, revisão, garantia) e variações de tamanho de texto.
List<ServiceOrderSummary> makeRichOsList() => [
  buildServiceOrderSummary(
    id: 1001,
    customerDeviceId: 501,
    customerDeviceCode: 'AP-501',
    customerName: 'Maria Fernanda Silva',
    type: 'Televisor',
    brand: 'Samsung',
    model: 'UN50AU7700',
    status: StatusEnum.inProgress,
    problem: 'Não liga após queda de energia; cliente pediu prioridade',
    urgency: true,
    entryDate: DateTime(2026, 11, 20, 10, 0),
  ),
  buildServiceOrderSummary(
    id: 1002,
    customerDeviceId: 502,
    customerDeviceCode: 'AP-502',
    customerName: 'João Pedro Pereira',
    type: 'Micro-ondas',
    brand: 'Electrolux',
    model: 'ME41X',
    status: StatusEnum.ready,
    problem: 'Não aquece; troca de magnetron concluída',
    entryDate: DateTime(2026, 11, 18, 14, 20),
  ),
  buildServiceOrderSummary(
    id: 1003,
    customerDeviceId: 503,
    customerDeviceCode: 'AP-503',
    customerName: 'Ana Clara Costa',
    type: 'Notebook',
    brand: 'Dell',
    model: 'Inspiron 15',
    status: StatusEnum.waitingApproval,
    problem: 'Tela piscando em ângulo específico (revisão de garantia)',
    revision: true,
    entryDate: DateTime(2026, 11, 19, 9, 15),
  ),
  buildServiceOrderSummary(
    id: 1004,
    customerDeviceId: 504,
    customerDeviceCode: 'AP-504',
    customerName: 'Carlos Eduardo Souza',
    type: 'Caixa de Som',
    brand: 'JBL',
    model: 'Boombox 3',
    status: StatusEnum.approved,
    problem: 'Conector USB-C solto na placa principal',
    entryDate: DateTime(2026, 11, 21, 11, 0),
  ),
  buildServiceOrderSummary(
    id: 1005,
    customerDeviceId: 505,
    customerDeviceCode: 'AP-505',
    customerName: 'Beatriz Almeida',
    type: 'Cafeteira',
    brand: 'Nespresso',
    model: 'Vertuo Pop',
    status: StatusEnum.newDevice,
    problem: 'Vazamento de água na base durante extração',
    entryDate: DateTime(2026, 11, 24, 8, 45),
  ),
  buildServiceOrderSummary(
    id: 1006,
    customerDeviceId: 506,
    customerDeviceCode: 'AP-506',
    customerName: 'Roberto Nascimento',
    type: 'Televisor',
    brand: 'LG',
    model: '55UQ8050',
    status: StatusEnum.delivered,
    problem: 'Troca de kit de barras de LED',
    entryDate: DateTime(2026, 11, 5, 16, 0),
    departureDate: DateTime(2026, 11, 12, 17, 30),
  ),
];
