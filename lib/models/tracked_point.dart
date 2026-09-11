class TrackedPoint {
  final int? id;
  final String? userId;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double accuracy;
  final double speed;
  final double altitude;

  TrackedPoint({
    this.id,
    this.userId,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracy = 0.0,
    this.speed = 0.0,
    this.altitude = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'accuracy': accuracy,
      'speed': speed,
      'altitude': altitude,
    };
  }

  factory TrackedPoint.fromMap(Map<String, dynamic> map) {
    return TrackedPoint(
      id: map['id'] as int?,
      userId: map['userId'] as String?,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      speed: (map['speed'] as num?)?.toDouble() ?? 0.0,
      altitude: (map['altitude'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class HeatmapCell {
  final double latitude;
  final double longitude;
  int intensity; // Quantas vezes o usuário esteve nesta proximidade

  HeatmapCell({
    required this.latitude,
    required this.longitude,
    this.intensity = 1,
  });
}
