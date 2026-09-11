class UserProfile {
  final String id;
  final String name;
  final String email; // Obrigatório
  final String phone; // Obrigatório
  final String friendCode; // Ex: #EXP-8421
  final String statusMessage; // Ex: "Explorando o Ver-o-Peso!"
  final double latitude;
  final double longitude;
  final double heading;
  final bool isGhostMode; // Modo invisível para amigos
  final int avatarColorIndex; // 0: Ciano, 1: Esmeralda, 2: Âmbar, 3: Roxo, 4: Vermelho, 5: Grafite
  final String avatarEmoji; // Ícone de identificação (ex: 🤠, 🧢, 🪖, 👑)
  final DateTime lastSeen;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.friendCode,
    this.statusMessage = 'Explorando o mapa! 🧭',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.heading = 0.0,
    this.isGhostMode = false,
    this.avatarColorIndex = 0,
    this.avatarEmoji = '🤠',
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? friendCode,
    String? statusMessage,
    double? latitude,
    double? longitude,
    double? heading,
    bool? isGhostMode,
    int? avatarColorIndex,
    String? avatarEmoji,
    DateTime? lastSeen,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      friendCode: friendCode ?? this.friendCode,
      statusMessage: statusMessage ?? this.statusMessage,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      heading: heading ?? this.heading,
      isGhostMode: isGhostMode ?? this.isGhostMode,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'friendCode': friendCode,
      'statusMessage': statusMessage,
      'latitude': latitude,
      'longitude': longitude,
      'heading': heading,
      'isGhostMode': isGhostMode ? 1 : 0,
      'avatarColorIndex': avatarColorIndex,
      'avatarEmoji': avatarEmoji,
      'lastSeen': lastSeen.millisecondsSinceEpoch,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'Explorador',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      friendCode: map['friendCode'] as String? ?? '#EXP-0000',
      statusMessage: map['statusMessage'] as String? ?? 'Explorando o mapa! 🧭',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      heading: (map['heading'] as num?)?.toDouble() ?? 0.0,
      isGhostMode: map['isGhostMode'] == 1 || map['isGhostMode'] == true,
      avatarColorIndex: (map['avatarColorIndex'] as num?)?.toInt() ?? 0,
      avatarEmoji: map['avatarEmoji'] as String? ?? '🤠',
      lastSeen: map['lastSeen'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastSeen'] as int)
          : DateTime.now(),
    );
  }
}

