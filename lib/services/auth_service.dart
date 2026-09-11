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
  String? _errorMessage;

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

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

  /// Gera um código exclusivo com 6 caracteres alfanuméricos (ex: K9X2M4)
  static String generateFriendCode() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Sem 0/O e 1/I para máxima legibilidade
    final rnd = math.Random();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  /// Cadastro com e-mail, telefone e senha validado estritamente no Firebase
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        _errorMessage = 'Não foi possível obter o ID do usuário após cadastro.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final friendCode = generateFriendCode();
      final newProfile = UserProfile(
        id: uid,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        friendCode: friendCode,
        statusMessage: 'Explorando novos caminhos! 🧭',
        avatarColorIndex: 0,
        avatarEmoji: '🤠',
      );

      // Salva no Cloud Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(newProfile.toMap());

      // Salva localmente em SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKeyUser, json.encode(newProfile.toMap()));

      _currentUser = newProfile;
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (fbError) {
      debugPrint('FirebaseAuthException no cadastro: ${fbError.code}');
      switch (fbError.code) {
        case 'email-already-in-use':
          _errorMessage = 'Este e-mail já está cadastrado no sistema. Faça login.';
          break;
        case 'invalid-email':
          _errorMessage = 'O formato do e-mail é inválido.';
          break;
        case 'weak-password':
          _errorMessage = 'A senha escolhida é fraca. Use no mínimo 6 caracteres.';
          break;
        case 'network-request-failed':
          _errorMessage = 'Sem conexão com a internet. Verifique sua rede.';
          break;
        default:
          _errorMessage = fbError.message ?? 'Falha ao realizar cadastro.';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Erro inesperado no cadastro: $e');
      _errorMessage = 'Erro no servidor de autenticação: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login com e-mail e senha validado estritamente contra o Firebase
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        _errorMessage = 'Identificador do usuário não encontrado.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Busca dados do usuário no Cloud Firestore
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      UserProfile profile;
      if (doc.exists && doc.data() != null) {
        profile = UserProfile.fromMap(doc.data()!);
      } else {
        // Cria perfil básico se a conta de Auth existia sem Firestore correspondente
        final friendCode = generateFriendCode();
        profile = UserProfile(
          id: uid,
          name: email.split('@').first,
          email: email.trim(),
          phone: '',
          friendCode: friendCode,
          statusMessage: 'Explorando o mapa! 🧭',
          avatarColorIndex: 0,
          avatarEmoji: '🤠',
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set(profile.toMap());
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKeyUser, json.encode(profile.toMap()));

      _currentUser = profile;
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (fbError) {
      debugPrint('FirebaseAuthException no login: ${fbError.code}');
      switch (fbError.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-email':
          _errorMessage = 'email ou senha errada, tente novamente!';
          break;
        case 'user-disabled':
          _errorMessage = 'Esta conta foi desativada por um administrador.';
          break;
        case 'too-many-requests':
          _errorMessage = 'Muitas tentativas. Bloqueado temporariamente por segurança.';
          break;
        case 'network-request-failed':
          _errorMessage = 'Falha de conexão com o servidor. Verifique sua internet.';
          break;
        default:
          _errorMessage = 'email ou senha errada, tente novamente!';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Erro inesperado no login: $e');
      _errorMessage = 'Não foi possível validar as informações no banco de dados.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Atualiza o avatar personalizado do explorador (cor e emoji)
  Future<void> updateAvatar({
    required int colorIndex,
    required String emoji,
  }) async {
    if (_currentUser == null) return;

    final updated = _currentUser!.copyWith(
      avatarColorIndex: colorIndex,
      avatarEmoji: emoji,
    );
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyUser, json.encode(updated.toMap()));

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(updated.id)
          .set({
        'avatarColorIndex': colorIndex,
        'avatarEmoji': emoji,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Erro ao atualizar avatar no Firestore: $e');
    }

    notifyListeners();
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
