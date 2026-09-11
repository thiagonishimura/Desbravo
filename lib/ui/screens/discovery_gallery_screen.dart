import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/discovery_photo.dart';
import '../../models/friend_model.dart';
import '../../services/photo_service.dart';
import 'take_photo_screen.dart';

class DiscoveryGalleryScreen extends StatelessWidget {
  final FriendModel? friend;
  final void Function(double lat, double lng)? onNavigateToLocation;

  const DiscoveryGalleryScreen({
    super.key,
    this.friend,
    this.onNavigateToLocation,
  });

  bool get isFriendFeed => friend != null;

  @override
  Widget build(BuildContext context) {
    final photoService = Provider.of<PhotoService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = isFriendFeed
        ? 'Fotos de ${friend!.name} 📸'
        : 'Meu Diário de Descobertas 📸';

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor:
            isDark ? AppColors.surfaceCard : AppColors.primary,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
        actions: [
          if (!isFriendFeed)
            IconButton(
              tooltip: 'Tirar Foto Agora',
              icon: const Icon(Icons.camera_alt_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const TakePhotoScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      floatingActionButton: !isFriendFeed
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const TakePhotoScreen(),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF0F172A),
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text(
                'Nova Descoberta',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: isFriendFeed
          ? StreamBuilder<List<DiscoveryPhoto>>(
              stream: photoService.getFriendPhotosStream(friend!.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                final photos = snapshot.data ?? [];
                if (photos.isEmpty) {
                  return _buildEmptyState(
                    icon: '📸',
                    title: '${friend!.name} ainda não registrou fotos',
                    subtitle:
                        'Quando ${friend!.name} marcar locais e fotos durante suas viagens, elas aparecerão aqui!',
                    isDark: isDark,
                  );
                }
                return _buildPhotoList(context, photos, isDark: isDark);
              },
            )
          : photoService.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : photoService.myPhotos.isEmpty
                  ? _buildEmptyState(
                      icon: '📷',
                      title: 'Nenhuma foto registrada ainda',
                      subtitle:
                          'Ative a câmera para marcar um local inesquecível, dar um nome a ele e compartilhar suas descobertas com seus amigos!',
                      isDark: isDark,
                      action: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TakePhotoScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: const Color(0xFF0F172A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text('Tirar Primeira Foto'),
                      ),
                    )
                  : _buildPhotoList(
                      context,
                      photoService.myPhotos,
                      isDark: isDark,
                    ),
    );
  }

  Widget _buildEmptyState({
    required String icon,
    required String title,
    required String subtitle,
    required bool isDark,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 54)),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.textSecondary : Colors.grey.shade600,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              action,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoList(
    BuildContext context,
    List<DiscoveryPhoto> photos, {
    required bool isDark,
  }) {
    final photoService = Provider.of<PhotoService>(context, listen: false);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: photos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (ctx, index) {
        final photo = photos[index];
        final imageProvider = photo.getImageProvider();
        final dateFormatted =
            DateFormat('dd/MM/yyyy HH:mm').format(photo.timestamp);

        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? AppColors.surfaceCardLight.withOpacity(0.5)
                  : Colors.grey.shade200,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Imagem
              GestureDetector(
                onTap: () {
                  _showFullPhotoDialog(context, photo);
                },
                child: Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Container(
                      height: 220,
                      width: double.infinity,
                      color: Colors.black12,
                      child: imageProvider != null
                          ? Image(
                              image: imageProvider,
                              fit: BoxFit.cover,
                            )
                          : const Center(
                              child: Icon(Icons.broken_image_rounded,
                                  size: 48, color: Colors.grey),
                            ),
                    ),
                    if (!isFriendFeed)
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Colors.white70, size: 20),
                            tooltip: 'Excluir foto',
                            onPressed: () {
                              _confirmDeletePhoto(context, photoService, photo);
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Informações do Local e Comentário
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nome do Local e Data
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                photo.locationName.isNotEmpty
                                    ? photo.locationName
                                    : 'Local Sem Nome',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dateFormatted,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.textMuted
                                      : Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Comentário (se houver)
                    if (photo.comment.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceCardLight.withOpacity(0.3)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          photo.comment,
                          style: TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: isDark
                                ? AppColors.textSecondary
                                : Colors.grey.shade800,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Coordenadas
                    Row(
                      children: [
                        Text(
                          '📍 GPS: ${photo.latitude.toStringAsFixed(5)}, ${photo.longitude.toStringAsFixed(5)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: isDark
                                ? AppColors.textMuted
                                : Colors.grey.shade600,
                          ),
                        ),
                        const Spacer(),
                        if (onNavigateToLocation != null)
                          TextButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              onNavigateToLocation!(
                                photo.latitude,
                                photo.longitude,
                              );
                            },
                            icon: const Icon(Icons.explore_rounded,
                                size: 16, color: AppColors.primary),
                            label: const Text(
                              'Ver no Mapa',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFullPhotoDialog(BuildContext context, DiscoveryPhoto photo) {
    final imageProvider = photo.getImageProvider();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 28),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: imageProvider != null
                  ? Image(image: imageProvider, fit: BoxFit.contain)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    photo.locationName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  if (photo.comment.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      photo.comment,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeletePhoto(
    BuildContext context,
    PhotoService service,
    DiscoveryPhoto photo,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Excluir Foto?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Deseja remover "${photo.locationName}" do seu diário de descobertas?',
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
              service.deletePhoto(photo.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}

