import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/friend_model.dart';
import 'auth_service.dart';

class FriendsService extends ChangeNotifier {
  static const String _prefsKeyFriends = 'mapa_friends_list';
  final AuthService _authService;

  List<FriendModel> _friends = [];
  Timer? _movementTicker;
  bool _isLoading = false;

  FriendsService(this._authService);

  List<FriendModel> get friends => _friends;
  bool get isLoading => _isLoading;
  int get onlineFriendsCount => _friends.where((f) => f.isOnline).length;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final friendsJson = prefs.getString(_prefsKeyFriends);

      if (friendsJson != null) {
        final List<dynamic> decoded = json.decode(friendsJson) as List<dynamic>;
        _friends = decoded
            .map((item) => FriendModel.fromMap(item as Map<String, dynamic>))
            .toList();
      }

      // Se a lista estiver vazia (primeira execução), inicializa com amigos de demonstração
      if (_friends.isEmpty) {
        _friends = _generateInitialFriends();
        await _saveFriends();
      }

      _startMovementTicker();
    } catch (e) {
      debugPrint('Erro ao inicializar FriendsService: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Lista inicial de amigos exploradores com mensagens de status personalizadas
  List<FriendModel> _generateInitialFriends() {
    // Base de referência em Belém (próximo ao Ver-o-Peso / Estação das Docas)
    const baseLat = -1.4558;
    const baseLng = -48.5039;

    return [
      FriendModel(
        id: 'friend_clara_1001',
        friendCode: '#EXP-1001',
        name: 'Clara Silva',
        statusMessage: 'Explorando o Ver-o-Peso! 🐟✨',
        latitude: baseLat + 0.0012,
        longitude: baseLng + 0.0015,
        heading: 45.0,
        level: 5,
        rankTitle: 'Desbravador Urbano',
        avatarColorIndex: 1, // Esmeralda
        lastSeen: DateTime.now(),
      ),
      FriendModel(
        id: 'friend_lucas_1002',
        friendCode: '#EXP-1002',
        name: 'Lucas Santos',
        statusMessage: 'Tomando um açaí gelado no Ver-o-Rio 🍧😋',
        latitude: baseLat - 0.0018,
        longitude: baseLng + 0.0008,
        heading: 120.0,
        level: 8,
        rankTitle: 'Rastreador de Trilhas',
        avatarColorIndex: 2, // Roxo
        lastSeen: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
      FriendModel(
        id: 'friend_mariana_1003',
        friendCode: '#EXP-1003',
        name: 'Mariana Costa',
        statusMessage: 'Fotografando as aves no Mangal das Garças 🦜🌿',
        latitude: baseLat + 0.0022,
        longitude: baseLng - 0.0019,
        heading: 210.0,
        level: 12,
        rankTitle: 'Mestre Cartógrafo',
        avatarColorIndex: 3, // Âmbar / Laranja
        lastSeen: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
    ];
  }

  /// Salva a lista de amigos localmente no SharedPreferences
  Future<void> _saveFriends() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _friends.map((f) => f.toMap()).toList();
      await prefs.setString(_prefsKeyFriends, json.encode(list));
    } catch (e) {
      debugPrint('Erro ao salvar amigos: $e');
    }
  }

  /// Adiciona um amigo a partir do seu Código de Explorador (#EXP-XXXX)
  Future<Map<String, dynamic>> addFriendByCode(String inputCode) async {
    final cleanCode = inputCode.trim().toUpperCase();

    if (cleanCode.isEmpty) {
      return {
        'success': false,
        'message': 'Por favor, digite o código de explorador.'
      };
    }

    // Não pode adicionar a si mesmo
    if (_authService.currentUser != null &&
        _authService.currentUser!.friendCode.toUpperCase() == cleanCode) {
      return {
        'success': false,
        'message': 'Você não pode adicionar o seu próprio código!'
      };
    }

    // Verifica se já é amigo
    if (_friends.any((f) => f.friendCode.toUpperCase() == cleanCode)) {
      return {
        'success': false,
        'message': 'Este explorador já está na sua lista de amigos!'
      };
    }

    // Se o código for conhecido ou novo gerado
    final formattedCode = cleanCode.startsWith('#') ? cleanCode : '#$cleanCode';

    // 1. Tenta buscar no Firebase Firestore se for um amigo real cadastrado
    try {
      final query = await FirebaseFirestore.instance
          .collection('users')
          .where('friendCode', isEqualTo: formattedCode)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        final realFriend = FriendModel(
          id: data['id'] as String? ?? query.docs.first.id,
          friendCode: data['friendCode'] as String? ?? formattedCode,
          name: data['name'] as String? ?? 'Explorador Real',
          statusMessage:
              data['statusMessage'] as String? ?? 'Explorando novos caminhos!',
          latitude: (data['latitude'] as num?)?.toDouble() ?? -1.4558,
          longitude: (data['longitude'] as num?)?.toDouble() ?? -48.5039,
          heading: (data['heading'] as num?)?.toDouble() ?? 0.0,
          level: 2,
          rankTitle: 'Desbravador Real',
          avatarColorIndex: (data['name']?.toString().length ?? 1) % 4,
          lastSeen: data['lastSeen'] != null
              ? DateTime.fromMillisecondsSinceEpoch(data['lastSeen'] as int)
              : DateTime.now(),
        );

        _friends.add(realFriend);
        await _saveFriends();
        notifyListeners();

        return {
          'success': true,
          'message':
              '${realFriend.name} foi adicionado com sucesso direto do Firebase!',
          'friend': realFriend,
        };
      }
    } catch (e) {
      debugPrint('Busca de amigo no Firestore: $e');
    }

    // 2. Se não estiver no Firestore (código de demonstração), gera explorador dinâmico
    final rnd = math.Random();
    final names = [
      'Rodrigo Lima',
      'Beatriz Souza',
      'Gabriel Alves',
      'Camila Ramos',
      'Thiago Rocha',
      'Fernanda Dias',
      'Matheus Pinho'
    ];
    final statuses = [
      'Descobrindo novos becos e praças! 🧭',
      'Atrás do melhor tacacá da cidade! 🥣🤤',
      'Caminhando pelo Theatro da Paz 🎭✨',
      'Quase completando o mapa da região! 🗺️',
      'Subindo de nível no Desbravô! 🚀',
    ];

    // Localização próxima à do usuário se disponível
    double targetLat = -1.4558;
    double targetLng = -48.5039;

    if (_authService.currentUser != null &&
        _authService.currentUser!.latitude != 0.0) {
      targetLat =
          _authService.currentUser!.latitude + (rnd.nextDouble() - 0.5) * 0.004;
      targetLng = _authService.currentUser!.longitude +
          (rnd.nextDouble() - 0.5) * 0.004;
    }

    final newFriend = FriendModel(
      id: 'friend_${DateTime.now().millisecondsSinceEpoch}',
      friendCode: cleanCode.startsWith('#') ? cleanCode : '#$cleanCode',
      name: names[rnd.nextInt(names.length)],
      statusMessage: statuses[rnd.nextInt(statuses.length)],
      latitude: targetLat,
      longitude: targetLng,
      heading: rnd.nextDouble() * 360,
      level: rnd.nextInt(10) + 2,
      rankTitle: 'Aventureiro Nato',
      avatarColorIndex: rnd.nextInt(4),
      lastSeen: DateTime.now(),
    );

    _friends.add(newFriend);
    await _saveFriends();
    notifyListeners();

    return {
      'success': true,
      'message':
          '${newFriend.name} foi adicionado com sucesso aos seus amigos!',
      'friend': newFriend,
    };
  }

  /// Remove um amigo da lista
  Future<void> removeFriend(String friendId) async {
    _friends.removeWhere((f) => f.id == friendId);
    await _saveFriends();
    notifyListeners();
  }

  /// Simula movimentação suave e em tempo real dos amigos no mapa
  void _startMovementTicker() {
    _movementTicker?.cancel();
    _movementTicker = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_friends.isEmpty) return;

      final rnd = math.Random();
      bool changed = false;

      for (int i = 0; i < _friends.length; i++) {
        final friend = _friends[i];
        // 70% de chance de dar alguns passos
        if (rnd.nextDouble() < 0.70) {
          // Deslocamento suave (~5 a 15 metros)
          final dLat = (rnd.nextDouble() - 0.48) * 0.00015;
          final dLng = (rnd.nextDouble() - 0.48) * 0.00015;

          final newHeading =
              (friend.heading + (rnd.nextDouble() - 0.5) * 45) % 360;

          _friends[i] = friend.copyWith(
            latitude: friend.latitude + dLat,
            longitude: friend.longitude + dLng,
            heading: newHeading,
            lastSeen: DateTime.now(),
          );
          changed = true;
        }
      }

      if (changed) {
        notifyListeners();
      }
    });
  }

  /// Recalibra a posição dos amigos caso o usuário esteja em uma coordenada distante de Belém
  void alignFriendsAroundUser(LatLng userPos) {
    if (_friends.isEmpty) return;

    final rnd = math.Random();
    for (int i = 0; i < _friends.length; i++) {
      // Se os amigos estiverem a mais de 50km, aproxima deles para uma experiência interativa
      final distMeters = const Distance().as(
        LengthUnit.Meter,
        userPos,
        LatLng(_friends[i].latitude, _friends[i].longitude),
      );

      if (distMeters > 50000) {
        final offsetLat = (rnd.nextDouble() - 0.5) * 0.003;
        final offsetLng = (rnd.nextDouble() - 0.5) * 0.003;
        _friends[i] = _friends[i].copyWith(
          latitude: userPos.latitude + offsetLat,
          longitude: userPos.longitude + offsetLng,
        );
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _movementTicker?.cancel();
    super.dispose();
  }
}
