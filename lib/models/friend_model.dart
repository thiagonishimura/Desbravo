class FriendModel {
  final String id;
  final String friendCode;
  final String name;
  final String statusMessage; // A frase que aparece quando tocamos no amigo!
  final double latitude;
  final double longitude;
  final double heading;
  final int level;
  final String rankTitle;
  final DateTime lastSeen;
  final int avatarColorIndex; // 0: Azul, 1: Esmeralda, 2: Roxo, 3: Laranja
  final bool isGhostMode;

  FriendModel({
    required this.id,
    required this.friendCode,
    required this.name,
    this.statusMessage = 'Descobrindo novos caminhos!',
    required this.latitude,
    required this.longitude,
    this.heading = 0.0,
    this.level = 1,
    this.rankTitle = 'Pioneiro de Quintal',
    DateTime? lastSeen,
    this.avatarColorIndex = 1,
    this.isGhostMode = false,
  }) : lastSeen = lastSeen ?? DateTime.now();

  bool get isOnline {
    // Considera online se a última atualização foi nos últimos 5 minutos
    return DateTime.now().difference(lastSeen).inMinutes < 5;
  }

  FriendModel copyWith({
    String? id,
    String? friendCode,
    String? name,
    String? statusMessage,
    double? latitude,
    double? longitude,
    double? heading,
    int? level,
    String? rankTitle,
    DateTime? lastSeen,
    int? avatarColorIndex,
    bool? isGhostMode,
  }) {
    return FriendModel(
      id: id ?? this.id,
      friendCode: friendCode ?? this.friendCode,
      name: name ?? this.name,
      statusMessage: statusMessage ?? this.statusMessage,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      heading: heading ?? this.heading,
      level: level ?? this.level,
      rankTitle: rankTitle ?? this.rankTitle,
      lastSeen: lastSeen ?? this.lastSeen,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      isGhostMode: isGhostMode ?? this.isGhostMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'friendCode': friendCode,
      'name': name,
      'statusMessage': statusMessage,
      'latitude': latitude,
      'longitude': longitude,
      'heading': heading,
      'level': level,
      'rankTitle': rankTitle,
      'lastSeen': lastSeen.millisecondsSinceEpoch,
      'avatarColorIndex': avatarColorIndex,
      'isGhostMode': isGhostMode ? 1 : 0,
    };
  }

  factory FriendModel.fromMap(Map<String, dynamic> map) {
    return FriendModel(
      id: map['id'] as String? ?? '',
      friendCode: map['friendCode'] as String? ?? '',
      name: map['name'] as String? ?? 'Amigo Explorador',
      statusMessage: map['statusMessage'] as String? ?? 'Descobrindo novos caminhos!',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      heading: (map['heading'] as num?)?.toDouble() ?? 0.0,
      level: map['level'] as int? ?? 1,
      rankTitle: map['rankTitle'] as String? ?? 'Pioneiro',
      lastSeen: map['lastSeen'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastSeen'] as int)
          : DateTime.now(),
      avatarColorIndex: map['avatarColorIndex'] as int? ?? 1,
      isGhostMode: map['isGhostMode'] == 1 || map['isGhostMode'] == true,
    );
  }
}

