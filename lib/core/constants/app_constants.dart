class AppConstants {
  static const String appName = 'Desbravô';

  // Raio de descoberta em volta do usuário (em metros)
  static const double defaultDiscoveryRadiusMeters = 25.0;

  // Raio para desbloquear ponto turístico ao se aproximar (em metros)
  static const double poiUnlockRadiusMeters = 50.0;

  // Distância mínima percorrida para registrar novo ponto no histórico (em metros)
  static const double minTrackDistanceMeters = 4.0;

  // Tile servers (OpenStreetMap padrão e CartoDB Dark Matter / Positron)
  // CartoDB Dark Matter dá um visual incrível com a névoa!
  static const String tileServerCartoDark =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
  static const String tileServerCartoVoyager =
      'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
  // Servidor de mapa 100% gratuito e sem necessidade de API Key ou marca d'água
  static const String tileServerOsm =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // XP ganho por ações
  static const int xpPerMeterExplored = 1; // 1 XP a cada 5m
  static const int xpPerPoiUnlocked = 150;
  static const int xpPerLevelBase = 300; // Multiplicador de nível
}
