import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';

import '../support/fixtures/customer_fixture.dart';
import '../support/fixtures/device_statistics_fixture.dart';
import '../support/fixtures/service_order_fixture.dart';

/// OS completa ("vitrine") para capturar a tela de detalhes, abas e modais
/// com contatos, pagamentos, histórico do aparelho e outros aparelhos do
/// cliente. Os dados seguem o HTML do Stitch ("Detalhes da OS" e "encerrada").
ServiceOrder makeRichOsDetails({
  bool closed = false,
  bool includeFailedAutoNotification = true,
}) {
  final contacts = <ServiceOrderContact>[
    if (includeFailedAutoNotification)
      ServiceOrderContact(
        id: 3,
        type: 'mensagem',
        hasMadeContact: false,
        automated: true,
        deliveryStatus: 'FAILED',
        deviceStatus: 'PRONTO',
        lastContact: DateTime(2026, 12, 9, 11, 0),
        conversation: 'Notificação automática de Aparelho pronto via WhatsApp',
        phone: '11999991111',
        phoneLabel: 'Telefone principal',
      ),
    ServiceOrderContact(
      id: 1,
      type: 'mensagem',
      hasMadeContact: true,
      automated: true,
      deliveryStatus: 'SENT',
      lastContact: DateTime(2026, 12, 8, 16, 40),
      conversation: 'Confirmação de abertura da OS enviada via WhatsApp',
      phone: '11999991111',
      phoneLabel: 'Telefone principal',
    ),
    ServiceOrderContact(
      id: 2,
      type: 'pessoal',
      hasMadeContact: false,
      lastContact: DateTime(2026, 12, 5, 14, 15),
      conversation: 'Cliente vai trazer o carregador',
      technicianName: 'Mariana Souza',
      mainPhone: true,
    ),
  ];

  final payments = <ServiceOrderPayment>[
    if (closed) ...[
      ServiceOrderPayment(
        id: 1,
        paymentValue: const Money.fromCents(23000),
        paymentType: 'CREDITO',
        category: 'SERVICE',
        paymentDate: DateTime(2026, 12, 10, 16, 30),
        receivedBy: 'Mariana Souza',
      ),
      ServiceOrderPayment(
        id: 2,
        paymentValue: const Money.fromCents(5000),
        paymentType: 'PIX',
        category: 'taxa_orcamento',
        paymentDate: DateTime(2026, 12, 1, 10, 15),
        receivedBy: 'Mariana Souza',
      ),
    ],
  ];

  return buildServiceOrder(
    id: 6,
    status: closed ? StatusEnum.delivered : StatusEnum.ready,
    problem: 'Teclado com teclas falhando',
    observation: closed
        ? 'Teclado testado e aprovado na entrega'
        : 'Retorno de revisão',
    budget: 'Troca do teclado ABNT2',
    budgetFee: closed ? const Money.fromCents(5000) : const Money.fromCents(0),
    serviceValue: closed
        ? const Money.fromCents(28000)
        : const Money.fromCents(0),
    budgetFeeCollected: closed,
    urgency: false,
    revision: !closed,
    originOrderId: closed ? null : 842,
    warrantyDays: 90,
    warrantyUntil: closed ? DateTime(2027, 3, 10) : null,
    inWarranty: closed,
    entryDate: DateTime(2026, 12, 1, 9, 0),
    departureDate: closed ? DateTime(2026, 12, 10, 15, 0) : null,
    closedAt: closed ? DateTime(2026, 12, 10, 15, 0) : null,
    canUndoClose: closed,
    undoCloseUntil: closed
        ? DateTime.now().add(const Duration(hours: 23, minutes: 12))
        : null,
    technician: const ServiceOrderTechnician(id: 3, name: 'Mariana Souza'),
    accessories: const [
      ServiceOrderAccessory(id: 1, name: 'Carregador'),
      ServiceOrderAccessory(id: 2, name: 'Bolsa'),
      ServiceOrderAccessory(id: 3, name: 'Mouse'),
      ServiceOrderAccessory(id: 4, name: 'Fonte externa'),
    ],
    customerDevice: const ServiceOrderCustomerDevice(
      id: 6,
      code: 'AP-006',
      type: 'Notebook',
      brand: 'Lenovo',
      model: 'ThinkPad T14',
      colors: ['Preto', 'Prata'],
      physicalNotes: 'Risco na tampa',
    ),
    customer: const ServiceOrderCustomer(
      id: 10,
      name: 'Ana Beatriz Silva',
      cpf: '12345678901',
      notes: 'Prefere contato via WhatsApp',
      phones: [
        ServiceOrderCustomerPhone(
          id: 1,
          number: '11999991111',
          main: true,
          name: 'Principal',
        ),
        ServiceOrderCustomerPhone(
          id: 2,
          number: '11987654321',
          main: false,
          name: 'Trabalho',
        ),
      ],
    ),
    payments: payments,
    customerContacts: contacts,
    otherOrdersOfSameDevice: [
      buildServiceOrderSummary(
        id: 842,
        code: 'OS-0842',
        customerDeviceId: 6,
        customerDeviceCode: 'AP-006',
        customerName: 'Ana Beatriz Silva',
        type: 'Notebook',
        brand: 'Lenovo',
        model: 'ThinkPad T14',
        status: StatusEnum.delivered,
        problem: 'Atualização de firmware e limpeza interna',
        technicianId: 3,
        technicianName: 'Mariana Souza',
        entryDate: DateTime(2026, 3, 10, 9, 0),
        departureDate: DateTime(2026, 3, 14, 17, 0),
      ),
      buildServiceOrderSummary(
        id: 710,
        code: 'OS-0710',
        customerDeviceId: 6,
        customerDeviceCode: 'AP-006',
        customerName: 'Ana Beatriz Silva',
        type: 'Notebook',
        brand: 'Lenovo',
        model: 'ThinkPad T14',
        status: StatusEnum.delivered,
        problem: 'Troca do teclado ABNT2',
        serviceValue: const Money.fromCents(28000),
        technicianId: 3,
        technicianName: 'Mariana Souza',
        entryDate: DateTime(2025, 8, 2, 11, 20),
        departureDate: DateTime(2025, 8, 6, 16, 0),
      ),
    ],
    otherCustomerDevices: const [
      ServiceOrderOtherDevice(
        id: 2,
        code: 'AP-002',
        type: 'Celular',
        brand: 'Apple',
        model: 'iPhone 14',
        serialNumber: 'F2LX98K10P',
        lastOrderId: 2,
        lastOrderStatus: StatusEnum.inProgress,
      ),
      ServiceOrderOtherDevice(
        id: 1,
        code: 'AP-001',
        type: 'Celular',
        brand: 'Samsung',
        model: 'Galaxy S23',
        serialNumber: 'R58W4091AB',
        lastOrderId: 1,
        lastOrderStatus: StatusEnum.newDevice,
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

/// Dados próximos ao mock do Stitch para o cenário `home`: 4 abertos,
/// 2 de atenção (1 revisão + 1 urgente, sem interseção), 1 pronto e 2
/// encerrados nos últimos 30 dias.
DeviceStatistics makeStitchHomeStatistics() => makeDeviceStatistics(
  novo: StatisticsCount(total: 1, lastMonth: 0),
  emAndamento: StatisticsCount(total: 1, lastMonth: 0),
  aguardando: StatisticsCount(total: 1, lastMonth: 0),
  pronto: StatisticsCount(total: 1, lastMonth: 0),
  entregue: StatisticsCount(total: 1, lastMonth: 1),
  descartado: StatisticsCount(total: 1, lastMonth: 1),
  revisao: StatisticsCount(total: 1, lastMonth: 0),
  urgente: StatisticsCount(total: 1, lastMonth: 0),
  operationalAlerts: const OperationalAlerts(),
);

/// Cinco OS recentes no mesmo arranjo do Stitch (inclui urgência, revisão e
/// um card ímpar de OS entregue com data de saída).
List<ServiceOrderSummary> makeStitchHomeOrders() => [
  buildServiceOrderSummary(
    id: 1,
    type: 'Celular',
    brand: 'Samsung',
    model: 'Galaxy S23',
    status: StatusEnum.newDevice,
    problem: 'Tela trincada após queda',
    customerName: 'Ana Beatriz Silva',
    entryDate: DateTime(2026, 12, 6, 15, 36),
  ),
  buildServiceOrderSummary(
    id: 2,
    type: 'Celular',
    brand: 'Apple',
    model: 'iPhone 14 Pro',
    status: StatusEnum.inProgress,
    problem: 'Não carrega após contato com água',
    customerName: 'Carlos Eduardo Rocha',
    entryDate: DateTime(2026, 12, 5, 11, 20),
    urgency: true,
  ),
  buildServiceOrderSummary(
    id: 3,
    type: 'Notebook',
    brand: 'Apple',
    model: 'MacBook Air M2',
    status: StatusEnum.waitingApproval,
    problem: 'Teclado com teclas travando',
    customerName: 'Mariana Costa Lima',
    entryDate: DateTime(2026, 12, 4, 9, 45),
    revision: true,
  ),
  buildServiceOrderSummary(
    id: 4,
    type: 'Notebook',
    brand: 'Dell',
    model: 'XPS 13',
    status: StatusEnum.ready,
    problem: 'Limpeza interna e troca de pasta térmica',
    customerName: 'Rafael Mendes',
    entryDate: DateTime(2026, 12, 3, 17, 10),
  ),
  buildServiceOrderSummary(
    id: 0,
    type: 'Console',
    brand: 'Sony',
    model: 'PlayStation 5 Slim',
    status: StatusEnum.delivered,
    problem: 'Substituição de porta HDMI',
    customerName: 'Lucas Oliveira',
    entryDate: DateTime(2026, 12, 1, 14, 5),
    departureDate: DateTime(2026, 12, 3, 10, 15),
  ),
];

/// Estatísticas ricas para a HomePage com todos os cards, alertas operacionais
/// e últimas OS visualizadas preenchidas.
DeviceStatistics makeRichDashboardStatistics() => makeDeviceStatistics(
  novo: StatisticsCount(total: 8, lastMonth: 5),
  aguardando: StatisticsCount(total: 12, lastMonth: 7),
  emAndamento: StatisticsCount(total: 15, lastMonth: 9),
  pronto: StatisticsCount(total: 6, lastMonth: 4),
  entregue: StatisticsCount(total: 142, lastMonth: 28),
  descartado: StatisticsCount(total: 4, lastMonth: 1),
  revisao: StatisticsCount(total: 3, lastMonth: 2),
  urgente: StatisticsCount(total: 5, lastMonth: 3),
  operationalAlerts: const OperationalAlerts(
    readyAwaitingPickupCount: 4,
    withoutContactCount: 6,
    withoutContactWaitingCount: 4,
    withoutContactNotApprovedCount: 2,
    averageRepairDays: 4.3,
    averageRepairDaysByDeviceType: [
      AverageRepairDaysByDeviceType(
        deviceTypeId: 1,
        deviceTypeName: 'Televisor',
        averageDays: 3.8,
        sampleCount: 19,
      ),
      AverageRepairDaysByDeviceType(
        deviceTypeId: 2,
        deviceTypeName: 'Micro-ondas',
        averageDays: 2.5,
        sampleCount: 14,
      ),
    ],
  ),
);

/// Lista "vitrine" de clientes com diferentes perfis (OS abertas, múltiplos
/// aparelhos, observações, gênero, última visita).
List<MinifiedCustomerModel> makeRichMinifiedCustomers() => [
  makeMinifiedCustomer(
    customerId: 10,
    name: 'Maria Fernanda Silva',
    cpf: '52998224725',
    mainPhone: '11999990000',
    email: 'maria.fernanda@email.com',
    gender: 'F',
    devicesCount: 3,
    openOrdersCount: 2,
    lastVisitDate: DateTime(2026, 11, 24),
    notes: 'Prefere contato via WhatsApp no período da tarde.',
  ),
  makeMinifiedCustomer(
    customerId: 11,
    name: 'João Pedro Pereira',
    cpf: '39053344705',
    mainPhone: '11988887777',
    gender: 'M',
    devicesCount: 1,
    openOrdersCount: 1,
    lastVisitDate: DateTime(2026, 11, 18),
  ),
  makeMinifiedCustomer(
    customerId: 12,
    name: 'Oficina Central Eletrônica LTDA',
    cpf: '11222333000181',
    mainPhone: '1133334444',
    email: 'contato@oficinacentral.com.br',
    gender: 'O',
    devicesCount: 7,
    openOrdersCount: 0,
    lastVisitDate: DateTime(2026, 10, 30),
    notes: 'Cliente corporativo — emite NF-e.',
  ),
  makeMinifiedCustomer(
    customerId: 13,
    name: 'Ana Clara Costa',
    cpf: '71428793860',
    mainPhone: '11977776666',
    gender: 'F',
    devicesCount: 2,
    openOrdersCount: 1,
    lastVisitDate: DateTime(2026, 11, 19),
  ),
  makeMinifiedCustomer(
    customerId: 14,
    name: 'Roberto Nascimento',
    cpf: '01234567890',
    mainPhone: '11966665555',
    gender: 'M',
    devicesCount: 0,
    openOrdersCount: 0,
  ),
];

CustomerModel makeRichCustomerDetail() => makeCustomerModel(
  customerId: 10,
  name: 'Maria Fernanda Silva',
  cpf: '52998224725',
  gender: 'F',
  email: 'maria.fernanda@email.com',
  notes: 'Prefere contato via WhatsApp no período da tarde.',
  createdAt: DateTime(2025, 4, 12),
  phones: [
    PhoneModel(
      idCellphone: 1,
      number: '11999990000',
      main: true,
      name: 'Principal',
    ),
    PhoneModel(
      idCellphone: 2,
      number: '11988881111',
      main: false,
      name: 'Esposa',
    ),
    PhoneModel(
      idCellphone: 3,
      number: '1133332222',
      main: false,
      name: 'Trabalho',
    ),
  ],
);

/// Aparelhos físicos variados para o detalhe do cliente e tela de duplicados:
/// inclui garantia vigente, OS aberta, candidato duplicado e aparelho descartado.
List<CustomerDeviceSummary> makeRichCustomerDevices() => [
  CustomerDeviceSummary(
    id: 501,
    code: 'AP-501',
    customerId: 10,
    typeId: 1,
    typeName: 'Televisor',
    brandId: 1,
    brandName: 'Samsung',
    modelId: 1,
    modelName: 'UN50AU7700',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    label: 'Sala',
    serialNumber: 'SN-TV-998877',
    physicalNotes: 'Pequeno risco na moldura inferior direita.',
    orderCount: 3,
    lastOrder: CustomerDeviceOrderSummary(
      id: 1001,
      status: StatusEnum.ready,
      entryDate: DateTime(2026, 11, 20),
      problem: 'Não liga após queda de energia',
      budgetFee: const Money.fromCents(5000),
      serviceValue: const Money.fromCents(28000),
      revision: false,
      urgency: true,
      warrantyDays: 90,
      warrantyUntil: DateTime(2027, 2, 22),
      inWarranty: true,
      technicianName: 'Carlos',
    ),
    warrantyUntil: DateTime(2027, 2, 22),
    inWarranty: true,
    disposed: false,
    hasOpenOrder: true,
    openOrderId: 1001,
    duplicateCandidateIds: const [504],
  ),
  CustomerDeviceSummary(
    id: 504,
    code: 'AP-504',
    customerId: 10,
    typeId: 1,
    typeName: 'Televisor',
    brandId: 1,
    brandName: 'Samsung',
    modelId: 1,
    modelName: 'UN50AU7700',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    label: 'Quarto',
    orderCount: 1,
    lastOrder: CustomerDeviceOrderSummary(
      id: 842,
      status: StatusEnum.delivered,
      entryDate: DateTime(2026, 3, 10),
      departureDate: DateTime(2026, 3, 14),
      closedAt: DateTime(2026, 3, 14),
      problem: 'Atualização de firmware',
      budgetFee: Money.zero,
      serviceValue: const Money.fromCents(12000),
      revision: false,
      urgency: false,
      technicianName: 'Carlos',
    ),
    inWarranty: false,
    disposed: false,
    hasOpenOrder: false,
    duplicateCandidateIds: const [501],
  ),
  CustomerDeviceSummary(
    id: 502,
    code: 'AP-502',
    customerId: 10,
    typeId: 2,
    typeName: 'Micro-ondas',
    brandId: 2,
    brandName: 'Electrolux',
    modelId: 2,
    modelName: 'ME41X',
    colors: const [
      CustomerDeviceColor(id: 2, name: 'Inox'),
      CustomerDeviceColor(id: 1, name: 'Preto'),
    ],
    orderCount: 1,
    lastOrder: CustomerDeviceOrderSummary(
      id: 799,
      status: StatusEnum.disposed,
      entryDate: DateTime(2025, 6, 1),
      departureDate: DateTime(2025, 12, 5),
      closedAt: DateTime(2025, 12, 5),
      problem: 'Cavidade oxidada sem conserto',
      budgetFee: Money.zero,
      serviceValue: Money.zero,
      revision: false,
      urgency: false,
    ),
    disposed: true,
    hasOpenOrder: false,
    duplicateCandidateIds: const [],
  ),
];

List<DuplicateCandidateGroup> makeRichDuplicateGroups() {
  final devices = makeRichCustomerDevices();
  return [
    DuplicateCandidateGroup(
      customerId: 10,
      customerName: 'Maria Fernanda Silva',
      typeName: 'Televisor',
      brandName: 'Samsung',
      modelName: 'UN50AU7700',
      colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
      devices: [devices[0], devices[1]],
    ),
    const DuplicateCandidateGroup(
      customerId: 11,
      customerName: 'João Pedro Pereira',
      typeName: 'Micro-ondas',
      brandName: 'Electrolux',
      modelName: 'ME41X',
      colors: [CustomerDeviceColor(id: 2, name: 'Inox')],
      devices: [
        CustomerDeviceSummary(
          id: 601,
          code: 'AP-601',
          customerId: 11,
          typeId: 2,
          typeName: 'Micro-ondas',
          brandId: 2,
          brandName: 'Electrolux',
          modelId: 2,
          modelName: 'ME41X',
          colors: [CustomerDeviceColor(id: 2, name: 'Inox')],
          orderCount: 2,
          disposed: false,
          hasOpenOrder: false,
          duplicateCandidateIds: [602],
        ),
        CustomerDeviceSummary(
          id: 602,
          code: 'AP-602',
          customerId: 11,
          typeId: 2,
          typeName: 'Micro-ondas',
          brandId: 2,
          brandName: 'Electrolux',
          modelId: 2,
          modelName: 'ME41X',
          colors: [CustomerDeviceColor(id: 2, name: 'Inox')],
          orderCount: 1,
          disposed: false,
          hasOpenOrder: false,
          duplicateCandidateIds: [601],
        ),
      ],
    ),
  ];
}

List<CustomerLookupItem> makeRichCustomerLookupItems() => const [
  CustomerLookupItem(
    customerId: 10,
    name: 'Maria Fernanda Silva',
    cpf: '52998224725',
    primaryPhone: '11999990000',
    notes: 'Prefere WhatsApp',
    matchedBy: CustomerLookupMatch.customer,
  ),
  CustomerLookupItem(
    customerId: 11,
    name: 'João Pedro Pereira',
    cpf: '39053344705',
    primaryPhone: '11988887777',
    matchedBy: CustomerLookupMatch.device,
    matchedCustomerDeviceId: 502,
  ),
  CustomerLookupItem(
    customerId: 13,
    name: 'Ana Clara Costa',
    cpf: '71428793860',
    primaryPhone: '11977776666',
    matchedBy: CustomerLookupMatch.order,
    matchedServiceOrderId: 1003,
  ),
];
