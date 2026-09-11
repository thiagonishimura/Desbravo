import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/user_stats.dart';
import '../../services/auth_service.dart';
import '../../services/exploration_service.dart';
import '../../services/friends_service.dart';
import '../../services/theme_service.dart';
import '../screens/friends_screen.dart';
import '../screens/discovery_gallery_screen.dart';
import '../screens/login_screen.dart';
import '../screens/stats_screen.dart';
import '../screens/tourist_spots_screen.dart';
import 'avatar_marker.dart';

class ExplorerMenuDrawer extends StatefulWidget {
  final UserStats stats;

  const ExplorerMenuDrawer({super.key, required this.stats});

  @override
  State<ExplorerMenuDrawer> createState() => _ExplorerMenuDrawerState();
}

class _ExplorerMenuDrawerState extends State<ExplorerMenuDrawer> {
  final TextEditingController _statusController = TextEditingController();
  bool _isSavingStatus = false;

  final List<String> _quickMessages = [
    'Explorando o mapa! 🧭',
    'Tomando um café ☕',
    'Caminhando pela cidade 🚶‍♂️',
    'Descobrindo novos lugares! 🏛️',
    'Tomando um açaí gelado! 🍧',
    'Em busca de aventuras! 🚀',
  ];

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthService>(context, listen: false);
    _statusController.text =
        auth.currentUser?.statusMessage ?? 'Explorando o mapa! 🧭';
  }

  @override
  void dispose() {
    _statusController.dispose();
    super.dispose();
  }

  void _saveStatus() async {
    setState(() => _isSavingStatus = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.updateStatusMessage(_statusController.text);
    setState(() => _isSavingStatus = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mensagem no mapa atualizada com sucesso! 💬✨'),
          backgroundColor: AppColors.surfaceCard,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showAvatarCustomizationDialog(BuildContext context, AuthService auth) {
    final user = auth.currentUser;
    int selectedColor = user?.avatarColorIndex ?? 0;
    String selectedEmoji = user?.avatarEmoji ?? '🤠';

    final availableEmojis = ['🤠', '🧢', '🪖', '👑', '🥷', '🦊', '🦁', '🧭'];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final previewPrimary = AvatarMarker.getPrimaryColor(selectedColor);
            final isDark = Provider.of<ThemeService>(context, listen: false).isDarkMode;

            return AlertDialog(
              backgroundColor: isDark ? AppColors.surfaceCard : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Text('🎨', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Text(
                    'Personalizar Avatar',
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pré-visualização do Avatar
                    Center(
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: previewPrimary.withOpacity(0.2),
                          border: Border.all(color: previewPrimary, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: previewPrimary.withOpacity(0.35),
                              blurRadius: 14,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            selectedEmoji,
                            style: const TextStyle(fontSize: 38),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Seleção de Cor
                    Text(
                      'Cor do Uniforme & Radar:',
                      style: TextStyle(
                        color: isDark ? AppColors.textPrimary : const Color(0xFF0F172A),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) {
                        final color = AvatarMarker.getPrimaryColor(index);
                        final isSelected = selectedColor == index;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedColor = index;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: isSelected ? 3 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withOpacity(0.7),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, color: Colors.white, size: 20)
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 20),

                    // Seleção de Emoji / Estilo
                    Text(
                      'Estilo do Explorador:',
                      style: TextStyle(
                        color: isDark ? AppColors.textPrimary : const Color(0xFF0F172A),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableEmojis.map((emoji) {
                        final isSelected = selectedEmoji == emoji;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedEmoji = emoji;
                            });
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? previewPrimary.withOpacity(0.25)
                                  : (isDark ? AppColors.surfaceCardLight : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? previewPrimary : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(emoji, style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(color: isDark ? AppColors.textMuted : const Color(0xFF64748B)),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await auth.updateAvatar(
                      colorIndex: selectedColor,
                      emoji: selectedEmoji,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: previewPrimary,
                          behavior: SnackBarBehavior.floating,
                          content: const Text('Avatar atualizado com sucesso! ✨'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: previewPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Salvar Avatar',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmLogout(BuildContext context, AuthService auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.surfaceCardLight),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text(
              'Sair da Conta?',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          'Deseja realmente sair? Você precisará entrar novamente para acessar seu perfil e progresso.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop(); // Fecha dialog
              Navigator.of(context).pop(); // Fecha drawer
              final exploration =
                  Provider.of<ExplorationService>(context, listen: false);
              exploration.clearInMemory();
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Sair',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final friendsService = Provider.of<FriendsService>(context);
    final themeService = Provider.of<ThemeService>(context);
    final user = auth.currentUser;
    final isDark = themeService.isDarkMode;
    final avatarColor =
        AvatarMarker.getPrimaryColor(user?.avatarColorIndex ?? 0);

    return Drawer(
      backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // ÁREA DE ROLAGEM COM AS OPÇÕES E PERFIL
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 18.0, vertical: 12.0),
                children: [
                  // CABEÇALHO DO PERFIL DO EXPLORADOR
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                            : [const Color(0xFFF1F5F9), const Color(0xFFE2E8F0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: avatarColor.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // ÍCONE DO AVATAR CLICÁVEL PARA EDIÇÃO
                            GestureDetector(
                              onTap: () => _showAvatarCustomizationDialog(
                                  context, auth),
                              child: Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: avatarColor.withOpacity(0.2),
                                      border: Border.all(
                                        color: avatarColor,
                                        width: 2.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: avatarColor.withOpacity(0.3),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        user?.avatarEmoji ?? '🤠',
                                        style: const TextStyle(fontSize: 28),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: avatarColor,
                                    ),
                                    child: const Icon(
                                      Icons.edit,
                                      size: 10,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user?.name ?? 'Explorador',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    widget.stats.rankTitle,
                                    style: const TextStyle(
                                      color: AppColors.secondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  // BOTÃO RÁPIDO PARA EDITAR AVATAR
                                  InkWell(
                                    onTap: () => _showAvatarCustomizationDialog(
                                        context, auth),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: avatarColor.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: avatarColor.withOpacity(0.4),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.palette_outlined,
                                              size: 11,
                                              color: AppColors.secondary),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Personalizar',
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF0F172A),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // CÓDIGO DE AMIGO COM BOTÃO DE COPIAR
                        InkWell(
                          onTap: () {
                            if (user?.friendCode != null) {
                              Clipboard.setData(
                                  ClipboardData(text: user!.friendCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Código ${user.friendCode} copiado!'),
                                  backgroundColor: AppColors.surfaceCard,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceCard : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: isDark
                                      ? AppColors.primary.withOpacity(0.3)
                                      : const Color(0xFFCBD5E1)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.tag_rounded,
                                        color: AppColors.primary, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      user?.friendCode ?? 'K9X2M4',
                                      style: const TextStyle(
                                        color: AppColors.secondary,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'monospace',
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text('Copiar',
                                        style: TextStyle(
                                            color: isDark
                                                ? AppColors.textSecondary
                                                : const Color(0xFF64748B),
                                            fontSize: 11)),
                                    const SizedBox(width: 4),
                                    Icon(Icons.copy_rounded,
                                        color: isDark
                                            ? AppColors.textSecondary
                                            : const Color(0xFF64748B),
                                        size: 13),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // PROGRESSO DE XP
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Nível ${widget.stats.level}',
                              style: TextStyle(
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${widget.stats.totalXp} XP',
                              style: TextStyle(
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : const Color(0xFF64748B),
                                  fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: widget.stats.levelProgress,
                            backgroundColor: isDark
                                ? AppColors.surfaceCardLight
                                : const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.secondary),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // SEÇÃO: MINHA MENSAGEM NO MAPA PARA OS AMIGOS
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceCard
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: isDark
                              ? AppColors.secondary.withOpacity(0.4)
                              : AppColors.secondary.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.chat_bubble_rounded,
                                color: AppColors.secondary, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Minha Mensagem no Mapa',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Esta frase aparece em um balão quando os amigos clicam no seu boneco:',
                          style: TextStyle(
                              color: isDark
                                  ? AppColors.textMuted
                                  : const Color(0xFF64748B),
                              fontSize: 11),
                        ),
                        const SizedBox(height: 12),

                        // CAMPO DE TEXTO DA MENSAGEM
                        TextField(
                          controller: _statusController,
                          style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                              fontSize: 13),
                          maxLines: 2,
                          maxLength: 60,
                          decoration: InputDecoration(
                            hintText: 'Digite o que você está fazendo...',
                            hintStyle: TextStyle(
                                color: isDark
                                    ? AppColors.textMuted
                                    : const Color(0xFF94A3B8)),
                            fillColor: isDark
                                ? AppColors.darkBackground
                                : Colors.white,
                            filled: true,
                            counterStyle: TextStyle(
                                color: isDark
                                    ? AppColors.textMuted
                                    : const Color(0xFF94A3B8),
                                fontSize: 10),
                            contentPadding: const EdgeInsets.all(12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                  color: isDark
                                      ? Colors.transparent
                                      : const Color(0xFFCBD5E1)),
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),

                        // SUGESTÕES RÁPIDAS
                        Text(
                          'Sugestões rápidas:',
                          style: TextStyle(
                              color: isDark
                                  ? AppColors.textSecondary
                                  : const Color(0xFF475569),
                              fontSize: 11),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _quickMessages.map((msg) {
                            return InkWell(
                              onTap: () {
                                _statusController.text = msg;
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkBackground
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: isDark
                                          ? AppColors.surfaceCardLight
                                          : const Color(0xFFCBD5E1)),
                                ),
                                child: Text(
                                  msg,
                                  style: TextStyle(
                                      color: isDark
                                          ? AppColors.textSecondary
                                          : const Color(0xFF475569),
                                      fontSize: 11),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 12),

                        // BOTÃO SALVAR MENSAGEM
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isSavingStatus ? null : _saveStatus,
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: Text(
                              _isSavingStatus
                                  ? 'Salvando...'
                                  : 'Publicar Frase no Mapa',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // TEMA ESCURO / CLARO
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceCard
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isDark
                              ? AppColors.surfaceCardLight
                              : const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          themeService.isDarkMode
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: themeService.isDarkMode
                              ? AppColors.primary
                              : AppColors.secondary,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                themeService.isDarkMode
                                    ? 'Tema Escuro'
                                    : 'Tema Claro',
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                themeService.isDarkMode
                                    ? 'Visual noturno ativado'
                                    : 'Visual diurno ativado',
                                style: TextStyle(
                                    color: isDark
                                        ? AppColors.textMuted
                                        : const Color(0xFF64748B),
                                    fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 44,
                          height: 28,
                          child: FittedBox(
                            child: Switch.adaptive(
                              value: themeService.isDarkMode,
                              activeColor: AppColors.secondary,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              onChanged: (val) => themeService.toggleTheme(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // MODO FANTASMA
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceCard
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isDark
                              ? AppColors.surfaceCardLight
                              : const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Text('👻', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Modo Fantasma',
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Ocultar minha posição no mapa',
                                style: TextStyle(
                                    color: isDark
                                        ? AppColors.textMuted
                                        : const Color(0xFF64748B),
                                    fontSize: 11),
                              ),
                            ],
                          ),
                        ),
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
                  ),

                  const SizedBox(height: 18),

                  // ATALHOS RÁPIDOS DO MENU
                  _buildMenuItem(
                    icon: Icons.people_alt_rounded,
                    title: 'Amigos Exploradores',
                    subtitle:
                        '${friendsService.friends.length} amigos • ${friendsService.onlineFriendsCount} online',
                    color: AppColors.primary,
                    isDark: isDark,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const FriendsScreen()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.photo_library_rounded,
                    title: 'Meu Diário de Descobertas',
                    subtitle: 'Fotos marcadas e memórias de locais',
                    color: Colors.pinkAccent,
                    isDark: isDark,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const DiscoveryGalleryScreen()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.account_balance_rounded,
                    title: 'Pontos Históricos',
                    subtitle: 'Desbloqueie marcos culturais reais',
                    color: AppColors.secondary,
                    isDark: isDark,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const TouristSpotsScreen()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.emoji_events_rounded,
                    title: 'Conquistas & Estatísticas',
                    subtitle: 'Histórico de caminhada e medalhas',
                    color: AppColors.accentGreen,
                    isDark: isDark,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const StatsScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),

            // RODAPÉ: BOTÃO SAIR DA CONTA
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmLogout(context, auth),
                  icon: const Icon(Icons.logout_rounded,
                      color: Colors.redAccent, size: 18),
                  label: const Text(
                    'Sair da Conta',
                    style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isDark = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceCard : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: isDark
                    ? AppColors.surfaceCardLight
                    : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                          color: isDark
                              ? AppColors.textSecondary
                              : const Color(0xFF64748B),
                          fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  color: isDark
                      ? AppColors.textMuted
                      : const Color(0xFF94A3B8),
                  size: 14),
            ],
          ),
        ),
      ),
    );
  }
}
