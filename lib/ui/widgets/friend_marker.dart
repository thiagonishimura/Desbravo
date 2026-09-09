import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/friend_model.dart';

class FriendMarker extends StatelessWidget {
  final FriendModel friend;
  final VoidCallback onTap;

  const FriendMarker({
    super.key,
    required this.friend,
    required this.onTap,
  });

  Color _getFriendPrimaryColor() {
    switch (friend.avatarColorIndex % 4) {
      case 0:
        return const Color(0xFF10B981); // Esmeralda / Verde Floresta
      case 1:
        return const Color(0xFF8B5CF6); // Violeta / Roxo Real
      case 2:
        return const Color(0xFFF59E0B); // Âmbar / Laranja Sunset
      case 3:
      default:
        return const Color(0xFF06B6D4); // Ciano / Azul Elétrico
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = _getFriendPrimaryColor();

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 140,
        height: 140,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // 1. Radar sutil de localização do amigo no chão
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.12),
                border: Border.all(
                  color: primaryColor.withOpacity(0.35),
                  width: 1.2,
                ),
              ),
            ),

            // 2. Personagem do Amigo com Lanterna e Rotação
            Transform.rotate(
              angle: (friend.heading) * (math.pi / 180.0),
              child: CustomPaint(
                size: const Size(120, 120),
                painter: _FriendCharacterPainter(primaryColor: primaryColor),
              ),
            ),

            // 3. Etiqueta / Pill Flutuante Acima da Cabeça do Amigo
            Positioned(
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.darkBackground.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: primaryColor.withOpacity(0.7),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Ícone de balão de fala convidativo
                    const Text('💬', style: TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),

                    // Nome e Nível do Amigo
                    Text(
                      'Lv.${friend.level} ${friend.name.split(' ').first}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Ponto verde indicador de status online
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: friend.isOnline
                            ? AppColors.accentGreen
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendCharacterPainter extends CustomPainter {
  final Color primaryColor;

  _FriendCharacterPainter({required this.primaryColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // ==========================================
    // 1. FEIXE DE LUZ DA LANTERNA DO AMIGO
    // ==========================================
    final beamStart = Offset(center.dx + 10, center.dy - 14);
    const beamLength = 55.0;
    const beamSpread = 28.0;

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
        colors: [
          primaryColor.withOpacity(0.75),
          primaryColor.withOpacity(0.35),
          primaryColor.withOpacity(0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: beamStart, radius: beamLength + 5))
      ..style = PaintingStyle.fill;

    canvas.drawPath(beamPath, beamPaint);

    // ==========================================
    // 2. MOCHILA DO AMIGO
    // ==========================================
    final backpackRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 11),
        width: 18,
        height: 12,
      ),
      const Radius.circular(4),
    );
    final backpackPaint = Paint()..color = const Color(0xFF4A3E3D);
    canvas.drawRRect(backpackRect, backpackPaint);

    // ==========================================
    // 3. CORPO / JAQUETA COLORIDA DO AMIGO
    // ==========================================
    final bodyPaint = Paint()..color = primaryColor;
    canvas.drawCircle(Offset(center.dx, center.dy + 2), 13, bodyPaint);

    // ==========================================
    // 4. BRAÇO DIREITO COM LANTERNA
    // ==========================================
    final armPaint = Paint()
      ..color = primaryColor.withOpacity(0.85)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    canvas.drawLine(
      Offset(center.dx + 7, center.dy + 2),
      Offset(center.dx + 10, center.dy - 8),
      armPaint,
    );

    // Lanterna
    final torchPaint = Paint()..color = const Color(0xFF1E293B);
    final torchRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx + 10, center.dy - 11),
        width: 5.5,
        height: 8.5,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(torchRect, torchPaint);

    // Lente luminosa
    canvas.drawCircle(
      Offset(center.dx + 10, center.dy - 15),
      3.2,
      Paint()..color = Colors.white,
    );

    // ==========================================
    // 5. CABEÇA E CHAPÉU
    // ==========================================
    // Chapéu de explorador do amigo
    final hatBrimPaint = Paint()..color = const Color(0xFFB08968);
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 10.5, hatBrimPaint);

    // Faixa colorida no chapéu
    final hatBandPaint = Paint()..color = primaryColor;
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 7.0, hatBandPaint);

    // Copa do chapéu
    final hatCrownPaint = Paint()..color = const Color(0xFFDDB892);
    canvas.drawCircle(Offset(center.dx, center.dy - 2), 5.5, hatCrownPaint);
  }

  @override
  bool shouldRepaint(covariant _FriendCharacterPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor;
  }
}

