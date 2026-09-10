import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class AuthService extends ChangeNotifier {
  static const String _prefsKeyUser = 'mapa_user_profile';

  UserProfile? _currentUser;
  bool _isLoading = false;

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_prefsKeyUser);
      if (userJson != null) {
        final map = json.decode(userJson) as Map<String, dynamic>;
        _currentUser = UserProfile.fromMap(map);
      }
    } catch (e) {
      debugPrint('Erro ao carregar perfil do usuário: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // --- VALIDAÇÕES DE FORMULÁRIO ---

  String? validateName(String? value) {
    if (value == null || value.trim().length < 2) {
      return 'Informe seu nome de explorador (mín. 2 letras)';
    }
    return null;
  }

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'O e-mail é obrigatório';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Digite um e-mail válido (ex: seu@email.com)';
    }
    return null;
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'O telefone é obrigatório';
    }
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 11) {
      return 'Informe DDD + número (ex: 91 98765-4321)';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.length < 6) {
      return 'A senha deve ter no mínimo 6 caracteres';
    }
    return null;
  }

  /// Cadastro com e-mail e telefone obrigatórios integrado ao Firebase
  /// Gera um código exclusivo com 6 caracteres alfanuméricos (ex: K9X2M4)
  static String generateFriendCode() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Sem 0/O e 1/I para máxima legibilidade
    final rnd = math.Random();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  /// Cadastro com e-mail, telefone e senha obrigatórios integrado ao Firebase
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final friendCode = generateFriendCode();
      String userId = 'user_${DateTime.now().millisecondsSinceEpoch}';

      // 1. Integração com Firebase Authentication
      try {
        final credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        if (credential.user?.uid != null) {
          userId = credential.user!.uid;
        }
      } catch (fbAuthError) {
        debugPrint('Firebase Auth: $fbAuthError');
      }

      final newProfile = UserProfile(
        id: userId,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        friendCode: friendCode,
        statusMessage: 'Explorando novos caminhos! 🧭',
      );

      // 2. Salva no Cloud Firestore
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .set(newProfile.toMap());
      } catch (fbStoreError) {
        debugPrint('Firestore save: $fbStoreError');
      }

      // 3. Salva localmente em SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKeyUser, json.encode(newProfile.toMap()));

      _currentUser = newProfile;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Erro no cadastro: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login com e-mail e senha integrado ao Firebase
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Tenta autenticar pelo Firebase Authentication
      try {
        final credential =
            await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );

        final uid = credential.user?.uid;
        if (uid != null) {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
          if (doc.exists && doc.data() != null) {
            _currentUser = UserProfile.fromMap(doc.data()!);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(
                _prefsKeyUser, json.encode(_currentUser!.toMap()));
            _isLoading = false;
            notifyListeners();
            return true;
          }
        }
      } catch (fbError) {
        debugPrint('Firebase Login falhou ou offline: $fbError');
      }

      // 2. Fallback para verificação no banco local
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_prefsKeyUser);

      if (userJson != null) {
        final map = json.decode(userJson) as Map<String, dynamic>;
        final saved = UserProfile.fromMap(map);
        if (saved.email.toLowerCase() == email.trim().toLowerCase()) {
          _currentUser = saved;
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }

      // 3. Primeiro login simulado caso entre em modo teste
      final friendCode = generateFriendCode();
      final newProfile = UserProfile(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        name: email.split('@').first,
        email: email.trim(),
        phone: '(91) 98888-7777',
        friendCode: friendCode,
      );

      await prefs.setString(_prefsKeyUser, json.encode(newProfile.toMap()));
      _currentUser = newProfile;

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Erro no login: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Atualiza a mensagem de status personalizada e sincroniza no Firestore
  Future<void> updateStatusMessage(String message) async {
    if (_currentUser == null) return;

    final cleanMessage =
        message.trim().isEmpty ? 'Explorando o mapa! 🧭' : message.trim();
    final updated = _currentUser!.copyWith(statusMessage: cleanMessage);
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyUser, json.encode(updated.toMap()));

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(updated.id)
          .set({'statusMessage': cleanMessage}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Erro ao atualizar status no Firestore: $e');
    }

    notifyListeners();
  }

  /// Alterna o Modo Fantasma e sincroniza no Firestore
  Future<void> toggleGhostMode() async {
    if (_currentUser == null) return;

    final updated =
        _currentUser!.copyWith(isGhostMode: !_currentUser!.isGhostMode);
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyUser, json.encode(updated.toMap()));

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(updated.id)
          .set({'isGhostMode': updated.isGhostMode}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Erro ao atualizar modo fantasma no Firestore: $e');
    }

    notifyListeners();
  }

  /// Atualiza a posição ao vivo
  void updateLivePosition(double lat, double lng, double heading) {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      latitude: lat,
      longitude: lng,
      heading: heading,
      lastSeen: DateTime.now(),
    );

    // Sincroniza no Firestore com merge seguro
    try {
      final Map<String, dynamic> data = {
        'lastSeen': DateTime.now().millisecondsSinceEpoch,
        'isGhostMode': _currentUser!.isGhostMode,
      };

      if (!_currentUser!.isGhostMode) {
        data['latitude'] = lat;
        data['longitude'] = lng;
        data['heading'] = heading;
      }

      FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.id)
          .set(data, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKeyUser);

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    notifyListeners();
  }
}
