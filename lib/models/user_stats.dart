class UserStats {
  final double totalDistanceMeters;
  final double totalAreaM2;
  final int totalPointsTracked;
  final int totalPoisUnlocked;
  final int totalXp;

  UserStats({
    this.totalDistanceMeters = 0.0,
    this.totalAreaM2 = 0.0,
    this.totalPointsTracked = 0,
    this.totalPoisUnlocked = 0,
    this.totalXp = 0,
  });

  // Cálculo de Nível (1 + sqrt(xp / 100)) ou degraus fixos
  int get level {
    if (totalXp < 200) return 1;
    if (totalXp < 600) return 2;
    if (totalXp < 1400) return 3;
    if (totalXp < 3000) return 4;
    if (totalXp < 6000) return 5;
    if (totalXp < 10000) return 6;
    return 7 + ((totalXp - 10000) ~/ 5000);
  }

  // Título de Explorador
  String get rankTitle {
    switch (level) {
      case 1:
        return 'Pioneiro de Quintal';
      case 2:
        return 'Explorador de Bairro';
      case 3:
        return 'Andarilho Urbano';
      case 4:
        return 'Desbravador da Cidade';
      case 5:
        return 'Cartógrafo Experiente';
      case 6:
        return 'Guia Lendário';
      default:
        return 'Mestre Supremo dos Mapas';
    }
  }

  // Progresso para o próximo nível (0.0 a 1.0)
  double get levelProgress {
    int currentBase = _xpThresholdForLevel(level);
    int nextBase = _xpThresholdForLevel(level + 1);
    if (nextBase <= currentBase) return 1.0;
    int progressXp = totalXp - currentBase;
    int neededXp = nextBase - currentBase;
    return (progressXp / neededXp).clamp(0.0, 1.0);
  }

  int get xpToNextLevel {
    int nextBase = _xpThresholdForLevel(level + 1);
    return (nextBase - totalXp).clamp(0, 999999);
  }

  int _xpThresholdForLevel(int lvl) {
    switch (lvl) {
      case 1:
        return 0;
      case 2:
        return 200;
      case 3:
        return 600;
      case 4:
        return 1400;
      case 5:
        return 3000;
      case 6:
        return 6000;
      case 7:
        return 10000;
      default:
        return 10000 + (lvl - 7) * 5000;
    }
  }

  UserStats copyWith({
    double? totalDistanceMeters,
    double? totalAreaM2,
    int? totalPointsTracked,
    int? totalPoisUnlocked,
    int? totalXp,
  }) {
    return UserStats(
      totalDistanceMeters: totalDistanceMeters ?? this.totalDistanceMeters,
      totalAreaM2: totalAreaM2 ?? this.totalAreaM2,
      totalPointsTracked: totalPointsTracked ?? this.totalPointsTracked,
      totalPoisUnlocked: totalPoisUnlocked ?? this.totalPoisUnlocked,
      totalXp: totalXp ?? this.totalXp,
    );
  }
}
