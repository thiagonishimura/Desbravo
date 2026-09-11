import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../core/constants/app_constants.dart';
import '../core/database/db_helper.dart';
import '../core/utils/geo_utils.dart';
import '../models/tracked_point.dart';
import 'gamification_service.dart';

enum MapRenderMode {
  fogOfWar, // Modo Névoa de Guerra (revela onde passou)
  heatmap, // Modo Mapa de Calor (intensidade de visitas)
  clean, // Modo Mapa Limpo (ruas claras e focadas, apenas avatar e amigos)
}

class ExplorationService extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper.instance;
  final GamificationService _gamificationService;

  String? _currentUserId;
  MapRenderMode _renderMode = MapRenderMode.fogOfWar;
  double _discoveryRadiusMeters = AppConstants.defaultDiscoveryRadiusMeters;

  List<TrackedPoint> _trackedPoints = [];
  List<HeatmapCell> _heatmapCells = [];
  double _totalDistanceMeters = 0.0;
  double _totalAreaM2 = 0.0;

  MapRenderMode get renderMode => _renderMode;
  double get discoveryRadiusMeters => _discoveryRadiusMeters;
  List<TrackedPoint> get trackedPoints => _trackedPoints;
  List<HeatmapCell> get heatmapCells => _heatmapCells;
  double get totalDistanceMeters => _totalDistanceMeters;
  double get totalAreaM2 => _totalAreaM2;

  ExplorationService(this._gamificationService);

  Future<void> init(LatLng initialPos, {String? userId}) async {
    _currentUserId = userId;
    _trackedPoints = await _dbHelper.getAllTrackedPoints(userId: _currentUserId);

    // Se já existem pontos salvos no banco local para este usuário
    if (_trackedPoints.isNotEmpty) {
      _recomputeTotals();
    } else {
      // Registra o primeiro ponto onde o usuário abriu o app
      await addLocationPoint(initialPos,
          accuracy: 3.0, speed: 0.0, altitude: 0.0);
    }

    await _gamificationService.init(initialPos);
    notifyListeners();
  }

  void setRenderMode(MapRenderMode mode) {
    if (_renderMode != mode) {
      _renderMode = mode;
      notifyListeners();
    }
  }

  void setDiscoveryRadius(double radius) {
    _discoveryRadiusMeters = radius;
    _totalAreaM2 = GeoUtils.estimateExploredAreaM2(
      _trackedPoints,
      bufferRadiusMeters: _discoveryRadiusMeters,
    );
    notifyListeners();
  }

  /// Adiciona uma nova coordenada capturada pelo GPS ou simulação
  Future<void> addLocationPoint(
    LatLng pos, {
    double accuracy = 0.0,
    double speed = 0.0,
    double altitude = 0.0,
  }) async {
    if (_trackedPoints.isNotEmpty) {
      final last = _trackedPoints.last;
      final dist = GeoUtils.distanceBetweenMeters(
        last.latitude,
        last.longitude,
        pos.latitude,
        pos.longitude,
      );

      // Se moveu menos que a distância mínima, ignora para não poluir o banco e a tela
      if (dist < AppConstants.minTrackDistanceMeters) {
        return;
      }

      _totalDistanceMeters += dist;
    }

    final newPoint = TrackedPoint(
      userId: _currentUserId,
      latitude: pos.latitude,
      longitude: pos.longitude,
      timestamp: DateTime.now(),
      accuracy: accuracy,
      speed: speed,
      altitude: altitude,
    );

    _trackedPoints.add(newPoint);
    await _dbHelper.insertTrackedPoint(newPoint);

    // Atualiza estimativa de área e células de calor
    _totalAreaM2 = GeoUtils.estimateExploredAreaM2(
      _trackedPoints,
      bufferRadiusMeters: _discoveryRadiusMeters,
    );
    _heatmapCells = GeoUtils.computeHeatmapCells(_trackedPoints);

    // Notifica o serviço de gamificação para verificar proximidade de marcos e conquistas
    await _gamificationService.checkProximityAndProgress(
      pos,
      _totalDistanceMeters,
      _totalAreaM2,
      _trackedPoints.length,
    );

    notifyListeners();
  }

  void _recomputeTotals() {
    double dist = 0.0;
    for (int i = 1; i < _trackedPoints.length; i++) {
      dist += GeoUtils.distanceBetweenMeters(
        _trackedPoints[i - 1].latitude,
        _trackedPoints[i - 1].longitude,
        _trackedPoints[i].latitude,
        _trackedPoints[i].longitude,
      );
    }
    _totalDistanceMeters = dist;
    _totalAreaM2 = GeoUtils.estimateExploredAreaM2(
      _trackedPoints,
      bufferRadiusMeters: _discoveryRadiusMeters,
    );
    _heatmapCells = GeoUtils.computeHeatmapCells(_trackedPoints);
  }

  /// Limpa estado da memória no logout sem deletar dados do SQLite
  void clearInMemory() {
    _currentUserId = null;
    _trackedPoints.clear();
    _heatmapCells.clear();
    _totalDistanceMeters = 0.0;
    _totalAreaM2 = 0.0;
    notifyListeners();
  }

  /// Limpa os dados persistidos do usuário atual
  Future<void> clearHistory() async {
    await _dbHelper.clearAllData(userId: _currentUserId);
    _trackedPoints.clear();
    _heatmapCells.clear();
    _totalDistanceMeters = 0.0;
    _totalAreaM2 = 0.0;
    await _gamificationService.resetAll();
    notifyListeners();
  }
}
