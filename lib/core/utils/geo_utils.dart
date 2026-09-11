import 'dart:math' as math;
import '../../models/tracked_point.dart';

class GeoUtils {
  static const double earthRadiusMeters = 6371000.0;

  /// Distância Haversine em metros entre duas coordenadas
  static double distanceBetweenMeters(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    final dLat = _toRadians(endLat - startLat);
    final dLng = _toRadians(endLng - startLng);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(startLat)) *
            math.cos(_toRadians(endLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  /// Calcula o azimute/direção em graus (0 a 360) entre dois pontos
  static double bearingBetween(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    final dLng = _toRadians(endLng - startLng);
    final lat1 = _toRadians(startLat);
    final lat2 = _toRadians(endLat);

    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);

    final brng = math.atan2(y, x);
    return (_toDegrees(brng) + 360) % 360;
  }

  /// Converte um raio em metros para pixels na tela baseado no zoom e latitude do flutter_map
  static double metersToPixels(double meters, double latitude, double zoom) {
    // Escala de metros por pixel na projeção Web Mercator:
    // S = 156543.03392 * cos(lat) / (2^zoom)
    final metersPerPixel =
        156543.03392 * math.cos(_toRadians(latitude)) / math.pow(2, zoom);
    if (metersPerPixel <= 0.0001) return 20.0;
    return meters / metersPerPixel;
  }

  /// Agrupa pontos para o mapa de calor em células de grade discretizadas (~20m)
  /// e calcula passagens distintas (evitando inflar com pontos contínuos na mesma caminhada).
  static List<HeatmapCell> computeHeatmapCells(
    List<TrackedPoint> points, {
    double cellSizeDegrees = 0.00018,
  }) {
    if (points.isEmpty) return [];

    final Map<String, HeatmapCell> grid = {};
    final Map<String, DateTime> lastSeenInCell = {};

    for (final pt in points) {
      // Arredonda latitude e longitude para o centro da célula mais próxima
      final latKey = (pt.latitude / cellSizeDegrees).round();
      final lngKey = (pt.longitude / cellSizeDegrees).round();
      final key = '$latKey:$lngKey';

      if (grid.containsKey(key)) {
        final lastTime = lastSeenInCell[key];
        // Nova passagem só contabiliza se decorridos mais de 3 minutos da última passagem nesta célula
        if (lastTime == null ||
            pt.timestamp.difference(lastTime).abs().inMinutes >= 3) {
          grid[key]!.intensity += 1;
          lastSeenInCell[key] = pt.timestamp;
        }
      } else {
        grid[key] = HeatmapCell(
          latitude: latKey * cellSizeDegrees,
          longitude: lngKey * cellSizeDegrees,
          intensity: 1,
        );
        lastSeenInCell[key] = pt.timestamp;
      }
    }

    return grid.values.toList();
  }

  /// Estima a área total explorada em metros quadrados com base nas células descobertas
  static double estimateExploredAreaM2(
    List<TrackedPoint> points, {
    double bufferRadiusMeters = 25.0,
  }) {
    if (points.isEmpty) return 0.0;
    // Discretiza em células de 15x15m para estimativa sem sobreposição redundante
    const cellSizeM = 15.0;
    const degPerMeter = 1.0 / 111320.0;
    const cellDeg = cellSizeM * degPerMeter;

    final Set<String> visitedCells = {};

    for (final pt in points) {
      final baseLat = (pt.latitude / cellDeg).round();
      final baseLng = (pt.longitude / cellDeg).round();

      // Expande 1 célula em volta para simular o raio de 25m
      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          visitedCells.add('${baseLat + dx}:${baseLng + dy}');
        }
      }
    }

    return visitedCells.length * (cellSizeM * cellSizeM);
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
  static double _toDegrees(double radians) => radians * (180.0 / math.pi);
}
