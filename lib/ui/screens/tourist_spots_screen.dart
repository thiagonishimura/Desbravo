import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/geo_utils.dart';
import '../../models/tourist_spot.dart';
import '../../services/gamification_service.dart';
import '../../services/location_service.dart';
import '../widgets/poi_unlock_dialog.dart';

class TouristSpotsScreen extends StatelessWidget {
  const TouristSpotsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gamification = Provider.of<GamificationService>(context);
    final location = Provider.of<LocationService>(context);
    final spots = gamification.touristSpots;

    final unlockedCount = spots.where((s) => s.isUnlocked).length;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        title: const Text(
          'Marcos & História Local',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Text(
              '$unlockedCount de ${spots.length} marcos descobertos',
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
      body: spots.isEmpty
          ? const Center(
              child: Text(
                'Nenhum marco cadastrado na região.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: spots.length,
              itemBuilder: (context, index) {
                final spot = spots[index];
                final distance = GeoUtils.distanceBetweenMeters(
                  location.currentLocation.latitude,
                  location.currentLocation.longitude,
                  spot.latitude,
                  spot.longitude,
                );

                return _buildSpotCard(context, spot, distance);
              },
            ),
    );
  }

  Widget _buildSpotCard(
      BuildContext context, TouristSpot spot, double distanceMeters) {
    final distFormatted = distanceMeters >= 1000
        ? '${(distanceMeters / 1000).toStringAsFixed(1)} km'
        : '${distanceMeters.toStringAsFixed(0)} m';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: spot.isUnlocked
              ? AppColors.secondary.withOpacity(0.4)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: spot.isUnlocked
                ? AppColors.secondary.withOpacity(0.2)
                : AppColors.surfaceCardLight,
          ),
          child: Center(
            child: Text(
              spot.isUnlocked ? spot.iconEmoji : '❓',
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
        title: Text(
          spot.isUnlocked ? spot.name : 'Local Misterioso',
          style: TextStyle(
            color:
                spot.isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              spot.isUnlocked
                  ? spot.category
                  : 'Caminhe até aqui para revelar a história',
              style: TextStyle(
                color: spot.isUnlocked
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.near_me_rounded,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Aprox. $distFormatted de você',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        trailing: spot.isUnlocked
            ? const Icon(Icons.chevron_right, color: AppColors.secondary)
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCardLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Bloqueado',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ),
        onTap: () {
          if (spot.isUnlocked) {
            PoiUnlockDialog.show(context, spot, isNewUnlock: false);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Aproxime-se a menos de 50m de "${spot.name}" para desvendar sua história!',
                ),
                backgroundColor: AppColors.surfaceCard,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
      ),
    );
  }
}
