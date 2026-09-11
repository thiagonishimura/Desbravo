import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_message.dart';
import '../../models/friend_model.dart';
import '../../services/auth_service.dart';
import '../../services/friends_service.dart';

class ChatScreen extends StatefulWidget {
  final FriendModel friend;

  const ChatScreen({super.key, required this.friend});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<FriendsService>(context, listen: false)
            .markChatAsRead(widget.friend.id);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _textController.clear();

    final friendsService = Provider.of<FriendsService>(context, listen: false);
    await friendsService.sendMessage(widget.friend.id, text);

    if (mounted) {
      setState(() => _isSending = false);
    }
  }

  void _sendWave() async {
    final friendsService = Provider.of<FriendsService>(context, listen: false);
    final success = await friendsService.sendWave(widget.friend);

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Você acenou para ${widget.friend.name}! 👋'),
          backgroundColor: AppColors.surfaceCard,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Color _getFriendColor() {
    switch (widget.friend.avatarColorIndex % 4) {
      case 0:
        return const Color(0xFF10B981);
      case 1:
        return const Color(0xFF8B5CF6);
      case 2:
        return const Color(0xFFF59E0B);
      case 3:
      default:
        return const Color(0xFF06B6D4);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final friendsService = Provider.of<FriendsService>(context);
    final myUid = auth.currentUser?.id ?? '';
    final friendColor = _getFriendColor();

    // Obtém o amigo atualizado da lista caso tenha mudado
    final currentFriend = friendsService.friends.firstWhere(
      (f) => f.id == widget.friend.id,
      orElse: () => widget.friend,
    );

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: friendColor.withOpacity(0.25),
                    border: Border.all(color: friendColor, width: 1.5),
                  ),
                  child: const Center(
                    child: Text('🤠', style: TextStyle(fontSize: 18)),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: currentFriend.isOnline
                          ? AppColors.accentGreen
                          : AppColors.textMuted,
                      border: Border.all(
                          color: AppColors.darkBackground, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentFriend.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    currentFriend.isOnline
                        ? 'Online agora'
                        : 'Visto recentemente',
                    style: TextStyle(
                      color: currentFriend.isOnline
                          ? AppColors.accentGreen
                          : AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Acenar 👋',
            icon: const Icon(Icons.waving_hand_rounded,
                color: AppColors.secondary, size: 22),
            onPressed: _sendWave,
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner sutil com a mensagem de status do amigo
          if (currentFriend.statusMessage.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard.withOpacity(0.6),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.surfaceCardLight.withOpacity(0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded,
                      size: 13, color: AppColors.secondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Status: "${currentFriend.statusMessage}"',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          // LISTA DE MENSAGENS EM TEMPO REAL
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: friendsService.getMessagesStream(widget.friend.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('💬', style: TextStyle(fontSize: 42)),
                        const SizedBox(height: 12),
                        Text(
                          'Inicie uma conversa com ${widget.friend.name}!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Vocês podem trocar mensagens e acenos em tempo real.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _sendWave,
                          icon: const Icon(Icons.waving_hand_rounded, size: 16),
                          label: const Text('Dar um Oi 👋'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == myUid;
                    return _buildMessageBubble(msg, isMe);
                  },
                );
              },
            ),
          ),

          // BARRA DE DIGITAÇÃO INFERIOR
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isMe) {
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);

    // Mensagem especial de Aceno ("Oi")
    if (msg.isWave) {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.secondary.withOpacity(0.7),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withOpacity(0.15),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('👋', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    isMe ? 'Você acenou!' : '${msg.senderName} acenou!',
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    timeStr,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Mensagem de texto normal
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF0284C7) : AppColors.surfaceCard,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          border: Border.all(
            color: isMe
                ? AppColors.primary.withOpacity(0.4)
                : AppColors.surfaceCardLight,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: isMe
                    ? Colors.white.withOpacity(0.7)
                    : AppColors.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(
          top: BorderSide(color: AppColors.surfaceCardLight.withOpacity(0.5)),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Botão rápido de acenar
            IconButton(
              onPressed: _sendWave,
              tooltip: 'Dar Oi / Acenar 👋',
              icon: const Icon(Icons.waving_hand_rounded,
                  color: AppColors.secondary, size: 22),
            ),
            // Campo de digitação
            Expanded(
              child: TextField(
                controller: _textController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Escreva uma mensagem...',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  fillColor: AppColors.darkBackground,
                  filled: true,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            // Botão Enviar
            Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
              ),
              child: IconButton(
                onPressed: _isSending ? null : _sendMessage,
                icon: const Icon(Icons.send_rounded,
                    color: Color(0xFF0F172A), size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

