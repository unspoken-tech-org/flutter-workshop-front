class MockCustomerListItem {
  final int customerId;
  final String name;
  final String cpf;
  final String mainPhone;
  final String? email;
  final String? gender;
  final List<({String name, String number})> secondaryPhones;

  /// Observações do cliente (proposta D-14, `customers.notes`).
  final String? notes;

  const MockCustomerListItem({
    required this.customerId,
    required this.name,
    required this.cpf,
    required this.mainPhone,
    this.email,
    this.gender,
    this.secondaryPhones = const [],
    this.notes,
  });
}

/// Resumo de atividade do cliente (agregado — viria da API junto da listagem).
class MockCustomerActivity {
  final int devicesCount;
  final int openOrdersCount;
  final DateTime? lastOrderDate;

  const MockCustomerActivity({
    required this.devicesCount,
    required this.openOrdersCount,
    this.lastOrderDate,
  });

  bool get isNew => devicesCount == 0;
}

class CustomersListMockData {
  static const List<MockCustomerListItem> initialCustomers = [
    MockCustomerListItem(
      customerId: 101,
      notes: 'Cliente frequente — prefere contato por WhatsApp.',
      name: 'carlos eduardo silva',
      cpf: '31245890012',
      mainPhone: '11998421130',
      email: 'carlos.silva@email.com',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 102,
      notes:
          'Equipe de obra: várias ferramentas iguais. Cobrar antes de entregar.',
      name: 'marcos antonio souza',
      cpf: '41892033108',
      mainPhone: '11982104405',
      email: 'marcos@saojorgeobras.com.br',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 103,
      name: 'ana paula ferreira',
      cpf: '40911276805',
      mainPhone: '11974158821',
      email: 'ana.ferreira@gmail.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 104,
      name: 'roberto almeida santos',
      cpf: '28765432100',
      mainPhone: '11991234567',
      email: null,
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 105,
      notes: 'Só retira à tarde, depois das 15h.',
      name: 'fernanda costa oliveira',
      cpf: '51234567890',
      mainPhone: '11988776655',
      email: 'fernanda.costa@hotmail.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 106,
      name: 'juliano mendes pereira',
      cpf: '62345678901',
      mainPhone: '11977665544',
      email: 'juliano.mendes@oficina.br',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 107,
      name: 'patricia gomes lima',
      cpf: '73456789012',
      mainPhone: '11966554433',
      email: null,
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 108,
      name: 'lucas henrique barbosa',
      cpf: '84567890123',
      mainPhone: '11955443322',
      email: 'lucas.barbosa@outlook.com',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 109,
      name: 'mariana ribeiro martins',
      cpf: '95678901234',
      mainPhone: '11944332211',
      email: 'mariana.martins@empresa.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 110,
      notes: 'Pediu orçamento por escrito antes de qualquer serviço.',
      name: 'tiago nascimento rocha',
      cpf: '16789012345',
      mainPhone: '11933221100',
      email: null,
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 111,
      name: 'camila cardoso teixeira',
      cpf: '27890123456',
      mainPhone: '11922110099',
      email: 'camila.teixeira@gmail.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 112,
      name: 'eduardo vieira campos',
      cpf: '38901234567',
      mainPhone: '11911009988',
      email: 'eduardo.campos@uol.com.br',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 113,
      name: 'beatriz alves nogueira',
      cpf: '49012345678',
      mainPhone: '11998765432',
      email: 'beatriz.nogueira@gmail.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 114,
      name: 'rafael montenegro dias',
      cpf: '50123456789',
      mainPhone: '11987654321',
      email: null,
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 115,
      name: 'larissa moraes carvalho',
      cpf: '61234567890',
      mainPhone: '11976543210',
      email: 'larissa.carvalho@yahoo.com.br',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 116,
      name: 'gustavo henrique farias',
      cpf: '72345678901',
      mainPhone: '11965432109',
      email: 'gustavo.farias@construtora.com',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 117,
      notes: 'Ligar no telefone fixo do trabalho.',
      name: 'vanessa duarte azevedo',
      cpf: '83456789012',
      mainPhone: '11954321098',
      email: null,
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 118,
      name: 'bruno cesar pinheiro',
      cpf: '94567890123',
      mainPhone: '11943210987',
      email: 'bruno.pinheiro@gmail.com',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 119,
      name: 'juliana castro rezende',
      cpf: '15678901234',
      mainPhone: '11932109876',
      email: 'juliana.rezende@outlook.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 120,
      name: 'andre luis cavalcanti',
      cpf: '26789012345',
      mainPhone: '11921098765',
      email: null,
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 121,
      name: 'tatiana barros mendonca',
      cpf: '37890123456',
      mainPhone: '11910987654',
      email: 'tatiana.mendonca@email.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 122,
      name: 'felipe augusto correia',
      cpf: '48901234567',
      mainPhone: '11999887766',
      email: 'felipe.correia@terra.com.br',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 123,
      name: 'simone freitas pacheco',
      cpf: '59012345678',
      mainPhone: '11988775544',
      email: null,
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 124,
      name: 'diego santana borges',
      cpf: '60123456789',
      mainPhone: '11977664433',
      email: 'diego.borges@gmail.com',
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 125,
      name: 'renata silveira peixoto',
      cpf: '71234567890',
      mainPhone: '11966553322',
      email: 'renata.peixoto@empresa.com.br',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 126,
      name: 'henrique tavares guedes',
      cpf: '82345678901',
      mainPhone: '11955442211',
      email: null,
      gender: 'Masculino',
    ),
    MockCustomerListItem(
      customerId: 127,
      name: 'claudia macedo fonseca',
      cpf: '93456789012',
      mainPhone: '11944331100',
      email: 'claudia.fonseca@hotmail.com',
      gender: 'Feminino',
    ),
    MockCustomerListItem(
      customerId: 128,
      name: 'vinicius araujo lemos',
      cpf: '14567890123',
      mainPhone: '11933220099',
      email: 'vinicius.lemos@gmail.com',
      gender: 'Masculino',
    ),
  ];

  static final DateTime _today = DateTime(2026, 11, 29);

  /// Atividade determinística por ID, só para o protótipo.
  static MockCustomerActivity activityFor(int customerId) {
    final devices = (customerId * 7) % 4;
    if (devices == 0) {
      return const MockCustomerActivity(devicesCount: 0, openOrdersCount: 0);
    }
    return MockCustomerActivity(
      devicesCount: devices,
      openOrdersCount: customerId % 3 == 0 ? (customerId % 2) + 1 : 0,
      lastOrderDate: _today.subtract(Duration(days: (customerId * 13) % 200)),
    );
  }
}
