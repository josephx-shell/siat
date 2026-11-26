/// URL del backend del SIAT.
///
/// - Emulador Android: http://10.0.2.2:8000 (es el localhost del computador)
/// - Simulador iOS:    http://localhost:8000
/// - Teléfono físico:  `http://IP-DEL-COMPUTADOR:8000` (misma red wifi)
///
/// Se puede cambiar sin tocar el código:
///   flutter run --dart-define=API_URL=http://192.168.1.20:8000
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// Solo para grabar los videos de los estados: normal, vacio, error o lento.
///   flutter run --dart-define=ESCENARIO=vacio
const String escenarioDemo = String.fromEnvironment('ESCENARIO');
