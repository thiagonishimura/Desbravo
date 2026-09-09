class TouristSpot {
  final String id;
  final String name;
  final String
      category; // 'Histórico', 'Cultural', 'Natureza', 'Monumento', 'Arquitetura'
  final double latitude;
  final double longitude;
  final String shortHistory;
  final String funFact;
  final int xpReward;
  final String iconEmoji;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  TouristSpot({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.shortHistory,
    required this.funFact,
    this.xpReward = 150,
    this.iconEmoji = '🏛️',
    this.isUnlocked = false,
    this.unlockedAt,
  });

  TouristSpot copyWith({
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return TouristSpot(
      id: id,
      name: name,
      category: category,
      latitude: latitude,
      longitude: longitude,
      shortHistory: shortHistory,
      funFact: funFact,
      xpReward: xpReward,
      iconEmoji: iconEmoji,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'shortHistory': shortHistory,
      'funFact': funFact,
      'xpReward': xpReward,
      'iconEmoji': iconEmoji,
      'isUnlocked': isUnlocked ? 1 : 0,
      'unlockedAt': unlockedAt?.millisecondsSinceEpoch,
    };
  }

  factory TouristSpot.fromMap(Map<String, dynamic> map) {
    return TouristSpot(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      shortHistory: map['shortHistory'] as String,
      funFact: map['funFact'] as String,
      xpReward: map['xpReward'] as int? ?? 150,
      iconEmoji: map['iconEmoji'] as String? ?? '🏛️',
      isUnlocked: (map['isUnlocked'] as int?) == 1,
      unlockedAt: map['unlockedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['unlockedAt'] as int)
          : null,
    );
  }
}
