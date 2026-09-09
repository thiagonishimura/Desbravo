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
  final int onlineFriendsCount;

  const HudTopBar({
    super.key,
    required this.stats,
    required this.onOpenMenu,
    required this.onOpenStats,
    required this.onOpenPois,
    required this.onOpenFriends,
    this.onlineFriendsCount = 0,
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
                  Row(
                    children: [
                      // Botão do Menu Principal / Perfil
                      IconButton(
                        onPressed: onOpenMenu,
                        tooltip: 'Menu Principal',
                        icon: const Icon(Icons.menu_rounded,
                            color: AppColors.primary, size: 24),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 10),

                      // Badge de Nível
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF0284C7)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Nvl ${stats.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Título do Rank
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats.rankTitle,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${stats.totalXp} XP • Próx: ${stats.xpToNextLevel} XP',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Botão de Pontos Turísticos
                      IconButton(
                        onPressed: onOpenPois,
                        tooltip: 'Pontos Históricos',
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.account_balance_rounded,
                                color: AppColors.secondary, size: 24),
                            if (stats.totalPoisUnlocked > 0)
                              Positioned(
                                right: -4,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentGreen,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${stats.totalPoisUnlocked}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Botão de Amigos no Mapa
                      IconButton(
                        onPressed: onOpenFriends,
                        tooltip: 'Amigos Exploradores',
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.people_alt_rounded,
                                color: AppColors.primary, size: 24),
                            if (onlineFriendsCount > 0)
                              Positioned(
                                right: -4,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentGreen,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$onlineFriendsCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Botão de Estatísticas
                      IconButton(
                        onPressed: onOpenStats,
                        tooltip: 'Conquistas e Estatísticas',
                        icon: const Icon(Icons.emoji_events_rounded,
                            color: AppColors.secondary, size: 24),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Barra de XP
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: stats.levelProgress,
                      backgroundColor: AppColors.surfaceCardLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.secondary),
                      minHeight: 5,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Mini Métricas (Área Descoberta e Distância)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.visibility_rounded,
                              color: AppColors.primary, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'Área Revelada: $areaFormatted',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(Icons.directions_walk_rounded,
                              color: AppColors.accentGreen, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '${(stats.totalDistanceMeters / 1000).toStringAsFixed(2)} km',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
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
          // Seletor de Modo: Névoa vs Calor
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
