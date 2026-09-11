import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';

class DiscoveryPhoto {
  final String id;
  final String userId;
  final String userName;
  final String locationName;
  final String comment;
  final String? localImagePath;
  final String? imageBase64;
  final double latitude;
  final double longitude;
  final DateTime timestamp;

  DiscoveryPhoto({
    required this.id,
    required this.userId,
    required this.userName,
    required this.locationName,
    required this.comment,
    this.localImagePath,
    this.imageBase64,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'locationName': locationName,
      'comment': comment,
      'localImagePath': localImagePath,
      'imageBase64': imageBase64,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory DiscoveryPhoto.fromMap(Map<String, dynamic> map) {
    return DiscoveryPhoto(
      id: map['id'] as String,
      userId: (map['userId'] as String?) ?? '',
      userName: (map['userName'] as String?) ?? 'Explorador',
      locationName: (map['locationName'] as String?) ?? '',
      comment: (map['comment'] as String?) ?? '',
      localImagePath: map['localImagePath'] as String?,
      imageBase64: map['imageBase64'] as String?,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num).toInt(),
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'locationName': locationName,
      'comment': comment,
      'imageBase64': imageBase64,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory DiscoveryPhoto.fromFirestore(Map<String, dynamic> map) {
    return DiscoveryPhoto(
      id: map['id'] as String? ?? '',
      userId: (map['userId'] as String?) ?? '',
      userName: (map['userName'] as String?) ?? 'Explorador',
      locationName: (map['locationName'] as String?) ?? '',
      comment: (map['comment'] as String?) ?? '',
      imageBase64: map['imageBase64'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      timestamp: map['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch((map['timestamp'] as num).toInt())
          : DateTime.now(),
    );
  }

  /// Retorna ImageProvider adequado (Arquivo local se existir, senão Base64 da nuvem)
  ImageProvider? getImageProvider() {
    if (localImagePath != null && localImagePath!.isNotEmpty) {
      final file = File(localImagePath!);
      if (file.existsSync()) {
        return FileImage(file);
      }
    }
    if (imageBase64 != null && imageBase64!.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(imageBase64!));
      } catch (_) {}
    }
    return null;
  }
}

