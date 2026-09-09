class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconEmoji;
  final int xpReward;
  final double targetValue;
  final double currentValue;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconEmoji,
    required this.xpReward,
    required this.targetValue,
    this.currentValue = 0.0,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  Achievement copyWith({
    double? currentValue,
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      iconEmoji: iconEmoji,
      xpReward: xpReward,
      targetValue: targetValue,
      currentValue: currentValue ?? this.currentValue,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'iconEmoji': iconEmoji,
      'xpReward': xpReward,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'isUnlocked': isUnlocked ? 1 : 0,
      'unlockedAt': unlockedAt?.millisecondsSinceEpoch,
    };
  }

  factory Achievement.fromMap(Map<String, dynamic> map) {
    return Achievement(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      iconEmoji: map['iconEmoji'] as String,
      xpReward: map['xpReward'] as int,
      targetValue: (map['targetValue'] as num).toDouble(),
      currentValue: (map['currentValue'] as num?)?.toDouble() ?? 0.0,
      isUnlocked: (map['isUnlocked'] as int?) == 1,
      unlockedAt: map['unlockedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['unlockedAt'] as int)
          : null,
    );
  }
}
