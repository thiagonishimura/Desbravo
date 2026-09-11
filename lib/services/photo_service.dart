import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/database/db_helper.dart';
import '../models/discovery_photo.dart';
import 'auth_service.dart';

class PhotoService extends ChangeNotifier {
  final AuthService authService;
  final DbHelper _db = DbHelper.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  List<DiscoveryPhoto> _myPhotos = [];
  List<DiscoveryPhoto> get myPhotos => _myPhotos;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  PhotoService(this.authService);

  Future<void> init() async {
    await loadLocalPhotos();
    _listenToCloudPhotos();
  }

  Future<void> loadLocalPhotos() async {
    _isLoading = true;
    notifyListeners();
    try {
      final userId = authService.currentUser?.id;
      final photos = await _db.getAllDiscoveryPhotos(userId: userId);
      _myPhotos = photos;
    } catch (e) {
      debugPrint('Erro ao carregar fotos locais: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _listenToCloudPhotos() {
    final userId = authService.currentUser?.id;
    if (userId == null || userId.isEmpty) return;

    try {
      _firestore
          .collection('users')
          .doc(userId)
          .collection('discovery_photos')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen((snapshot) async {
        final cloudPhotos = snapshot.docs
            .map((doc) => DiscoveryPhoto.fromFirestore(doc.data()))
            .toList();

        // Se houver fotos na nuvem que não temos no sqlite, salva localmente
        for (final cp in cloudPhotos) {
          final exists = _myPhotos.any((p) => p.id == cp.id);
          if (!exists) {
            await _db.insertDiscoveryPhoto(cp);
          }
        }
        await loadLocalPhotos();
      }, onError: (err) {
        debugPrint('Erro no stream de fotos: $err');
      });
    } catch (e) {
      debugPrint('Erro ao conectar listener de fotos na nuvem: $e');
    }
  }

  /// Abre a câmera para registrar uma foto
  Future<XFile?> captureFromCamera() async {
    try {
      final xFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
      );
      return xFile;
    } catch (e) {
      debugPrint('Erro ao abrir câmera: $e');
      return null;
    }
  }

  /// Salva foto tirada no diário de bordo com coordenadas, nome do local e comentário
  Future<DiscoveryPhoto?> saveDiscoveryPhoto({
    required XFile imageFile,
    required String locationName,
    required String comment,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Salva arquivo permanentemente no diretório de documentos do app
      String localSavedPath = imageFile.path;
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final photosDir = Directory(p.join(appDir.path, 'discovery_photos'));
        if (!photosDir.existsSync()) {
          photosDir.createSync(recursive: true);
        }
        final fileName = 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedFile = File(p.join(photosDir.path, fileName));
        await savedFile.writeAsBytes(bytes);
        localSavedPath = savedFile.path;
      } catch (e) {
        debugPrint('Erro ao salvar arquivo em diretório permanente: $e');
      }

      final photoId = 'photo_${DateTime.now().millisecondsSinceEpoch}';
      final currentUser = authService.currentUser;

      final photo = DiscoveryPhoto(
        id: photoId,
        userId: currentUser?.id ?? '',
        userName: currentUser?.name ?? 'Explorador',
        locationName: locationName.trim(),
        comment: comment.trim(),
        localImagePath: localSavedPath,
        imageBase64: base64Image,
        latitude: latitude,
        longitude: longitude,
        timestamp: DateTime.now(),
      );

      // Salva no banco local SQLite
      await _db.insertDiscoveryPhoto(photo);
      _myPhotos.insert(0, photo);
      notifyListeners();

      // Sincroniza com Cloud Firestore
      if (currentUser != null && currentUser.id.isNotEmpty) {
        try {
          await _firestore
              .collection('users')
              .doc(currentUser.id)
              .collection('discovery_photos')
              .doc(photo.id)
              .set(photo.toFirestore());
        } catch (e) {
          debugPrint('Erro ao sincronizar foto com Firestore: $e');
        }
      }

      return photo;
    } catch (e) {
      debugPrint('Erro ao salvar foto de descoberta: $e');
      return null;
    }
  }

  /// Retorna stream de fotos de um amigo específico em tempo real
  Stream<List<DiscoveryPhoto>> getFriendPhotosStream(String friendUserId) {
    return _firestore
        .collection('users')
        .doc(friendUserId)
        .collection('discovery_photos')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DiscoveryPhoto.fromFirestore(doc.data()))
            .toList());
  }

  /// Exclui uma foto do diário de descobertas
  Future<void> deletePhoto(String photoId) async {
    try {
      _myPhotos.removeWhere((p) => p.id == photoId);
      notifyListeners();

      await _db.deleteDiscoveryPhoto(photoId);

      final userId = authService.currentUser?.id;
      if (userId != null && userId.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('discovery_photos')
            .doc(photoId)
            .delete();
      }
    } catch (e) {
      debugPrint('Erro ao deletar foto: $e');
    }
  }
}

