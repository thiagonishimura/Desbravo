import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/friend_model.dart';
import '../../services/auth_service.dart';
import '../../services/friends_service.dart';
import '../../services/location_service.dart';
import '../widgets/friend_info_dialog.dart';
import 'chat_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _statusController = TextEditingController();
  bool _isEditingStatus = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthService>(context, listen: false);
    _statusController.text =
        auth.currentUser?.statusMessage ?? 'Explorando o mapa! 🧭';
  }

  @override
  void dispose() {
    _codeController.dispose();
    _statusController.dispose();
    super.dispose();
  }

  void _saveStatusMessage() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.updateStatusMessage(_statusController.text);
    setState(() {
      _isEditingStatus = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mensagem de status atualizada no mapa! 💬✨'),
          backgroundColor: AppColors.surfaceCard,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleAddFriend() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    final friendsService = Provider.of<FriendsService>(context, listen: false);
    final result = await friendsService.addFriendByCode(code);

    if (mounted) {
      final success = result['success'] as bool;
      final message = result['message'] as String;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success ? AppColors.surfaceCard : Colors.redAccent,
          duration: const Duration(seconds: 3),
        ),
      );

      if (success) {
        _codeController.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final friendsService = Provider.of<FriendsService>(context);
    final locationService = Provider.of<LocationService>(context);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        title: const Text(
          'Amigos Exploradores',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. MEU CARTÃO DE EXPLORADOR & CÓDIGO DE CONVITE
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.4),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.2),
                          border:
                              Border.all(color: AppColors.primary, width: 1.5),
                        ),
                        child: const Center(
                          child: Text('🤠', style: TextStyle(fontSize: 24)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'Explorador Anônimo',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? 'Conta Local',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Código de Amigo com botão de copiar
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCardLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.secondary.withOpacity(0.6)),
                        ),
                        child: InkWell(
                          onTap: () {
                            if (user?.friendCode != null) {
                              Clipboard.setData(
                                  ClipboardData(text: user!.friendCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Código ${user.friendCode} copiado para a área de transferência!',
                                  ),
                                  backgroundColor: AppColors.surfaceCard,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                user?.friendCode ?? 'K9X2M4',
                                style: const TextStyle(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.copy_rounded,
                                color: AppColors.secondary,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Divider(color: AppColors.surfaceCardLight, height: 1),
                  const SizedBox(height: 12),

                  // MENSAGEM DE STATUS DO USUÁRIO
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 15, color: AppColors.secondary),
                          SizedBox(width: 6),
                          Text(
                            'Minha Mensagem no Mapa',
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          _isEditingStatus
                              ? Icons.check_circle_rounded
                              : Icons.edit_rounded,
                          color: _isEditingStatus
                              ? AppColors.accentGreen
                              : AppColors.primary,
                          size: 18,
                        ),
                        onPressed: () {
                          if (_isEditingStatus) {
                            _saveStatusMessage();
                          } else {
                            setState(() {
                              _isEditingStatus = true;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  if (_isEditingStatus)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _statusController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Digite o que você está fazendo...',
                              hintStyle:
                                  const TextStyle(color: AppColors.textMuted),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              fillColor: AppColors.surfaceCard,
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: AppColors.primary.withOpacity(0.5)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _saveStatusMessage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Salvar',
                              style:
                                  TextStyle(color: Colors.black, fontSize: 12)),
                        ),
                      ],
                    )
                  else
                    Text(
                      '"${user?.statusMessage ?? 'Explorando o mapa! 🧭'}"',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                  const SizedBox(height: 12),

                  // MODO FANTASMA (Ocultar posição)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Modo Fantasma 👻',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Oculta sua localização em tempo real para amigos',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 44,
                        height: 28,
                        child: FittedBox(
                          child: Switch.adaptive(
                            value: user?.isGhostMode ?? false,
                            activeColor: AppColors.secondary,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (val) => auth.toggleGhostMode(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 2. ADICIONAR AMIGO POR CÓDIGO
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.surfaceCardLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Adicionar Novo Amigo',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Insira o Código de 6 dígitos do seu amigo (ex: K9X2M4)',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeController,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 10,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Ex: K9X2M4',
                            hintStyle: const TextStyle(
                                color: AppColors.textMuted, letterSpacing: 1.5),
                            prefixIcon: const Icon(Icons.qr_code_rounded,
                                color: AppColors.primary),
                            fillColor: AppColors.darkBackground,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _handleAddFriend,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: const Color(0xFF0F172A),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Adicionar',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 3. CABEÇALHO DA LISTA DE AMIGOS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_alt_rounded,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Amigos no Mapa (${friendsService.friends.length})',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${friendsService.onlineFriendsCount} online',
                  style: const TextStyle(
                    color: AppColors.accentGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 4. LISTA DE AMIGOS
            if (friendsService.friends.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Text('🧭', style: TextStyle(fontSize: 36)),
                    SizedBox(height: 8),
                    Text(
                      'Nenhum amigo adicionado ainda',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Compartilhe seu código de explorador ou adicione amigos acima para vê-los no mapa!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: friendsService.friends.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final friend = friendsService.friends[index];

                  // Calcula distância até o usuário
                  final distMeters = const Distance().as(
                    LengthUnit.Meter,
                    locationService.currentLocation,
                    LatLng(friend.latitude, friend.longitude),
                  );

                  return _buildFriendItem(
                    context,
                    friend: friend,
                    distanceMeters: distMeters,
                    onDelete: () => _confirmRemoveFriend(friend),
                  );
                },
              ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendItem(
    BuildContext context, {
    required FriendModel friend,
    required double distanceMeters,
    required VoidCallback onDelete,
  }) {
    final distFormatted = distanceMeters >= 1000
        ? '${(distanceMeters / 1000).toStringAsFixed(1)} km'
        : '${distanceMeters.toStringAsFixed(0)} m';

    Color color;
    switch (friend.avatarColorIndex % 4) {
      case 0:
        color = const Color(0xFF10B981);
        break;
      case 1:
        color = const Color(0xFF8B5CF6);
        break;
      case 2:
        color = const Color(0xFFF59E0B);
        break;
      case 3:
      default:
        color = const Color(0xFF06B6D4);
        break;
    }

    return InkWell(
      onTap: () {
        FriendInfoDialog.show(context, friend, distanceMeters);
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            // Avatar do Amigo
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(0.2),
                    border: Border.all(color: color, width: 1.5),
                  ),
                  child: const Center(
                    child: Text('🤠', style: TextStyle(fontSize: 22)),
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: friend.isOnline
                          ? AppColors.accentGreen
                          : AppColors.textMuted,
                      border:
                          Border.all(color: AppColors.darkBackground, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),

            // Informações
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          friend.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Nvl ${friend.level}',
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Mensagem de Status
                  Text(
                    '"${friend.statusMessage}"',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.near_me_rounded,
                          size: 12, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'A $distFormatted • ${friend.friendCode}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Ações: Chat 1x1 / Ver Detalhes / Remover
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.chat_rounded,
                      color: AppColors.primary, size: 18),
                  tooltip: 'Conversar',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => ChatScreen(friend: friend)),
                    );
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.info_outline_rounded,
                      color: AppColors.secondary, size: 18),
                  tooltip: 'Ver Detalhes',
                  onPressed: () {
                    FriendInfoDialog.show(context, friend, distanceMeters);
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted, size: 16),
                  tooltip: 'Remover amigo',
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveFriend(FriendModel friend) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkBackground,
        title:
            const Text('Remover Amigo?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Deseja remover ${friend.name} da sua lista de amigos?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Provider.of<FriendsService>(context, listen: false)
                  .removeFriend(friend.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Remover', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
