import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/user_stats.dart';
import '../../services/auth_service.dart';
import '../../services/friends_service.dart';
import '../../services/theme_service.dart';
import '../screens/friends_screen.dart';
import '../screens/login_screen.dart';
import '../screens/stats_screen.dart';
import '../screens/tourist_spots_screen.dart';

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

    return Drawer(
      backgroundColor: AppColors.darkBackground,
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
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: AppColors.primary.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withOpacity(0.25),
                                border: Border.all(
                                    color: AppColors.primary, width: 2),
                              ),
                              child: const Center(
                                child:
                                    Text('🤠', style: TextStyle(fontSize: 26)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user?.name ?? 'Explorador',
                                    style: const TextStyle(
                                      color: Colors.white,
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
                                  Text(
                                    user?.email ?? '',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (user?.phone.isNotEmpty ?? false)
                                    Text(
                                      user!.phone,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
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
                              color: AppColors.surfaceCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppColors.primary.withOpacity(0.3)),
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
                                const Row(
                                  children: [
                                    Text('Copiar',
                                        style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11)),
                                    SizedBox(width: 4),
                                    Icon(Icons.copy_rounded,
                                        color: AppColors.textSecondary,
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
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${widget.stats.totalXp} XP',
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: widget.stats.levelProgress,
                            backgroundColor: AppColors.surfaceCardLight,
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
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.secondary.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.chat_bubble_rounded,
                                color: AppColors.secondary, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Minha Mensagem no Mapa',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Esta frase aparece em um balão quando os amigos clicam no seu boneco:',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 11),
                        ),
                        const SizedBox(height: 12),

                        // CAMPO DE TEXTO DA MENSAGEM
                        TextField(
                          controller: _statusController,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          maxLines: 2,
                          maxLength: 60,
                          decoration: InputDecoration(
                            hintText: 'Digite o que você está fazendo...',
                            hintStyle:
                                const TextStyle(color: AppColors.textMuted),
                            fillColor: AppColors.darkBackground,
                            filled: true,
                            counterStyle: const TextStyle(
                                color: AppColors.textMuted, fontSize: 10),
                            contentPadding: const EdgeInsets.all(12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),

                        // SUGESTÕES RÁPIDAS
                        const Text(
                          'Sugestões rápidas:',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11),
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
                                  color: AppColors.darkBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: AppColors.surfaceCardLight),
                                ),
                                child: Text(
                                  msg,
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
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
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.surfaceCardLight),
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
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                themeService.isDarkMode
                                    ? 'Visual noturno ativado'
                                    : 'Visual diurno ativado',
                                style: const TextStyle(
                                    color: AppColors.textMuted, fontSize: 11),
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
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.surfaceCardLight),
                    ),
                    child: Row(
                      children: [
                        const Text('👻', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Modo Fantasma',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Ocultar minha posição no mapa',
                                style: TextStyle(
                                    color: AppColors.textMuted, fontSize: 11),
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
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const FriendsScreen()),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.account_balance_rounded,
                    title: 'Pontos Históricos',
                    subtitle: 'Desbloqueie marcos culturais reais',
                    color: AppColors.secondary,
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
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceCardLight),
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
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: AppColors.textMuted, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}
