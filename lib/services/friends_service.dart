import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message.dart';
import '../models/friend_model.dart';
import 'auth_service.dart';

class FriendsService extends ChangeNotifier {
  static const String _prefsKeyFriends = 'mapa_friends_list';
  final AuthService _authService;

  List<FriendModel> _friends = [];
  bool _isLoading = false;
  int _unreadMessagesCount = 0;
  final Map<String, int> _unreadPerFriend = {};

  StreamSubscription<QuerySnapshot>? _friendsCollectionSub;
  StreamSubscription<QuerySnapshot>? _eventsCollectionSub;
  StreamSubscription<QuerySnapshot>? _chatsCollectionSub;
  final Map<String, StreamSubscription<DocumentSnapshot>> _friendDocSubs = {};

  final StreamController<Map<String, dynamic>> _incomingEventsController =
      StreamController<Map<String, dynamic>>.broadcast();

  FriendsService(this._authService) {
    _authService.addListener(_onAuthChanged);
  }

  List<FriendModel> get friends => _friends;
  bool get isLoading => _isLoading;
  int get onlineFriendsCount => _friends.where((f) => f.isOnline).length;
  int get unreadMessagesCount => _unreadMessagesCount;
  int getUnreadCount(String friendId) => _unreadPerFriend[friendId] ?? 0;
  Stream<Map<String, dynamic>> get incomingEvents =>
      _incomingEventsController.stream;

  void markMessagesAsRead() {
    if (_unreadMessagesCount > 0) {
      _unreadMessagesCount = 0;
      notifyListeners();
    }
  }

  Future<void> markChatAsRead(String friendId) async {
    final myUid = _authService.currentUser?.id;
    if (myUid == null) return;

    _unreadPerFriend.remove(friendId);
    _unreadMessagesCount =
        _unreadPerFriend.values.fold(0, (acc, val) => acc + val);
    notifyListeners();

    final chatId = getChatId(myUid, friendId);
    try {
      await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
        'unread_$myUid': 0,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Erro ao marcar chat como lido: $e');
    }
  }

  void _onAuthChanged() {
    if (_authService.currentUser != null) {
      _startFirestoreSubscriptions();
    } else {
      _cancelFirestoreSubscriptions();
      _friends.clear();
      _unreadMessagesCount = 0;
      notifyListeners();
    }
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final friendsJson = prefs.getString(_prefsKeyFriends);

      if (friendsJson != null) {
        final List<dynamic> decoded = json.decode(friendsJson) as List<dynamic>;
        // Remove quaisquer dados de amigos fictícios de execuções anteriores
        _friends = decoded
            .map((item) => FriendModel.fromMap(item as Map<String, dynamic>))
            .where((f) => !_isFakeFriend(f))
            .toList();
        await _saveFriends();
      }

      if (_authService.currentUser != null) {
        _startFirestoreSubscriptions();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar FriendsService: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  bool _isFakeFriend(FriendModel f) {
    return f.id.startsWith('friend_clara') ||
        f.id.startsWith('friend_lucas') ||
        f.id.startsWith('friend_mariana') ||
        f.name == 'Clara Silva' ||
        f.name == 'Lucas Santos' ||
        f.name == 'Mariana Costa' ||
        (f.id.startsWith('friend_') && f.rankTitle == 'Aventureiro Nato');
  }

  /// Inicia sincronização em tempo real das amizades e posições no Firestore
  void _startFirestoreSubscriptions() {
    final myUid = _authService.currentUser?.id;
    if (myUid == null) return;

    // 1. Escuta a subcoleção de amigos do usuário atual (amizades mútuas)
    _friendsCollectionSub?.cancel();
    _friendsCollectionSub = FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('friends')
        .snapshots()
        .listen((snapshot) {
      final currentFriendIds = snapshot.docs.map((doc) => doc.id).toSet();

      // Cancela listeners de amigos que foram removidos
      final removedIds = _friendDocSubs.keys
          .where((id) => !currentFriendIds.contains(id))
          .toList();
      for (final id in removedIds) {
        _friendDocSubs[id]?.cancel();
        _friendDocSubs.remove(id);
        _friends.removeWhere((f) => f.id == id);
      }

      // Conecta listener em tempo real para cada amigo
      for (final friendId in currentFriendIds) {
        if (!_friendDocSubs.containsKey(friendId)) {
          _friendDocSubs[friendId] = FirebaseFirestore.instance
              .collection('users')
              .doc(friendId)
              .snapshots()
              .listen((docSnapshot) {
            if (docSnapshot.exists && docSnapshot.data() != null) {
              final data = docSnapshot.data()!;
              final updatedFriend = FriendModel.fromMap(data);

              final index = _friends.indexWhere((f) => f.id == friendId);
              if (index >= 0) {
                _friends[index] = updatedFriend;
              } else {
                _friends.add(updatedFriend);
              }
              _saveFriends();
              notifyListeners();
            }
          }, onError: (e) {
            debugPrint('Erro ao ouvir amigo $friendId: $e');
          });
        }
      }

      if (removedIds.isNotEmpty) {
        _saveFriends();
        notifyListeners();
      }
    }, onError: (e) {
      debugPrint('Erro ao ouvir lista de amigos: $e');
    });

    // 2. Escuta eventos recebidos em tempo real (acenos "Oi", novas amizades, etc.)
    _eventsCollectionSub?.cancel();
    _eventsCollectionSub = FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('incoming_events')
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            _incomingEventsController.add(data);
            // Deleta o evento processado para evitar repetição
            change.doc.reference.delete().catchError((_) {});
          }
        }
      }
    }, onError: (e) {
      debugPrint('Erro ao ouvir incoming_events: $e');
    });

    // 3. Escuta conversas ativas no Firestore para sincronizar badges de mensagens não lidas
    _chatsCollectionSub?.cancel();
    _chatsCollectionSub = FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: myUid)
        .snapshots()
        .listen((snapshot) {
      int total = 0;
      _unreadPerFriend.clear();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final unread = (data['unread_$myUid'] as num?)?.toInt() ?? 0;
        final participants = List<String>.from(data['participants'] ?? []);
        final otherId =
            participants.firstWhere((id) => id != myUid, orElse: () => '');
        if (otherId.isNotEmpty && unread > 0) {
          _unreadPerFriend[otherId] = unread;
          total += unread;
        }
      }
      _unreadMessagesCount = total;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Erro ao ouvir conversas no Firestore: $e');
    });
  }

  void _cancelFirestoreSubscriptions() {
    _friendsCollectionSub?.cancel();
    _friendsCollectionSub = null;
    _eventsCollectionSub?.cancel();
    _eventsCollectionSub = null;
    _chatsCollectionSub?.cancel();
    _chatsCollectionSub = null;
    _unreadPerFriend.clear();
    for (final sub in _friendDocSubs.values) {
      sub.cancel();
    }
    _friendDocSubs.clear();
  }

  /// Salva a lista de amigos localmente no SharedPreferences
  Future<void> _saveFriends() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _friends.map((f) => f.toMap()).toList();
      await prefs.setString(_prefsKeyFriends, json.encode(list));
    } catch (e) {
      debugPrint('Erro ao salvar amigos localmente: $e');
    }
  }

  /// Adiciona um amigo pelo Código de Explorador (6 caracteres ou #EXP-XXXX) com vínculo mútuo no Firestore
  Future<Map<String, dynamic>> addFriendByCode(String inputCode) async {
    final cleanCode = inputCode
        .trim()
        .toUpperCase()
        .replaceAll('#', '')
        .replaceAll('EXP-', '');

    if (cleanCode.isEmpty) {
      return {
        'success': false,
        'message': 'Por favor, digite o código de 6 caracteres do seu amigo.'
      };
    }

    // Não pode adicionar a si mesmo
    final myCode = _authService.currentUser?.friendCode
        .toUpperCase()
        .replaceAll('#', '')
        .replaceAll('EXP-', '');
    if (myCode != null && myCode == cleanCode) {
      return {
        'success': false,
        'message': 'Você não pode adicionar o seu próprio código!'
      };
    }

    // Verifica se já é amigo
    if (_friends.any((f) =>
        f.friendCode.toUpperCase().replaceAll('#', '').replaceAll('EXP-', '') ==
        cleanCode)) {
      return {
        'success': false,
        'message': 'Este explorador já está na sua lista de amigos!'
      };
    }

    final myUser = _authService.currentUser;
    if (myUser == null) {
      return {
        'success': false,
        'message': 'Você precisa estar conectado para adicionar amigos.'
      };
    }

    try {
      // 1. Busca o amigo real no Firebase Firestore (tenta o código de 6 dígitos e também o formato legado #EXP-)
      var query = await FirebaseFirestore.instance
          .collection('users')
          .where('friendCode', isEqualTo: cleanCode)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        query = await FirebaseFirestore.instance
            .collection('users')
            .where('friendCode', isEqualTo: '#EXP-')
            .limit(1)
            .get();
      }

      if (query.docs.isEmpty) {
        query = await FirebaseFirestore.instance
            .collection('users')
            .where('friendCode', isEqualTo: inputCode.trim().toUpperCase())
            .limit(1)
            .get();
      }

      if (query.docs.isEmpty) {
        return {
          'success': false,
          'message': 'Nenhum explorador encontrado com o código $inputCode.'
        };
      }

      final friendDoc = query.docs.first;
      final friendData = friendDoc.data();
      final friendUid = friendDoc.id;

      // 2. Estabelece amizade mútua automática no Firestore usando WriteBatch
      final batch = FirebaseFirestore.instance.batch();

      // Amigo na lista do usuário atual
      final myFriendRef = FirebaseFirestore.instance
          .collection('users')
          .doc(myUser.id)
          .collection('friends')
          .doc(friendUid);
      batch.set(myFriendRef, {
        'friendId': friendUid,
        'addedAt': FieldValue.serverTimestamp(),
      });

      // Usuário atual na lista do amigo (sincronização bidirecional instantânea!)
      final theirFriendRef = FirebaseFirestore.instance
          .collection('users')
          .doc(friendUid)
          .collection('friends')
          .doc(myUser.id);
      batch.set(theirFriendRef, {
        'friendId': myUser.id,
        'addedAt': FieldValue.serverTimestamp(),
      });

      // Notificação em tempo real no aparelho do amigo
      final eventRef = FirebaseFirestore.instance
          .collection('users')
          .doc(friendUid)
          .collection('incoming_events')
          .doc();
      batch.set(eventRef, {
        'type': 'new_friend',
        'senderId': myUser.id,
        'senderName': myUser.name,
        'text': '${myUser.name} adicionou você como amigo! 🤝',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      await batch.commit();

      final newFriend = FriendModel.fromMap(friendData);
      if (!_friends.any((f) => f.id == newFriend.id)) {
        _friends.add(newFriend);
        await _saveFriends();
        notifyListeners();
      }

      return {
        'success': true,
        'message': '${newFriend.name} foi adicionado como seu amigo!',
        'friend': newFriend,
      };
    } catch (e) {
      debugPrint('Erro ao adicionar amigo no Firestore: $e');
      return {
        'success': false,
        'message':
            'Erro ao conectar ao servidor. Verifique a internet e tente novamente.'
      };
    }
  }

  /// Remove um amigo da lista mútua
  Future<void> removeFriend(String friendId) async {
    final myUid = _authService.currentUser?.id;
    if (myUid != null) {
      try {
        final batch = FirebaseFirestore.instance.batch();
        batch.delete(FirebaseFirestore.instance
            .collection('users')
            .doc(myUid)
            .collection('friends')
            .doc(friendId));
        batch.delete(FirebaseFirestore.instance
            .collection('users')
            .doc(friendId)
            .collection('friends')
            .doc(myUid));
        await batch.commit();
      } catch (e) {
        debugPrint('Erro ao remover amigo no Firestore: $e');
      }
    }

    _friendDocSubs[friendId]?.cancel();
    _friendDocSubs.remove(friendId);
    _friends.removeWhere((f) => f.id == friendId);
    await _saveFriends();
    notifyListeners();
  }

  // --- MECANISMO DE "DAR OI" (ACENAR) E CHAT 1x1 ---

  static String getChatId(String userA, String userB) {
    final list = [userA, userB]..sort();
    return '${list[0]}_${list[1]}';
  }

  /// Envia um "Oi" (aceno 👋) em tempo real para o celular do amigo
  Future<bool> sendWave(FriendModel friend) async {
    final myUser = _authService.currentUser;
    if (myUser == null) return false;

    try {
      final batch = FirebaseFirestore.instance.batch();
      final chatId = getChatId(myUser.id, friend.id);

      // 1. Grava no chat dos dois
      final msgRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc();

      final chatMsg = ChatMessage(
        id: msgRef.id,
        senderId: myUser.id,
        senderName: myUser.name,
        receiverId: friend.id,
        text: 'Acenou para você! 👋',
        type: 'wave',
      );
      batch.set(msgRef, chatMsg.toMap());

      // 2. Atualiza metadados da conversa
      final chatDocRef =
          FirebaseFirestore.instance.collection('chats').doc(chatId);
      batch.set(
          chatDocRef,
          {
            'participants': [myUser.id, friend.id],
            'lastMessage': '👋 Acenou para você!',
            'lastTimestamp': DateTime.now().millisecondsSinceEpoch,
            'lastSenderId': myUser.id,
            'unread_${friend.id}': FieldValue.increment(1),
          },
          SetOptions(merge: true));

      // 3. Notificação instantânea no celular do amigo
      final eventRef = FirebaseFirestore.instance
          .collection('users')
          .doc(friend.id)
          .collection('incoming_events')
          .doc();
      batch.set(eventRef, {
        'type': 'wave',
        'senderId': myUser.id,
        'senderName': myUser.name,
        'text': '${myUser.name} acenou para você! 👋',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('Erro ao enviar aceno: $e');
      return false;
    }
  }

  /// Envia uma mensagem de texto no chat 1x1 com o amigo
  Future<bool> sendMessage(String friendId, String text) async {
    final myUser = _authService.currentUser;
    final cleanText = text.trim();
    if (myUser == null || cleanText.isEmpty) return false;

    try {
      final batch = FirebaseFirestore.instance.batch();
      final chatId = getChatId(myUser.id, friendId);

      // 1. Grava a mensagem na subcoleção do chat
      final msgRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc();

      final chatMsg = ChatMessage(
        id: msgRef.id,
        senderId: myUser.id,
        senderName: myUser.name,
        receiverId: friendId,
        text: cleanText,
        type: 'text',
      );
      batch.set(msgRef, chatMsg.toMap());

      // 2. Atualiza resumo do chat
      final chatDocRef =
          FirebaseFirestore.instance.collection('chats').doc(chatId);
      batch.set(
          chatDocRef,
          {
            'participants': [myUser.id, friendId],
            'lastMessage': cleanText,
            'lastTimestamp': DateTime.now().millisecondsSinceEpoch,
            'lastSenderId': myUser.id,
            'unread_$friendId': FieldValue.increment(1),
          },
          SetOptions(merge: true));

      // 3. Notifica o amigo via evento
      final eventRef = FirebaseFirestore.instance
          .collection('users')
          .doc(friendId)
          .collection('incoming_events')
          .doc();
      batch.set(eventRef, {
        'type': 'message',
        'senderId': myUser.id,
        'senderName': myUser.name,
        'text': cleanText,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('Erro ao enviar mensagem: $e');
      return false;
    }
  }

  /// Stream com a lista de conversas ativas no Firestore
  Stream<List<Map<String, dynamic>>> getConversationsStream() {
    final myUid = _authService.currentUser?.id;
    if (myUid == null) return Stream.value([]);

    return FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: myUid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        final data = doc.data();
        data['chatId'] = doc.id;
        return data;
      }).toList();

      list.sort((a, b) {
        final tA = a['lastTimestamp'] as int? ?? 0;
        final tB = b['lastTimestamp'] as int? ?? 0;
        return tB.compareTo(tA);
      });

      return list;
    });
  }

  /// Stream com as mensagens em tempo real do chat 1x1
  Stream<List<ChatMessage>> getMessagesStream(String friendId) {
    final myUid = _authService.currentUser?.id ?? '';
    final chatId = getChatId(myUid, friendId);
    return FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromMap(doc.data(), id: doc.id))
            .toList());
  }

  @override
  void dispose() {
    _authService.removeListener(_onAuthChanged);
    _cancelFirestoreSubscriptions();
    _incomingEventsController.close();
    super.dispose();
  }
}
