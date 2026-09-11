import 'dart:ui' as ui;
import 'package:flutter/material.dart';
// ignore: implementation_imports
import 'package:flutter_map/src/map/state.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../core/constants/app_colors.dart';
import '../../models/tracked_point.dart';

class HeatmapLayer extends StatelessWidget {
  final List<HeatmapCell> cells;

  const HeatmapLayer({
    super.key,
    required this.cells,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bc) {
        final size = Size(bc.maxWidth, bc.maxHeight);
        final map = FlutterMapState.of(context);

        return CustomPaint(
          size: size,
          painter: _HeatmapPainter(
            map: map,
            cells: cells,
          ),
        );
      },
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  final FlutterMapState map;
  final List<HeatmapCell> cells;

  _HeatmapPainter({
    required this.map,
    required this.cells,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (cells.isEmpty) return;

    // Fundo escuro semi-transparente para realçar as cores do calor
    final overlayPaint = Paint()..color = Colors.black.withOpacity(0.45);
    canvas.drawRect(Offset.zero & size, overlayPaint);

    final sample = LatLng(cells.first.latitude, cells.first.longitude);
    final centerOffset = map.getOffsetFromOrigin(sample);
    final offsetEdge = map.getOffsetFromOrigin(
      const Distance().offset(sample, 28.0, 180),
    );
    final double baseRadius =
        (centerOffset - offsetEdge).distance.clamp(16.0, 120.0);

    for (final cell in cells) {
      final pos = LatLng(cell.latitude, cell.longitude);
      final offset = map.getOffsetFromOrigin(pos);

      // Frustum culling: só desenha se estiver dentro ou perto do viewport
      if (offset.dx < -baseRadius * 2 ||
          offset.dx > size.width + baseRadius * 2 ||
          offset.dy < -baseRadius * 2 ||
          offset.dy > size.height + baseRadius * 2) {
        continue;
      }

      final colorStop = _getColorForIntensity(cell.intensity);
      final cellRadius =
          baseRadius * (1.0 + (cell.intensity * 0.05).clamp(0.0, 0.6));

      // Gradiente radial para simular calor difuso
      final gradient = ui.Gradient.radial(
        offset,
        cellRadius,
        [
          colorStop.withOpacity(0.75),
          colorStop.withOpacity(0.35),
          Colors.transparent,
        ],
        [0.0, 0.55, 1.0],
      );

      final paint = Paint()
        ..shader = gradient
        ..style = PaintingStyle.fill;

      canvas.drawCircle(offset, cellRadius, paint);
    }
  }

  Color _getColorForIntensity(int intensity) {
    if (intensity <= 2) {
      return AppColors.heatLow; // 1 a 2 passagens: Ciano / Azul inicial
    } else if (intensity <= 4) {
      return AppColors.heatMedium; // 3 a 4 passagens: Verde frequente
    } else if (intensity <= 9) {
      return const Color(0xEEFF7A00); // 5 a 9 passagens: Laranja quente conforme solicitado
    } else {
      return AppColors.heatIntense; // 10 ou mais passagens: Vermelho fogo intenso conforme solicitado
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) => true;
}
