import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_stats.dart';
import '../../services/exploration_service.dart';

class HudTopBar extends StatelessWidget {
  final UserStats stats;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenPois;
  final VoidCallback onOpenFriends;
  final VoidCallback onOpenMessages;
  final int onlineFriendsCount;
  final int unreadMessagesCount;

  const HudTopBar({
    super.key,
    required this.stats,
    required this.onOpenMenu,
    required this.onOpenStats,
    required this.onOpenPois,
    required this.onOpenFriends,
    required this.onOpenMessages,
    this.onlineFriendsCount = 0,
    this.unreadMessagesCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final areaFormatted = stats.totalAreaM2 >= 1000000
        ? '${(stats.totalAreaM2 / 1000000).toStringAsFixed(2)} km²'
        : '${stats.totalAreaM2.toStringAsFixed(0)} m²';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Card Superior de Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.darkBackground.withOpacity(0.92),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.35),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // LINHA 1: Perfil do Explorador, Rank, Nível e Atalho de Mensagens
                  Row(
                    children: [
                      // Botão do Menu Principal
                      Tooltip(
                        message: 'Menu Principal',
                        child: InkWell(
                          onTap: onOpenMenu,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.surfaceCardLight.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.menu_rounded,
                                color: AppColors.primary, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Badge de Nível
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF0284C7)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Nvl ${stats.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Título do Rank e XP (EXPANDIDO: espaço total sem compressão vertical)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              stats.rankTitle,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${stats.totalXp} XP • Próx: ${stats.xpToNextLevel} XP',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Botão de Mensagens (Chat Rápido) com Badge de Não Lidas
                      Tooltip(
                        message: 'Mensagens dos Amigos',
                        child: InkWell(
                          onTap: onOpenMessages,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.surfaceCardLight.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Icon(Icons.chat_bubble_rounded,
                                    color: AppColors.secondary, size: 20),
                                if (unreadMessagesCount > 0)
                                  Positioned(
                                    right: -6,
                                    top: -6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.red.withOpacity(0.6),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        unreadMessagesCount > 9
                                            ? '9+'
                                            : '$unreadMessagesCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Barra de XP
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: stats.levelProgress,
                      backgroundColor: AppColors.surfaceCardLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.secondary),
                      minHeight: 4,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // LINHA 2: Métricas de Exploração (Esquerda) + Acessos Rápidos (Direita)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Métricas: Área e Distância
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.visibility_rounded,
                                color: AppColors.primary, size: 13),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                areaFormatted,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.directions_walk_rounded,
                                color: AppColors.accentGreen, size: 13),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                '${(stats.totalDistanceMeters / 1000).toStringAsFixed(2)} km',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Botões Rápidos: Locais, Amigos e Conquistas
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildTopIconBtn(
                            icon: Icons.account_balance_rounded,
                            color: AppColors.secondary,
                            tooltip: 'Pontos Históricos',
                            badgeCount: stats.totalPoisUnlocked,
                            badgeColor: AppColors.accentGreen,
                            onTap: onOpenPois,
                          ),
                          const SizedBox(width: 6),
                          _buildTopIconBtn(
                            icon: Icons.people_alt_rounded,
                            color: AppColors.primary,
                            tooltip: 'Amigos no Mapa',
                            badgeCount: onlineFriendsCount,
                            badgeColor: AppColors.accentGreen,
                            onTap: onOpenFriends,
                          ),
                          const SizedBox(width: 6),
                          _buildTopIconBtn(
                            icon: Icons.emoji_events_rounded,
                            color: AppColors.secondary,
                            tooltip: 'Conquistas & Estatísticas',
                            onTap: onOpenStats,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopIconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
    int badgeCount = 0,
    Color badgeColor = AppColors.accentGreen,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.surfaceCardLight.withOpacity(0.4),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 18),
              if (badgeCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Center(
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MapControlsOverlay extends StatelessWidget {
  final MapRenderMode currentMode;
  final ValueChanged<MapRenderMode> onModeChanged;
  final VoidCallback onRecenter;
  final VoidCallback onToggleSimulation;
  final bool isSimulating;
  final bool isAutoWalking;
  final VoidCallback onToggleAutoWalk;
  final Function(double angle) onSimulateDirection;

  const MapControlsOverlay({
    super.key,
    required this.currentMode,
    required this.onModeChanged,
    required this.onRecenter,
    required this.onToggleSimulation,
    required this.isSimulating,
    required this.isAutoWalking,
    required this.onToggleAutoWalk,
    required this.onSimulateDirection,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 24,
      right: 16,
      left: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Seletor de Modo: Névoa vs Calor vs Limpo
          Container(
            decoration: BoxDecoration(
              color: AppColors.darkBackground.withOpacity(0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildModeButton(
                  title: 'Névoa 🌫️',
                  isSelected: currentMode == MapRenderMode.fogOfWar,
                  onTap: () => onModeChanged(MapRenderMode.fogOfWar),
                ),
                _buildModeButton(
                  title: 'Calor 🔥',
                  isSelected: currentMode == MapRenderMode.heatmap,
                  onTap: () => onModeChanged(MapRenderMode.heatmap),
                ),
                _buildModeButton(
                  title: 'Limpo 🗺️',
                  isSelected: currentMode == MapRenderMode.clean,
                  onTap: () => onModeChanged(MapRenderMode.clean),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Botões de Ação Lateral
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Painel de Simulação (Joystick / Auto-walk para testes)
              if (isSimulating)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.darkBackground.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: AppColors.secondary.withOpacity(0.5)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Simulador',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildJoyButton(
                              Icons.arrow_upward, () => onSimulateDirection(0)),
                        ],
                      ),
                      Row(
                        children: [
                          _buildJoyButton(
                              Icons.arrow_back, () => onSimulateDirection(270)),
                          const SizedBox(width: 24),
                          _buildJoyButton(Icons.arrow_forward,
                              () => onSimulateDirection(90)),
                        ],
                      ),
                      Row(
                        children: [
                          _buildJoyButton(Icons.arrow_downward,
                              () => onSimulateDirection(180)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        onPressed: onToggleAutoWalk,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isAutoWalking
                              ? Colors.redAccent
                              : AppColors.secondary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          isAutoWalking ? 'Parar' : 'Auto-Walk',
                          style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                )
              else
                const SizedBox.shrink(),

              // Botões da Direita (Centralizar GPS e Ativar Simulação)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FloatingActionButton.small(
                    heroTag: 'fab_sim',
                    onPressed: onToggleSimulation,
                    backgroundColor: isSimulating
                        ? AppColors.secondary
                        : AppColors.surfaceCard,
                    tooltip: 'Simulador de Teste',
                    child: Icon(
                      Icons.directions_run_rounded,
                      color: isSimulating ? Colors.black : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'fab_center',
                    onPressed: onRecenter,
                    backgroundColor: AppColors.primary,
                    tooltip: 'Centralizar no Usuário',
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          title,
          style: TextStyle(
            color:
                isSelected ? const Color(0xFF0F172A) : AppColors.textSecondary,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildJoyButton(IconData icon, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surfaceCardLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }
}
