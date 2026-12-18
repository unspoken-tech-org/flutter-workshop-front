/// Ids and codes of the records the tests use, most of them created by the
/// `workshop-e2e-stack` scenarios.
///
/// `scripts/patrol/run.sh` seeds the database for each folder of tests and
/// passes the values those tests use as `--dart-define`; the names are the
/// ones the scenario scripts write. Some keys exist in more than one scenario
/// (`CARLA_ORDER`, `HELENA_ORDER`...): the value is the one of the folder's.
abstract final class Scenario {
  // onda2_lote_a.sh
  static const gabiCustomer = String.fromEnvironment('GABI_CUSTOMER');
  static const carlaCustomer = String.fromEnvironment('CARLA_CUSTOMER');
  static const carlaDevice = String.fromEnvironment('CARLA_DEVICE');
  static const carlaOrder = String.fromEnvironment('CARLA_ORDER');
  static const diegoDevice = String.fromEnvironment('DIEGO_DEVICE');
  static const elisaDevice = String.fromEnvironment('ELISA_DEVICE');
  static const elisaOrder = String.fromEnvironment('ELISA_ORDER');
  static const fabioDevice = String.fromEnvironment('FABIO_DEVICE');
  static const fabioCpf = String.fromEnvironment('FABIO_CPF');
  static const talesCustomer = String.fromEnvironment('TALES_CUSTOMER');
  static const talesDevice = String.fromEnvironment('TALES_DEVICE');
  static const newCustomerCpf = String.fromEnvironment('NEW_CUSTOMER_CPF');
  static const quickCustomerCpf = String.fromEnvironment('QUICK_CUSTOMER_CPF');

  // onda2_lote_b.sh
  static const helenaOrder = String.fromEnvironment('HELENA_ORDER');
  static const igorOrder = String.fromEnvironment('IGOR_ORDER');
  static const juliaOrder = String.fromEnvironment('JULIA_ORDER');
  static const kaioOrder = String.fromEnvironment('KAIO_ORDER');

  // onda2_lote_c.sh
  static const lucasOrder = String.fromEnvironment('LUCAS_ORDER');
  static const mariaOrder = String.fromEnvironment('MARIA_ORDER');
  static const nandoOrder = String.fromEnvironment('NANDO_ORDER');
  static const otavioOrder = String.fromEnvironment('OTAVIO_ORDER');
  static const paulaOrder = String.fromEnvironment('PAULA_ORDER');
  static const paulaOrigin = String.fromEnvironment('PAULA_ORIGIN');
  static const quiteriaOrder = String.fromEnvironment('QUITERIA_ORDER');
  static const rafaelOrder = String.fromEnvironment('RAFAEL_ORDER');

  // onda2_lote_d.sh (and carlaOrder, helenaOrder)
  static const anaOrder = String.fromEnvironment('ANA_ORDER');
  static const anaDevice = String.fromEnvironment('ANA_DEVICE');
  static const brunoOrder = String.fromEnvironment('BRUNO_ORDER');
  static const brunoDevice = String.fromEnvironment('BRUNO_DEVICE');
  static const diegoOrder = String.fromEnvironment('DIEGO_ORDER');
  static const diegoDepartureDate = String.fromEnvironment(
    'DIEGO_DEPARTURE_DATE',
  );
  static const eduOrder = String.fromEnvironment('EDU_ORDER');
  static const flaviaOrder = String.fromEnvironment('FLAVIA_ORDER');
  static const gabrielOrder = String.fromEnvironment('GABRIEL_ORDER');
  static const iaraOrder = String.fromEnvironment('IARA_ORDER');
  static const joanaOrder = String.fromEnvironment('JOANA_ORDER');
  static const pickValidLabel = String.fromEnvironment('PICK_VALID_LABEL');
  static const pickValidDate = String.fromEnvironment('PICK_VALID_DATE');
  static const pickFutureInput = String.fromEnvironment('PICK_FUTURE_INPUT');
  static const pickValidWarrantyUntil = String.fromEnvironment(
    'PICK_VALID_WARRANTY_UNTIL',
  );

  // onda2_lote_e.sh
  static const renataCustomer = String.fromEnvironment('RENATA_CUSTOMER');
  static const renataOpenDevice = String.fromEnvironment('RENATA_OPEN_DEVICE');
  static const renataOpenOrder = String.fromEnvironment('RENATA_OPEN_ORDER');
  static const renataDisposedDevice = String.fromEnvironment(
    'RENATA_DISPOSED_DEVICE',
  );
  static const sofiaCustomer = String.fromEnvironment('SOFIA_CUSTOMER');
  static const sofiaDevice = String.fromEnvironment('SOFIA_DEVICE');
  static const xavierOrder = String.fromEnvironment('XAVIER_CURRENT_ORDER');
  static const tatianeCustomer = String.fromEnvironment('TATIANE_CUSTOMER');
  static const tatianeTargetDevice = String.fromEnvironment(
    'TATIANE_TARGET_DEVICE',
  );
  static const tatianeSourceDevice = String.fromEnvironment(
    'TATIANE_SOURCE_DEVICE',
  );
  static const tatianeTargetOrder = String.fromEnvironment(
    'TATIANE_TARGET_ORDER',
  );
  static const tatianeSourceOrder = String.fromEnvironment(
    'TATIANE_SOURCE_ORDER',
  );
  static const ursulaECustomer = String.fromEnvironment('URSULA_CUSTOMER');
  static const ursulaDeviceA = String.fromEnvironment('URSULA_DEVICE_A');
  static const ursulaDeviceB = String.fromEnvironment('URSULA_DEVICE_B');
  static const ursulaOrderA = String.fromEnvironment('URSULA_ORDER_A');
  static const ursulaOrderB = String.fromEnvironment('URSULA_ORDER_B');
  static const veraCustomer = String.fromEnvironment('VERA_CUSTOMER');
  static const williamCustomer = String.fromEnvironment('WILLIAM_CUSTOMER');
  static const williamGroup = String.fromEnvironment('WILLIAM_GROUP');

  // onda2_lote_f.sh
  static const ritaCustomer = String.fromEnvironment('RITA_CUSTOMER');
  static const ritaDeviceA = String.fromEnvironment('RITA_DEVICE_A');
  static const ritaDeviceB = String.fromEnvironment('RITA_DEVICE_B');
  static const ritaClosedDevice = String.fromEnvironment('RITA_CLOSED_DEVICE');
  static const ritaOrderA = String.fromEnvironment('RITA_ORDER_A');
  static const ritaOrderB = String.fromEnvironment('RITA_ORDER_B');
  static const ritaClosedOrder = String.fromEnvironment('RITA_CLOSED_ORDER');
  static const ritaLastVisit = String.fromEnvironment('RITA_LAST_VISIT');
  static const ursulaCustomer = String.fromEnvironment('URSULA_CUSTOMER');
  static const openRevisions = String.fromEnvironment('R49_OPEN_REVISIONS');
  static const filterType = String.fromEnvironment('R50_TYPE');
  static const filterBrand = String.fromEnvironment('R50_BRAND');
  static const filterStatusNew = String.fromEnvironment('R50_STATUS_NOVO');
  static const filterStatusMulti = String.fromEnvironment('R50_STATUS_MULTI');
  static const filterBrandTotal = String.fromEnvironment('R50_BRAND_TOTAL');
  static const filterUrgencyTotal = String.fromEnvironment('R50_URGENCY_TOTAL');
  static const filterRevisionTotal = String.fromEnvironment(
    'R50_REVISION_TOTAL',
  );
  static const filterRangeStart = String.fromEnvironment(
    'R50_RANGE_START_LABEL',
  );
  static const filterRangeEnd = String.fromEnvironment('R50_RANGE_END_LABEL');
  static const filterRangeCount = String.fromEnvironment('R50_RANGE_COUNT');
  static const vanessaQuery = String.fromEnvironment('VANESSA_QUERY');
  static const vanessaOrder25 = String.fromEnvironment('VANESSA_ORDER_25');
  static const vanessaOrder30 = String.fromEnvironment('VANESSA_ORDER_30');
  static const vanessaDelivered = String.fromEnvironment(
    'VANESSA_DELIVERED_ORDER',
  );
  static const pagedTotal = String.fromEnvironment('R52_TOTAL');
  static const tiagoName = String.fromEnvironment('TIAGO_CUSTOMER_NAME');
  static const tiagoCpf = String.fromEnvironment('TIAGO_CPF');
  static const tiagoPhone = String.fromEnvironment('TIAGO_PHONE');
  static const tiagoLabel = String.fromEnvironment('TIAGO_LABEL');
  static const tiagoSerial = String.fromEnvironment('TIAGO_SERIAL');
  static const tiagoDeviceA = String.fromEnvironment('TIAGO_DEVICE_A');
  static const tiagoOrderA = String.fromEnvironment('TIAGO_ORDER_A');
  static const tiagoOrderACode = String.fromEnvironment('TIAGO_ORDER_A_CODE');
  static const tiagoOrderB = String.fromEnvironment('TIAGO_ORDER_B');

  // w2f2_cnpj.sh
  static const numericCnpj = String.fromEnvironment('CNPJ_NUM_RAW');
  static const numericCnpjFormatted = String.fromEnvironment('CNPJ_NUM_FMT');
  static const numericCnpjCustomer = String.fromEnvironment(
    'CNPJ_NUM_CUSTOMER',
  );
  static const alphaCnpj = String.fromEnvironment('CNPJ_ALPHA_RAW');
  static const alphaCnpjFormatted = String.fromEnvironment('CNPJ_ALPHA_FMT');
  static const alphaCnpjCustomer = String.fromEnvironment(
    'CNPJ_ALPHA_CUSTOMER',
  );
  static const alphaCnpjOrder = String.fromEnvironment('CNPJ_ALPHA_ORDER');
  static const genderCpfCustomer = String.fromEnvironment(
    'GENDER_CPF_CUSTOMER',
  );
  static const newCnpj = String.fromEnvironment('NEW_CNPJ_ALPHA_RAW');
  static const newCnpjFormatted = String.fromEnvironment('NEW_CNPJ_ALPHA_FMT');

  // f28_catalogo_duplicatas.sh
  static const catElectroluxType = String.fromEnvironment(
    'CAT_ELECTROLUX_TYPE',
  );
  static const catElectroluxBrand = String.fromEnvironment(
    'CAT_ELECTROLUX_BRAND',
  );
  static const catElectroluxModel = String.fromEnvironment(
    'CAT_ELECTROLUX_MODEL',
  );
  static const catBrastempType = String.fromEnvironment('CAT_BRASTEMP_TYPE');
  static const catBrastempBrand = String.fromEnvironment('CAT_BRASTEMP_BRAND');
  static const catPanasonicBrand = String.fromEnvironment(
    'CAT_PANASONIC_BRAND',
  );
  static const catPanasonicModel = String.fromEnvironment(
    'CAT_PANASONIC_MODEL',
  );
  static const catOvenType = String.fromEnvironment('CAT_OVEN_TYPE');
  static const catUseCustomer = String.fromEnvironment('CAT_USE_CUSTOMER');
  static const catCreateCustomer = String.fromEnvironment(
    'CAT_CREATE_CUSTOMER',
  );
  static const catOtherCustomer = String.fromEnvironment('CAT_OTHER_CUSTOMER');
  static const catNoneCustomer = String.fromEnvironment('CAT_NONE_CUSTOMER');
  // A key of its own: signing in with the app's key would end its session.
  static const catApiUrl = String.fromEnvironment('CAT_API_URL');
  static const catApiKey = String.fromEnvironment('CAT_API_KEY');

  // f2_fotos_os.sh
  static const fotosCustomer = String.fromEnvironment('FOTOS_CUSTOMER');
  static const fotosOrder = String.fromEnvironment('FOTOS_ORDER');
  static const fotosOrderCode = String.fromEnvironment('FOTOS_ORDER_CODE');
  static const fotosTech = String.fromEnvironment('FOTOS_TECH');
  static const fotosEntradaPhoto = String.fromEnvironment(
    'FOTOS_ENTRADA_PHOTO',
  );
  static const fotosDefeitoPhoto = String.fromEnvironment(
    'FOTOS_DEFEITO_PHOTO',
  );
  static const fotosProntoPhoto = String.fromEnvironment('FOTOS_PRONTO_PHOTO');
  // A key of its own: signing in with the app's key would end its session.
  static const photosApiUrl = String.fromEnvironment('PHOTOS_API_URL');
  static const photosApiKey = String.fromEnvironment('PHOTOS_API_KEY');

  // works17_operacao_comercial.sh
  static const liaCustomer = String.fromEnvironment('LIA_CUSTOMER');
  static const liaReadyOrder1 = String.fromEnvironment('LIA_READY_ORDER_1');
  static const liaReadyOrder2 = String.fromEnvironment('LIA_READY_ORDER_2');
  static const liaReadyOrder3 = String.fromEnvironment('LIA_READY_ORDER_3');
  static const liaWaitingOrder = String.fromEnvironment('LIA_WAITING_ORDER');
  static const liaAutoOrder = String.fromEnvironment('LIA_AUTO_ORDER');
  static const liaAutoContact = String.fromEnvironment('LIA_AUTO_CONTACT');
  static const liaDevice = String.fromEnvironment('LIA_DEVICE');
  static const milaCustomer = String.fromEnvironment('MILA_CUSTOMER');
  static const milaDevice = String.fromEnvironment('MILA_DEVICE');

  // a1_leitura_etiqueta.sh (label_scan*; without the catalog part in
  // a1_leitura_etiqueta_sem_catalogo.sh)
  static const lsSerialCustomer = String.fromEnvironment('LS_SERIAL_CUSTOMER');
  static const lsSerialDevice = String.fromEnvironment('LS_SERIAL_DEVICE');
  static const lsMwsCustomer = String.fromEnvironment('LS_MWS_CUSTOMER');
  static const lsMwsFreeDevice = String.fromEnvironment('LS_MWS_FREE_DEVICE');
  static const lsMwsBusyDevice = String.fromEnvironment('LS_MWS_BUSY_DEVICE');
  static const lsNoneCustomer = String.fromEnvironment('LS_NONE_CUSTOMER');
  static const lsCameraCustomer = String.fromEnvironment('LS_CAMERA_CUSTOMER');
  static const lsVoltageCustomer = String.fromEnvironment(
    'LS_VOLTAGE_CUSTOMER',
  );
  static const lsVoltageOtherDevice = String.fromEnvironment(
    'LS_VOLTAGE_OTHER_DEVICE',
  );
  static const lsReadCustomer = String.fromEnvironment('LS_READ_CUSTOMER');
  // A key of its own: signing in with the app's key would end its session.
  static const lsApiUrl = String.fromEnvironment('LS_API_URL');
  static const lsApiKey = String.fromEnvironment('LS_API_KEY');
}
