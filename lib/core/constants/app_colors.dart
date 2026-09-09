import 'package:flutter/material.dart';

class AppColors {
  // Névoa e Fundo
  static const Color fogColor =
      Color(0xF40A0E17); // Névoa escura densa com tom azul-meia-noite
  static const Color fogBorder =
      Color(0x6638BDF8); // Brilho suave na borda descoberta
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color surfaceCard = Color(0xFF1E293B);
  static const Color surfaceCardLight = Color(0xFF334155);

  // Acentos e Gamificação
  static const Color primary =
      Color(0xFF38BDF8); // Azul ciano brilhante (radar/exploração)
  static const Color secondary =
      Color(0xFFF59E0B); // Dourado âmbar (XP, monumentos e conquistas)
  static const Color accentGreen =
      Color(0xFF10B981); // Verde para áreas e checkpoints
  static const Color accentPurple = Color(0xFF8B5CF6); // Roxo místico
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Calor (Heatmap)
  static const Color heatLow = Color(0x7700E5FF); // Azul ciano translúcido
  static const Color heatMedium = Color(0x9900E676); // Verde vívido
  static const Color heatHigh = Color(0xBBFFD600); // Amarelo quente
  static const Color heatIntense = Color(0xEED50000); // Vermelho brasa
}
