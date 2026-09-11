import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../core/constants/app_constants.dart';
import '../core/database/db_helper.dart';
import '../core/utils/geo_utils.dart';
import '../models/tourist_spot.dart';
import '../models/achievement.dart';
import '../models/user_stats.dart';
import 'real_poi_service.dart';

class GamificationService extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper.instance;

  List<TouristSpot> _touristSpots = [];
  List<Achievement> _achievements = [];
  UserStats _stats = UserStats();

  // Notificação de evento para a UI abrir o modal quando um local for desbloqueado
  TouristSpot? _recentlyUnlockedPoi;
  Achievement? _recentlyUnlockedAchievement;

  List<TouristSpot> get touristSpots => _touristSpots;
  List<Achievement> get achievements => _achievements;
  UserStats get stats => _stats;
  TouristSpot? get recentlyUnlockedPoi => _recentlyUnlockedPoi;
  Achievement? get recentlyUnlockedAchievement => _recentlyUnlockedAchievement;

  void clearRecentPoiNotification() {
    _recentlyUnlockedPoi = null;
    notifyListeners();
  }

  void clearRecentAchievementNotification() {
    _recentlyUnlockedAchievement = null;
    notifyListeners();
  }

  Future<void> init(LatLng userStartLocation) async {
    _stats = await _dbHelper.getUserStats();
    _achievements = await _dbHelper.getAllAchievements();
    _touristSpots = await _dbHelper.getAllTouristSpots();

    // Se a base estiver vazia ou contiver dados simulados antigos, carrega os pontos reais
    final hasFake = _touristSpots.any((s) => s.id.startsWith('spot_'));
    if (_touristSpots.isEmpty || hasFake) {
      await _seedRealTouristSpots(userStartLocation);
      _touristSpots = await _dbHelper.getAllTouristSpots();
    }

    notifyListeners();
  }

  /// Popula com pontos turísticos reais com história autêntica
  Future<void> _seedRealTouristSpots(LatLng center) async {
    final realSpots = RealPoiService.curatedRealSpots;
    await _dbHelper.replaceFakeTouristSpots(realSpots);

    // Em segundo plano (não trava o app), busca artigos adicionais da Wikipedia próximos
    RealPoiService.fetchFromWikipedia(center).then((wikiSpots) async {
      if (wikiSpots.isNotEmpty) {
        await _dbHelper.insertOrUpdateTouristSpots(wikiSpots);
        _touristSpots = await _dbHelper.getAllTouristSpots();
        notifyListeners();
      }
    }).catchError((e) {
      debugPrint('Busca Wikipedia em segundo plano concluída: $e');
    });
  }

  /// Verifica proximidade do usuário aos pontos turísticos e atualiza progresso
  Future<void> checkProximityAndProgress(
    LatLng userPos,
    double totalDistanceMeters,
    double totalAreaM2,
    int totalPoints,
  ) async {
    // 1. Checa pontos turísticos
    for (int i = 0; i < _touristSpots.length; i++) {
      final spot = _touristSpots[i];
      if (!spot.isUnlocked) {
        final dist = GeoUtils.distanceBetweenMeters(
          userPos.latitude,
          userPos.longitude,
          spot.latitude,
          spot.longitude,
        );

        if (dist <= AppConstants.poiUnlockRadiusMeters) {
          // Desbloqueia ponto turístico!
          final unlockedSpot = spot.copyWith(
            isUnlocked: true,
            unlockedAt: DateTime.now(),
          );
          _touristSpots[i] = unlockedSpot;
          await _dbHelper.markTouristSpotUnlocked(
            spot.id,
            unlockedSpot.unlockedAt!,
          );

          _stats = _stats.copyWith(
            totalPoisUnlocked: _stats.totalPoisUnlocked + 1,
            totalXp: _stats.totalXp + spot.xpReward,
          );

          _recentlyUnlockedPoi = unlockedSpot;
        }
      }
    }

    // 2. Calcula XP ganho por distância
    final calculatedXp =
        (_stats.totalPoisUnlocked * AppConstants.xpPerPoiUnlocked) +
            (totalDistanceMeters ~/ 10);

    _stats = _stats.copyWith(
      totalDistanceMeters: totalDistanceMeters,
      totalAreaM2: totalAreaM2,
      totalPointsTracked: totalPoints,
      totalXp: calculatedXp,
    );
    await _dbHelper.updateUserStats(_stats);

    // 3. Atualiza conquistas
    await _updateAchievements(totalDistanceMeters, _stats.totalPoisUnlocked);

    notifyListeners();
  }

  /// Adiciona XP manual ganho por atividades (como registrar foto de descoberta)
  Future<void> addManualXp(int xp, {String? reason}) async {
    _stats = _stats.copyWith(totalXp: _stats.totalXp + xp);
    await _dbHelper.updateUserStats(_stats);
    notifyListeners();
  }

  Future<void> _updateAchievements(double distance, int poisUnlocked) async {
    for (int i = 0; i < _achievements.length; i++) {
      final ach = _achievements[i];
      if (!ach.isUnlocked) {
        double current = ach.currentValue;

        if (ach.id.startsWith('ach_kilometer_') ||
            ach.id == 'ach_first_steps') {
          current = distance;
        } else if (ach.id.endsWith('_poi') || ach.id.endsWith('_pois')) {
          current = poisUnlocked.toDouble();
        }

        bool nowUnlocked = current >= ach.targetValue;
        if (nowUnlocked || current != ach.currentValue) {
          final updated = ach.copyWith(
            currentValue: current,
            isUnlocked: nowUnlocked,
            unlockedAt: nowUnlocked ? DateTime.now() : null,
          );
          _achievements[i] = updated;
          await _dbHelper.updateAchievementProgress(
            ach.id,
            current,
            isUnlocked: nowUnlocked,
            unlockedAt: updated.unlockedAt,
          );

          if (nowUnlocked) {
            _stats = _stats.copyWith(totalXp: _stats.totalXp + ach.xpReward);
            await _dbHelper.updateUserStats(_stats);
            _recentlyUnlockedAchievement = updated;
          }
        }
      }
    }
  }

  Future<void> resetAll() async {
    await _dbHelper.clearAllData();
    _stats = UserStats();
    _achievements = await _dbHelper.getAllAchievements();
    _touristSpots = await _dbHelper.getAllTouristSpots();
    notifyListeners();
  }
}
