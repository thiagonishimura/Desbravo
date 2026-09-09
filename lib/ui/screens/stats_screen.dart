import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/achievement.dart';
import '../../services/exploration_service.dart';
import '../../services/gamification_service.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final exploration = Provider.of<ExplorationService>(context);
    final gamification = Provider.of<GamificationService>(context);
    final stats = gamification.stats;
    final achievements = gamification.achievements;

    final areaFormatted = stats.totalAreaM2 >= 1000000
        ? '${(stats.totalAreaM2 / 1000000).toStringAsFixed(3)} km²'
        : '${stats.totalAreaM2.toStringAsFixed(0)} m²';

    final distanceFormatted =
        (stats.totalDistanceMeters / 1000).toStringAsFixed(2);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        title: const Text(
          'Perfil & Conquistas',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card Principal do Explorador
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.primary.withOpacity(0.4)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.2),
                          border:
                              Border.all(color: AppColors.primary, width: 2),
                        ),
                        child: const Center(
                          child: Text('🗺️', style: TextStyle(fontSize: 30)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats.rankTitle,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Nível ${stats.level} • ${stats.totalXp} XP Total',
                              style: const TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: stats.levelProgress,
                      backgroundColor: AppColors.surfaceCardLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.secondary),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Faltam ${stats.xpToNextLevel} XP para o Nível ${stats.level + 1}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Grade de Estatísticas
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.visibility_rounded,
                    color: AppColors.primary,
                    title: 'Área Revelada',
                    value: areaFormatted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.directions_walk_rounded,
                    color: AppColors.accentGreen,
                    title: 'Distância',
                    value: '$distanceFormatted km',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.account_balance_rounded,
                    color: AppColors.secondary,
                    title: 'Marcos Descobertos',
                    value: '${stats.totalPoisUnlocked}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricTile(
                    icon: Icons.pin_drop_rounded,
                    color: AppColors.accentPurple,
                    title: 'Pontos Salvos',
                    value: '${stats.totalPointsTracked}',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Configuração do Raio de Descoberta (Buffer)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Raio de Descoberta (Buffer)',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${exploration.discoveryRadiusMeters.toInt()} metros',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: exploration.discoveryRadiusMeters,
                    min: 15.0,
                    max: 50.0,
                    divisions: 7,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.surfaceCardLight,
                    onChanged: (val) {
                      exploration.setDiscoveryRadius(val);
                    },
                  ),
                  const Text(
                    'Define a distância em torno do seu avatar que dissolve a névoa do mapa.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Conquistas & Medalhas
            const Text(
              'Conquistas & Medalhas',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            ...achievements.map((ach) => _buildAchievementItem(ach)),

            const SizedBox(height: 24),

            // Botão de Limpar Histórico Local
            OutlinedButton.icon(
              onPressed: () => _confirmReset(context, exploration),
              icon: const Icon(Icons.delete_outline_rounded,
                  color: Colors.redAccent),
              label: const Text(
                'Zerar Histórico de Exploração',
                style: TextStyle(color: Colors.redAccent),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementItem(Achievement ach) {
    final progress = (ach.currentValue / ach.targetValue).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ach.isUnlocked
              ? AppColors.secondary.withOpacity(0.5)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ach.isUnlocked
                  ? AppColors.secondary.withOpacity(0.2)
                  : AppColors.surfaceCardLight,
            ),
            child: Center(
              child: Text(
                ach.iconEmoji,
                style: TextStyle(
                  fontSize: 22,
                  color: ach.isUnlocked ? null : Colors.grey,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ach.title,
                      style: TextStyle(
                        color: ach.isUnlocked
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '+${ach.xpReward} XP',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  ach.description,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.surfaceCardLight,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ach.isUnlocked
                          ? AppColors.accentGreen
                          : AppColors.primary,
                    ),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, ExplorationService exploration) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkBackground,
        title: const Text('Zerar Histórico?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'Todo o mapa voltará a ser coberto por névoa e as estatísticas serão zeradas no aparelho.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              await exploration.clearHistory();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Zerar Tudo'),
          ),
        ],
      ),
    );
  }
}
