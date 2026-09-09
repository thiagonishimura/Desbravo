import 'package:flutter/material.dart';
// ignore: implementation_imports
import 'package:flutter_map/src/map/state.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../core/constants/app_colors.dart';
import '../../models/tracked_point.dart';

class FogOfWarLayer extends StatelessWidget {
  final List<TrackedPoint> points;
  final LatLng currentPosition;
  final double currentHeading;
  final double discoveryRadiusMeters;

  const FogOfWarLayer({
    super.key,
    required this.points,
    required this.currentPosition,
    required this.currentHeading,
    required this.discoveryRadiusMeters,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bc) {
        final size = Size(bc.maxWidth, bc.maxHeight);
        final map = FlutterMapState.of(context);

        return CustomPaint(
          size: size,
          painter: _FogOfWarPainter(
            map: map,
            points: points,
            currentPosition: currentPosition,
            currentHeading: currentHeading,
            discoveryRadiusMeters: discoveryRadiusMeters,
          ),
        );
      },
    );
  }
}

class _FogOfWarPainter extends CustomPainter {
  final FlutterMapState map;
  final List<TrackedPoint> points;
  final LatLng currentPosition;
  final double currentHeading;
  final double discoveryRadiusMeters;

  _FogOfWarPainter({
    required this.map,
    required this.points,
    required this.currentPosition,
    required this.currentHeading,
    required this.discoveryRadiusMeters,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;

    // 1. Salva camada isolada para permitir operação BlendMode.clear
    canvas.saveLayer(bounds, Paint());

    // 2. Preenche a tela inteira com a Névoa de Guerra
    final fogPaint = Paint()
      ..color = AppColors.fogColor
      ..style = PaintingStyle.fill;
    canvas.drawRect(bounds, fogPaint);

    // 3. Pincel de corte com desfoque gaussiano suave nas bordas
    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);

    // Pincel de linha contínua para conectar os pontos do trajeto
    final strokeClearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);

    // Calcula o raio em pixels na latitude atual
    final samplePoint = points.isNotEmpty
        ? LatLng(points.first.latitude, points.first.longitude)
        : currentPosition;
    final centerOffset = map.getOffsetFromOrigin(samplePoint);
    final offsetEdge = map.getOffsetFromOrigin(
      const Distance().offset(samplePoint, discoveryRadiusMeters, 180),
    );
    final double pixelRadius =
        (centerOffset - offsetEdge).distance.clamp(14.0, 300.0);
    strokeClearPaint.strokeWidth = pixelRadius * 1.85;

    // Desenha trajeto contínuo em linhas para conectar os pontos sem "buracos"
    if (points.length > 1) {
      final path = Path();
      bool isFirst = true;

      for (int i = 0; i < points.length; i++) {
        final pt = LatLng(points[i].latitude, points[i].longitude);
        final offset = map.getOffsetFromOrigin(pt);

        // Otimização: só adiciona se estiver próximo à tela (margem de segurança)
        if (offset.dx >= -pixelRadius * 2 &&
            offset.dx <= size.width + pixelRadius * 2 &&
            offset.dy >= -pixelRadius * 2 &&
            offset.dy <= size.height + pixelRadius * 2) {
          if (isFirst) {
            path.moveTo(offset.dx, offset.dy);
            isFirst = false;
          } else {
            path.lineTo(offset.dx, offset.dy);
          }
        } else {
          isFirst = true; // Reinicia segmento se saiu do viewport
        }
      }
      canvas.drawPath(path, strokeClearPaint);
    }

    // Desenha círculos individuais em cada ponto visitado
    for (final pt in points) {
      final offset = map.getOffsetFromOrigin(LatLng(pt.latitude, pt.longitude));
      if (offset.dx >= -pixelRadius &&
          offset.dx <= size.width + pixelRadius &&
          offset.dy >= -pixelRadius &&
          offset.dy <= size.height + pixelRadius) {
        canvas.drawCircle(offset, pixelRadius, clearPaint);
      }
    }

    // Garante que a posição atual do usuário SEMPRE tenha visão aberta
    final currentOffset = map.getOffsetFromOrigin(currentPosition);
    canvas.drawCircle(currentOffset, pixelRadius * 1.15, clearPaint);

    // 4. Restaura a camada
    canvas.restore();

    // 5. Adiciona um radar visual futurista / anel de exploração na posição do usuário
    _drawExplorerVisionCone(canvas, currentOffset, pixelRadius);
  }

  void _drawExplorerVisionCone(Canvas canvas, Offset userPos, double radius) {
    // Anel de pulso do radar
    final radarPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(userPos, radius, radarPaint);

    // Círculo interno tracejado
    final innerPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(userPos, radius * 0.5, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _FogOfWarPainter oldDelegate) {
    return oldDelegate.points.length != points.length ||
        oldDelegate.currentPosition != currentPosition ||
        oldDelegate.discoveryRadiusMeters != discoveryRadiusMeters;
  }
}
