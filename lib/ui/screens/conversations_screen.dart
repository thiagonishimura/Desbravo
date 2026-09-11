import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/friend_model.dart';
import '../../services/auth_service.dart';
import '../../services/friends_service.dart';
import 'chat_screen.dart';
import 'friends_screen.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTimestamp(int timestamp) {
    if (timestamp <= 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0 && date.day == now.day) {
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } else if (diff.inDays <= 1 && date.day == now.day - 1) {
      return 'Ontem';
    } else if (diff.inDays < 7) {
      const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
      final idx = (date.weekday - 1).clamp(0, 6);
      return weekdays[idx];
    } else {
      final d = date.day.toString().padLeft(2, '0');
      final m = date.month.toString().padLeft(2, '0');
      return '$d/$m';
    }
  }

  Color _getAvatarColor(int index) {
    switch (index % 4) {
      case 0:
        return const Color(0xFF38BDF8); // Azul
      case 1:
        return const Color(0xFF10B981); // Esmeralda
      case 2:
        return const Color(0xFFA855F7); // Roxo
      case 3:
      default:
        return const Color(0xFFF97316); // Laranja
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final friendsService = Provider.of<FriendsService>(context);
    final myUid = auth.currentUser?.id ?? '';
    final friendsList = friendsService.friends;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Conversas',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Amigos e Código',
            icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsScreen()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: friendsService.getConversationsStream(),
        builder: (context, snapshot) {
          final chatDocs = snapshot.data ?? [];
          final Map<String, Map<String, dynamic>> chatsByFriendId = {};

          for (final doc in chatDocs) {
            final participants = List<String>.from(doc['participants'] ?? []);
            final friendId = participants.firstWhere(
              (id) => id != myUid,
              orElse: () => '',
            );
            if (friendId.isNotEmpty) {
              chatsByFriendId[friendId] = doc;
            }
          }

          // Monta a lista unificada de conversas com todos os amigos
          final List<_ConversationItem> conversationItems = [];
          final Set<String> processedFriendIds = {};

          for (final friend in friendsList) {
            processedFriendIds.add(friend.id);
            final chatData = chatsByFriendId[friend.id];
            final lastMessage = chatData?['lastMessage'] as String? ??
                (friend.statusMessage.isNotEmpty
                    ? '"${friend.statusMessage}"'
                    : 'Toque para conversar...');
            final lastTimestamp =
                (chatData?['lastTimestamp'] as num?)?.toInt() ?? 0;
            final unreadCount =
                (chatData?['unread_$myUid'] as num?)?.toInt() ??
                    friendsService.getUnreadCount(friend.id);

            conversationItems.add(_ConversationItem(
              friend: friend,
              lastMessage: lastMessage,
              lastTimestamp: lastTimestamp,
              unreadCount: unreadCount,
              hasChatHistory: chatData != null,
            ));
          }

          // Se houver algum chat de alguém que não está ainda na lista de amigos local
          for (final entry in chatsByFriendId.entries) {
            if (!processedFriendIds.contains(entry.key)) {
              final chatData = entry.value;
              final friendId = entry.key;
              final lastMessage = chatData['lastMessage'] as String? ?? '';
              final lastTimestamp =
                  (chatData['lastTimestamp'] as num?)?.toInt() ?? 0;
              final unreadCount =
                  (chatData['unread_$myUid'] as num?)?.toInt() ??
                      friendsService.getUnreadCount(friendId);

              final fallbackFriend = FriendModel(
                id: friendId,
                friendCode: '',
                name: (chatData['lastSenderId'] == friendId
                        ? chatData['senderName']
                        : null) ??
                    'Explorador',
                latitude: 0,
                longitude: 0,
              );

              conversationItems.add(_ConversationItem(
                friend: fallbackFriend,
                lastMessage: lastMessage,
                lastTimestamp: lastTimestamp,
                unreadCount: unreadCount,
                hasChatHistory: true,
              ));
            }
          }

          // Ordena: mensagens não lidas primeiro, depois timestamp mais recente, depois nome
          conversationItems.sort((a, b) {
            if (a.unreadCount > 0 && b.unreadCount == 0) return -1;
            if (b.unreadCount > 0 && a.unreadCount == 0) return 1;
            if (a.lastTimestamp != b.lastTimestamp) {
              return b.lastTimestamp.compareTo(a.lastTimestamp);
            }
            return a.friend.name.toLowerCase().compareTo(b.friend.name.toLowerCase());
          });

          // Filtro de busca
          final filteredItems = _searchQuery.isEmpty
              ? conversationItems
              : conversationItems.where((item) {
                  return item.friend.name
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      item.lastMessage
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                }).toList();

          return Column(
            children: [
              // Barra de busca
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Buscar conversa ou amigo...',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, color: AppColors.textMuted, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceCard,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.surfaceCardLight.withOpacity(0.5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.surfaceCardLight.withOpacity(0.5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),

              // Lista de conversas
              Expanded(
                child: filteredItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.chat_bubble_outline_rounded,
                                      size: 36, color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Nenhum resultado para "$_searchQuery"'
                                    : 'Nenhuma conversa ainda',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Tente buscar com outro nome.'
                                    : 'Adicione amigos exploradores pelo código #EXP-XXXX para trocar mensagens e compartilhar descobertas!',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              if (_searchQuery.isEmpty) ...[
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => const FriendsScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.person_add_rounded, size: 18),
                                  label: const Text('Adicionar Amigos'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: const Color(0xFF0F172A),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 12),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: filteredItems.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          final hasUnread = item.unreadCount > 0;
                          final avatarColor = _getAvatarColor(item.friend.avatarColorIndex);

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                friendsService.markChatAsRead(item.friend.id);
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(friend: item.friend),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: hasUnread
                                      ? AppColors.primary.withOpacity(0.08)
                                      : AppColors.surfaceCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: hasUnread
                                        ? AppColors.primary.withOpacity(0.35)
                                        : AppColors.surfaceCardLight.withOpacity(0.5),
                                    width: hasUnread ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // Avatar com status online
                                    Stack(
                                      children: [
                                        CircleAvatar(
                                          radius: 26,
                                          backgroundColor: avatarColor.withOpacity(0.2),
                                          child: Text(
                                            item.friend.name.isNotEmpty
                                                ? item.friend.name.substring(0, 1).toUpperCase()
                                                : '🤠',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: avatarColor,
                                            ),
                                          ),
                                        ),
                                        if (item.friend.isOnline)
                                          Positioned(
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              width: 13,
                                              height: 13,
                                              decoration: BoxDecoration(
                                                color: AppColors.accentGreen,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: AppColors.surfaceCard,
                                                  width: 2.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),

                                    // Nome e última mensagem
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.friend.name,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: hasUnread
                                                        ? FontWeight.bold
                                                        : FontWeight.w600,
                                                    fontSize: 15,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (item.lastTimestamp > 0)
                                                Text(
                                                  _formatTimestamp(item.lastTimestamp),
                                                  style: TextStyle(
                                                    color: hasUnread
                                                        ? AppColors.primary
                                                        : AppColors.textMuted,
                                                    fontSize: 11,
                                                    fontWeight: hasUnread
                                                        ? FontWeight.bold
                                                        : FontWeight.normal,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.lastMessage,
                                                  style: TextStyle(
                                                    color: hasUnread
                                                        ? Colors.white
                                                        : AppColors.textSecondary,
                                                    fontSize: 13,
                                                    fontWeight: hasUnread
                                                        ? FontWeight.w500
                                                        : FontWeight.normal,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (hasUnread) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  constraints: const BoxConstraints(
                                                    minWidth: 20,
                                                    minHeight: 20,
                                                  ),
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.redAccent,
                                                    borderRadius: BorderRadius.circular(12),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.redAccent.withOpacity(0.4),
                                                        blurRadius: 6,
                                                        offset: const Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      item.unreadCount > 99
                                                          ? '99+'
                                                          : '${item.unreadCount}',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConversationItem {
  final FriendModel friend;
  final String lastMessage;
  final int lastTimestamp;
  final int unreadCount;
  final bool hasChatHistory;

  _ConversationItem({
    required this.friend,
    required this.lastMessage,
    required this.lastTimestamp,
    required this.unreadCount,
    required this.hasChatHistory,
  });
}

