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
  final bool isDarkMode;

  const FogOfWarLayer({
    super.key,
    required this.points,
    required this.currentPosition,
    required this.currentHeading,
    required this.discoveryRadiusMeters,
    this.isDarkMode = true,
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
            isDarkMode: isDarkMode,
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
  final bool isDarkMode;

  _FogOfWarPainter({
    required this.map,
    required this.points,
    required this.currentPosition,
    required this.currentHeading,
    required this.discoveryRadiusMeters,
    this.isDarkMode = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;

    // 1. Salva camada isolada para permitir operação BlendMode.clear
    canvas.saveLayer(bounds, Paint());

    // 2. Preenche a tela inteira com a Névoa de Guerra (Noite escura ou Névoa diurna clara)
    final fogPaint = Paint()
      ..color = isDarkMode ? AppColors.fogColor : const Color(0xEEF1F5F9)
      ..style = PaintingStyle.fill;
    canvas.drawRect(bounds, fogPaint);

    // 3. Pincel de corte em formato quadrado (sem blur, conforme solicitado)
    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.fill;

    // Calcula o raio e tamanho do quadrado em pixels na posição atual do avatar (raio de 50m)
    final currentOffset = map.getOffsetFromOrigin(currentPosition);
    final offsetEdge = map.getOffsetFromOrigin(
      const Distance().offset(currentPosition, discoveryRadiusMeters, 180),
    );
    final double pixelRadius =
        (currentOffset - offsetEdge).distance.clamp(25.0, 160.0);
    final double boxSize = pixelRadius * 2.0;

    final strokeClearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter
      ..strokeWidth = boxSize;

    const distanceCalc = Distance();
    Offset? prevOffset;
    LatLng? prevPt;

    // Desenha as células quadradas dos pontos visitados
    for (int i = 0; i < points.length; i++) {
      final pt = LatLng(points[i].latitude, points[i].longitude);
      final offset = map.getOffsetFromOrigin(pt);

      // Conecta pontos consecutivos APENAS se estiverem próximos (caminhada contínua <= 60m)
      // para nunca esticar linhas pelo mapa em saltos ou mudanças de posição
      if (prevPt != null && prevOffset != null) {
        final dist = distanceCalc.as(LengthUnit.Meter, prevPt, pt);
        if (dist <= 60.0) {
          final isCurrInView = offset.dx >= -boxSize &&
              offset.dx <= size.width + boxSize &&
              offset.dy >= -boxSize &&
              offset.dy <= size.height + boxSize;
          final isPrevInView = prevOffset.dx >= -boxSize &&
              prevOffset.dx <= size.width + boxSize &&
              prevOffset.dy >= -boxSize &&
              prevOffset.dy <= size.height + boxSize;

          if (isCurrInView || isPrevInView) {
            canvas.drawLine(prevOffset, offset, strokeClearPaint);
          }
        }
      }

      prevPt = pt;
      prevOffset = offset;

      // Desenha o quadrado da área revelada neste ponto
      if (offset.dx >= -boxSize &&
          offset.dx <= size.width + boxSize &&
          offset.dy >= -boxSize &&
          offset.dy <= size.height + boxSize) {
        final rect = Rect.fromCenter(
          center: offset,
          width: boxSize,
          height: boxSize,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          clearPaint,
        );
      }
    }

    // Garante que a posição atual do usuário SEMPRE tenha seu campo de visão de 50m aberto
    final currentRect = Rect.fromCenter(
      center: currentOffset,
      width: boxSize,
      height: boxSize,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(currentRect, const Radius.circular(3)),
      clearPaint,
    );

    // 4. Restaura a camada
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FogOfWarPainter oldDelegate) => true;
}
