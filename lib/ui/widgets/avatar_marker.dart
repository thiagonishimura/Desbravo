import 'dart:math' as math;
import 'package:flutter/material.dart';

class AvatarMarker extends StatefulWidget {
  final double heading;
  final double speed;
  final bool isMoving;
  final int colorIndex;
  final String emoji;

  const AvatarMarker({
    super.key,
    required this.heading,
    this.speed = 0.0,
    this.isMoving = false,
    this.colorIndex = 0,
    this.emoji = '🤠',
  });

  static Color getPrimaryColor(int index) {
    switch (index % 6) {
      case 0:
        return const Color(0xFF0284C7); // Ciano Elétrico
      case 1:
        return const Color(0xFF10B981); // Esmeralda Floresta
      case 2:
        return const Color(0xFFF59E0B); // Âmbar Dourado
      case 3:
        return const Color(0xFF8B5CF6); // Violeta Real
      case 4:
        return const Color(0xFFEF4444); // Vermelho Rubi
      case 5:
      default:
        return const Color(0xFF475569); // Grafite Tático
    }
  }

  static Color getAccentColor(int index) {
    switch (index % 6) {
      case 0:
        return const Color(0xFF38BDF8);
      case 1:
        return const Color(0xFF34D399);
      case 2:
        return const Color(0xFFFBBF24);
      case 3:
        return const Color(0xFFA78BFA);
      case 4:
        return const Color(0xFFF87171);
      case 5:
      default:
        return const Color(0xFF94A3B8);
    }
  }

  @override
  State<AvatarMarker> createState() => _AvatarMarkerState();
}

class _AvatarMarkerState extends State<AvatarMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = AvatarMarker.getPrimaryColor(widget.colorIndex);
    final accentColor = AvatarMarker.getAccentColor(widget.colorIndex);

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return SizedBox(
          width: 130,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // 1. Radar de sonar no chão (pulso circular adaptado à cor do avatar)
              Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withOpacity(0.16),
                    border: Border.all(
                      color: accentColor.withOpacity(0.45),
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              // 2. Boneco Explorador com Lanterna, Feixe de Luz e Bússola
              Transform.rotate(
                // Rotaciona todo o personagem e o feixe de luz na direção do heading
                angle: (widget.heading) * (math.pi / 180.0),
                child: CustomPaint(
                  size: const Size(130, 130),
                  painter: _ExplorerCharacterPainter(
                    primaryColor: primaryColor,
                    accentColor: accentColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ExplorerCharacterPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;

  _ExplorerCharacterPainter({
    required this.primaryColor,
    required this.accentColor,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // ==========================================
    // 1. FEIXE DE LUZ DA LANTERNA (Cone Luminoso)
    // O feixe sai da mão direita (lanterna) e se espalha para frente (topo = 0°)
    // ==========================================
    final beamStart = Offset(center.dx + 11, center.dy - 16);
    const beamLength = 68.0;
    const beamSpread = 36.0;

    final beamPath = Path()
      ..moveTo(beamStart.dx, beamStart.dy)
      ..lineTo(beamStart.dx - beamSpread, beamStart.dy - beamLength)
      ..arcToPoint(
        Offset(beamStart.dx + beamSpread, beamStart.dy - beamLength),
        radius: const Radius.circular(beamSpread * 1.5),
        clockwise: true,
      )
      ..close();

    final beamPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (beamStart.dx - center.dx) / (size.width / 2),
          (beamStart.dy - center.dy) / (size.height / 2),
        ),
        radius: 0.65,
        colors: const [
          Color(0xD9FFF9C4), // Branco-dourado intenso no foco da lâmpada
          Color(0x88FFE082), // Âmbar translúcido no meio
          Color(0x25FFD54F), // Suave
          Color(0x00FFD54F), // Invisível nas bordas
        ],
        stops: const [0.0, 0.25, 0.70, 1.0],
      ).createShader(Rect.fromCircle(center: beamStart, radius: beamLength + 10))
      ..style = PaintingStyle.fill;

    canvas.drawPath(beamPath, beamPaint);

    // ==========================================
    // 2. MOCHILA DE EXPEDIÇÃO (Nas costas do boneco)
    // ==========================================
    final backpackRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 12),
        width: 22,
        height: 14,
      ),
      const Radius.circular(5),
    );
    final backpackPaint = Paint()..color = const Color(0xFF6D4C41); // Couro marrom
    canvas.drawRRect(backpackRect, backpackPaint);

    // Detalhe das tiras da mochila
    final strapPaint = Paint()
      ..color = const Color(0xFF4E342E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(center.dx - 6, center.dy + 5),
      Offset(center.dx - 6, center.dy + 15),
      strapPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 6, center.dy + 5),
      Offset(center.dx + 6, center.dy + 15),
      strapPaint,
    );

    // ==========================================
    // 3. CORPO / JAQUETA DE AVENTUREIRO
    // ==========================================
    final bodyPaint = Paint()..color = primaryColor; // Cor do explorador personalizada
    canvas.drawCircle(Offset(center.dx, center.dy + 3), 14, bodyPaint);

    // ==========================================
    // 4. BRAÇO DIREITO & LANTERNA NA MÃO
    // ==========================================
    // Braço direito estendido para frente
    final armPaint = Paint()
      ..color = accentColor
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawLine(
      Offset(center.dx + 8, center.dy + 3),
      Offset(center.dx + 11, center.dy - 10),
      armPaint,
    );

    // Mão
    final handPaint = Paint()..color = const Color(0xFFFFCC80); // Pele
    canvas.drawCircle(Offset(center.dx + 11, center.dy - 10), 3.0, handPaint);

    // Corpo da Lanterna (Cilindro metálico escuro)
    final torchPaint = Paint()..color = const Color(0xFF1E293B);
    final torchRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx + 11, center.dy - 13),
        width: 6.5,
        height: 10,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(torchRect, torchPaint);

    // Lente acesa da lanterna (brilho amarelo ouro)
    final lensPaint = Paint()..color = const Color(0xFFFFEB3B);
    canvas.drawCircle(Offset(center.dx + 11, center.dy - 17), 3.8, lensPaint);

    final lensGlowPaint = Paint()
      ..color = const Color(0xFFFFF59D).withOpacity(0.9)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawCircle(Offset(center.dx + 11, center.dy - 17), 5.5, lensGlowPaint);

    // ==========================================
    // 5. BRAÇO ESQUERDO & BÚSSOLA NA MÃO
    // ==========================================
    // Braço esquerdo segurando a bússola ao lado do peito
    canvas.drawLine(
      Offset(center.dx - 8, center.dy + 3),
      Offset(center.dx - 12, center.dy - 4),
      armPaint,
    );

    // Mão esquerda
    canvas.drawCircle(Offset(center.dx - 12, center.dy - 4), 3.0, handPaint);

    // Aro Dourado da Bússola
    final compassOffset = Offset(center.dx - 13, center.dy - 7);
    final compassRingPaint = Paint()
      ..color = const Color(0xFFFFD700) // Ouro
      ..style = PaintingStyle.fill;
    canvas.drawCircle(compassOffset, 6.0, compassRingPaint);

    // Fundo do mostrador da bússola (branco/marfim)
    final compassFacePaint = Paint()..color = Colors.white;
    canvas.drawCircle(compassOffset, 4.2, compassFacePaint);

    // Agulha Magnética da Bússola (Vermelho apontando para frente / Norte)
    final needleNorthPaint = Paint()..color = const Color(0xFFEF4444);
    final needleNorth = Path()
      ..moveTo(compassOffset.dx, compassOffset.dy)
      ..lineTo(compassOffset.dx - 1.5, compassOffset.dy)
      ..lineTo(compassOffset.dx, compassOffset.dy - 4.2)
      ..close();
    canvas.drawPath(needleNorth, needleNorthPaint);

    // Agulha Magnética Sul (Azul/Prata)
    final needleSouthPaint = Paint()..color = const Color(0xFF64748B);
    final needleSouth = Path()
      ..moveTo(compassOffset.dx, compassOffset.dy)
      ..lineTo(compassOffset.dx + 1.5, compassOffset.dy)
      ..lineTo(compassOffset.dx, compassOffset.dy + 4.2)
      ..close();
    canvas.drawPath(needleSouth, needleSouthPaint);

    // Ponto central da agulha
    canvas.drawCircle(compassOffset, 1.0, Paint()..color = Colors.black);

    // ==========================================
    // 6. CABEÇA E CHAPÉU DE EXPLORADOR
    // ==========================================
    // Sombra suave sob o chapéu
    canvas.drawCircle(
      Offset(center.dx, center.dy - 2),
      12.5,
      Paint()..color = Colors.black.withOpacity(0.35),
    );

    // Aba do chapéu de safári/aventureiro (Cáqui clássico)
    final hatBrimPaint = Paint()..color = const Color(0xFFD4A373);
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 11.5, hatBrimPaint);

    // Borda costurada da aba
    final hatBrimEdge = Paint()
      ..color = const Color(0xFFBC6C25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 11.5, hatBrimEdge);

    // Faixa colorida com a cor do explorador no chapéu
    final hatBandPaint = Paint()..color = primaryColor;
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 7.5, hatBandPaint);

    // Copa do chapéu (centro)
    final hatCrownPaint = Paint()..color = const Color(0xFFE6CCB2);
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 6.5, hatCrownPaint);

    // Plaquinha / Emblema dourado no chapéu
    final badgePaint = Paint()..color = const Color(0xFFFFD700);
    canvas.drawCircle(Offset(center.dx, center.dy - 9.2), 1.6, badgePaint);
  }

  @override
  bool shouldRepaint(covariant _ExplorerCharacterPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}
