import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/discovery_photo.dart';
import '../../models/friend_model.dart';
import '../../models/tourist_spot.dart';
import '../../services/auth_service.dart';
import '../../services/exploration_service.dart';
import '../../services/friends_service.dart';
import '../../services/gamification_service.dart';
import '../../services/location_service.dart';
import '../../services/photo_service.dart';
import '../../services/theme_service.dart';
import '../widgets/avatar_marker.dart';
import '../widgets/explorer_menu_drawer.dart';
import '../widgets/fog_of_war_painter.dart';
import '../widgets/friend_info_dialog.dart';
import '../widgets/friend_marker.dart';
import '../widgets/heatmap_painter.dart';
import '../widgets/hud_overlay.dart';
import '../widgets/photo_map_marker.dart';
import '../widgets/poi_unlock_dialog.dart';
import 'chat_screen.dart';
import 'conversations_screen.dart';
import 'discovery_gallery_screen.dart';
import 'friends_screen.dart';
import 'stats_screen.dart';
import 'take_photo_screen.dart';
import 'tourist_spots_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MapController _mapController = MapController();
  bool _isMapReady = false;
  StreamSubscription<Map<String, dynamic>>? _incomingEventsSub;

  @override
  void dispose() {
    _incomingEventsSub?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeServices();
    });
  }

  Future<void> _initializeServices() async {
    final locationService =
        Provider.of<LocationService>(context, listen: false);
    final explorationService =
        Provider.of<ExplorationService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final friendsService = Provider.of<FriendsService>(context, listen: false);

    // Tenta iniciar GPS real
    final started = await locationService.startTracking();
    if (!started) {
      // Se GPS estiver desligado ou em emulador, ativa simulação padrão
      locationService.enableSimulation(locationService.currentLocation);
    }

    // Inicializa a camada de exploração com o usuário autenticado
    await explorationService.init(
      locationService.currentLocation,
      userId: authService.currentUser?.id,
    );

    // Ouve eventos em tempo real (acenos, mensagens de amigos)
    _incomingEventsSub?.cancel();
    _incomingEventsSub = friendsService.incomingEvents.listen((event) {
      if (!mounted) return;
      final type = event['type'] as String? ?? '';
      final senderName = event['senderName'] as String? ?? 'Amigo Explorador';
      final text = event['text'] as String? ?? '';
      final senderId = event['senderId'] as String? ?? '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceCard,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              Text(type == 'wave' ? '👋' : '💬',
                  style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type == 'wave'
                          ? '$senderName acenou para você!'
                          : 'Mensagem de $senderName',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      text,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Ver',
            textColor: AppColors.primary,
            onPressed: () {
              final friend = friendsService.friends.firstWhere(
                (f) => f.id == senderId,
                orElse: () => FriendModel(
                  id: senderId,
                  friendCode: '',
                  name: senderName,
                  latitude: 0,
                  longitude: 0,
                ),
              );
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(friend: friend),
                ),
              );
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    });

    // Conecta as atualizações de posição do GPS ao serviço de exploração e autenticação
    locationService.onLocationUpdate = (pos, heading, speed, accuracy) {
      explorationService.addLocationPoint(
        pos,
        accuracy: accuracy,
        speed: speed,
      );

      // Atualiza posição do perfil do usuário para os amigos
      authService.updateLivePosition(pos.latitude, pos.longitude, heading);

      // Mantém a câmera centralizada suavemente se o mapa estiver pronto
      if (_isMapReady) {
        _mapController.move(pos, _mapController.zoom);
      }
    };
  }

  void _recenterOnUser() {
    final location = Provider.of<LocationService>(context, listen: false);
    _mapController.move(location.currentLocation, 17.0);
  }

  @override
  Widget build(BuildContext context) {
    final location = Provider.of<LocationService>(context);
    final exploration = Provider.of<ExplorationService>(context);
    final gamification = Provider.of<GamificationService>(context);
    final friendsService = Provider.of<FriendsService>(context);
    final themeService = Provider.of<ThemeService>(context);
    final authService = Provider.of<AuthService>(context);
    final photoService = Provider.of<PhotoService>(context);
    final isDark = themeService.isDarkMode;

    // Listener para abrir diálogo de desbloqueio de ponto turístico automaticamente
    if (gamification.recentlyUnlockedPoi != null) {
      final spot = gamification.recentlyUnlockedPoi!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        gamification.clearRecentPoiNotification();
        PoiUnlockDialog.show(context, spot, isNewUnlock: true);
      });
    }

    // Listener para toast de conquista
    if (gamification.recentlyUnlockedAchievement != null) {
      final ach = gamification.recentlyUnlockedAchievement!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        gamification.clearRecentAchievementNotification();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surfaceCard,
            content: Row(
              children: [
                Text(ach.iconEmoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nova Conquista: ${ach.title}!',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ach.description,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      });
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: ExplorerMenuDrawer(stats: gamification.stats),
      backgroundColor:
          isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          // MAPA INTERATIVO (OpenStreetMap 100% gratuito e sem marca d'água)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              center: location.currentLocation,
              zoom: 17.0,
              minZoom: 13.0,
              maxZoom: 18.5,
              onMapReady: () {
                setState(() {
                  _isMapReady = true;
                });
              },
            ),
            children: [
              // 1. Camada de Tiles do Mapa (OpenStreetMap oficial sem marca d'água)
              TileLayer(
                urlTemplate: AppConstants.tileServerOsm,
                userAgentPackageName: 'com.mapadescoberta.app',
                backgroundColor: !isDark ||
                        exploration.renderMode == MapRenderMode.clean
                    ? const Color(0xFFF1F5F9)
                    : AppColors.darkBackground,
                tileBuilder: (context, tileWidget, tile) {
                  // No tema claro ou no modo limpo, exibe o mapa original vibrante e nítido
                  if (!isDark || exploration.renderMode == MapRenderMode.clean) {
                    return tileWidget;
                  }
                  // No tema escuro, aplica matriz invertida de visual noturno
                  return ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      -0.78,
                      0.0,
                      0.0,
                      0.0,
                      220,
                      0.0,
                      -0.78,
                      0.0,
                      0.0,
                      220,
                      0.0,
                      0.0,
                      -0.72,
                      0.0,
                      225,
                      0.0,
                      0.0,
                      0.0,
                      1.0,
                      0,
                    ]),
                    child: tileWidget,
                  );
                },
              ),

              // 2. Camada de Névoa de Guerra (Fog of War)
              if (exploration.renderMode == MapRenderMode.fogOfWar)
                FogOfWarLayer(
                  points: exploration.trackedPoints,
                  currentPosition: location.currentLocation,
                  currentHeading: location.currentHeading,
                  discoveryRadiusMeters: exploration.discoveryRadiusMeters,
                  isDarkMode: isDark,
                ),

              // 3. Camada de Mapa de Calor (Heatmap)
              if (exploration.renderMode == MapRenderMode.heatmap)
                HeatmapLayer(
                  cells: exploration.heatmapCells,
                ),

              // 4. Marcadores de Pontos Turísticos Reais
              if (exploration.renderMode != MapRenderMode.clean)
                MarkerLayer(
                  markers: _buildPoiMarkers(context, gamification.touristSpots),
                ),

              // 5. Marcadores de Amigos Exploradores no Mapa
              MarkerLayer(
                markers: _buildFriendMarkers(
                  context,
                  friendsService.friends,
                  location.currentLocation,
                ),
              ),

              // 6. Marcador do Avatar do Usuário (Centralizado) com personalização de cor e estilo
              MarkerLayer(
                markers: [
                  Marker(
                    point: location.currentLocation,
                    width: 130,
                    height: 130,
                    builder: (ctx) => AvatarMarker(
                      heading: location.currentHeading,
                      speed: location.currentSpeed,
                      isMoving: location.currentSpeed > 0.2,
                      colorIndex:
                          authService.currentUser?.avatarColorIndex ?? 0,
                      emoji: authService.currentUser?.avatarEmoji ?? '🤠',
                    ),
                  ),
                ],
              ),

              // 7. Marcadores de Fotos e Descobertas no Mapa
              MarkerLayer(
                markers: _buildPhotoMarkers(context, photoService.myPhotos),
              ),
            ],
          ),

          // HUD SUPERIOR (Nível, Barra de XP, Área, Amigos, Mensagens e Acessos Rápidos)
          HudTopBar(
            stats: gamification.stats,
            onlineFriendsCount: friendsService.onlineFriendsCount,
            unreadMessagesCount: friendsService.unreadMessagesCount,
            onOpenPhotos: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DiscoveryGalleryScreen(
                    onNavigateToLocation: (lat, lng) {
                      _mapController.move(LatLng(lat, lng), 17.5);
                    },
                  ),
                ),
              );
            },
            onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
            onOpenStats: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StatsScreen()),
              );
            },
            onOpenPois: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TouristSpotsScreen()),
              );
            },
            onOpenFriends: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsScreen()),
              );
            },
            onOpenMessages: () {
              _showQuickMessagesSheet(context, friendsService);
            },
          ),

          // CONTROLES INFERIORES (Alternar Névoa/Calor, Centralizar, Câmera e Joystick de Simulação)
          MapControlsOverlay(
            currentMode: exploration.renderMode,
            onModeChanged: (mode) => exploration.setRenderMode(mode),
            onRecenter: _recenterOnUser,
            onTakePhoto: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TakePhotoScreen(),
                ),
              );
            },
            isSimulating: location.isSimulating,
            isAutoWalking: location.isAutoWalking,
            onToggleAutoWalk: () => location.toggleAutoWalk(),
            onToggleSimulation: () {
              if (location.isSimulating) {
                location.startTracking();
              } else {
                location.enableSimulation(location.currentLocation);
              }
            },
            onSimulateDirection: (angle) {
              location.moveInDirection(angle);
            },
          ),
        ],
      ),
    );
  }

  List<Marker> _buildFriendMarkers(
    BuildContext context,
    List<FriendModel> friends,
    LatLng userPos,
  ) {
    return friends
        .where(
            (f) => !f.isGhostMode && (f.latitude != 0.0 || f.longitude != 0.0))
        .map((friend) {
      return Marker(
        point: LatLng(friend.latitude, friend.longitude),
        width: 140,
        height: 140,
        builder: (ctx) {
          return FriendMarker(
            friend: friend,
            onTap: () {
              final distMeters = const Distance().as(
                LengthUnit.Meter,
                userPos,
                LatLng(friend.latitude, friend.longitude),
              );
              FriendInfoDialog.show(context, friend, distMeters);
            },
          );
        },
      );
    }).toList();
  }

  List<Marker> _buildPoiMarkers(BuildContext context, List<TouristSpot> spots) {
    return spots.map((spot) {
      return Marker(
        point: LatLng(spot.latitude, spot.longitude),
        width: 44,
        height: 44,
        builder: (ctx) {
          return GestureDetector(
            onTap: () {
              if (spot.isUnlocked) {
                PoiUnlockDialog.show(context, spot, isNewUnlock: false);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ponto misterioso: aproxime-se a menos de 50m para desbloquear!',
                    ),
                    duration: Duration(seconds: 2),
                    backgroundColor: AppColors.surfaceCard,
                  ),
                );
              }
            },
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: spot.isUnlocked
                    ? AppColors.secondary.withOpacity(0.25)
                    : AppColors.surfaceCard.withOpacity(0.8),
                border: Border.all(
                  color: spot.isUnlocked
                      ? AppColors.secondary
                      : AppColors.textMuted,
                  width: spot.isUnlocked ? 2 : 1,
                ),
                boxShadow: spot.isUnlocked
                    ? [
                        BoxShadow(
                          color: AppColors.secondary.withOpacity(0.4),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  spot.isUnlocked ? spot.iconEmoji : '❓',
                  style: TextStyle(fontSize: spot.isUnlocked ? 20 : 16),
                ),
              ),
            ),
          );
        },
      );
    }).toList();
  }

  List<Marker> _buildPhotoMarkers(
      BuildContext context, List<DiscoveryPhoto> photos) {
    return photos.map((photo) {
      return Marker(
        point: LatLng(photo.latitude, photo.longitude),
        width: 48,
        height: 52,
        builder: (ctx) => PhotoMapMarker(
          photo: photo,
          onTap: () => _showPhotoDetailsBottomSheet(context, photo),
        ),
      );
    }).toList();
  }

  void _showPhotoDetailsBottomSheet(
      BuildContext context, DiscoveryPhoto photo) {
    final imageProvider = photo.getImageProvider();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (imageProvider != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child: Image(image: imageProvider, fit: BoxFit.cover),
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            photo.locationName.isNotEmpty
                                ? photo.locationName
                                : 'Ponto Marcado',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '📍 ${photo.latitude.toStringAsFixed(5)}, ${photo.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (photo.comment.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceCard
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DiscoveryGalleryScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text('Abrir Diário Completo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF0F172A),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Painel rápido de mensagens e conversas com amigos exploradores
  void _showQuickMessagesSheet(
      BuildContext context, FriendsService friendsService) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final friends = friendsService.friends;
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.chat_bubble_rounded,
                        color: AppColors.secondary, size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'Mensagens e Conversas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ConversationsScreen()),
                        );
                      },
                      child: const Text('Ver Todas',
                          style: TextStyle(
                              color: AppColors.primary, fontSize: 13)),
                    ),
                  ],
                ),
                const Text(
                  'Converse em tempo real com seus amigos exploradores',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 16),
                if (friends.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Text('🤠', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 8),
                        const Text(
                          'Nenhum amigo adicionado ainda',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Adicione amigos pelo código #EXP-XXXX para conversar no mapa!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const FriendsScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: const Color(0xFF0F172A),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Adicionar Amigo'),
                        ),
                      ],
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: friends.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (c, index) {
                        final friend = friends[index];
                        final unreadCount = friendsService.getUnreadCount(friend.id);
                        final hasUnread = unreadCount > 0;

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                                color: hasUnread
                                    ? AppColors.primary.withOpacity(0.4)
                                    : AppColors.surfaceCardLight
                                        .withOpacity(0.5)),
                          ),
                          tileColor: hasUnread
                              ? AppColors.primary.withOpacity(0.08)
                              : AppColors.surfaceCard,
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    AppColors.primary.withOpacity(0.2),
                                child: const Text('🤠',
                                    style: TextStyle(fontSize: 20)),
                              ),
                              if (friend.isOnline)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: AppColors.accentGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: AppColors.surfaceCard,
                                          width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Text(
                            friend.name,
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: hasUnread
                                    ? FontWeight.bold
                                    : FontWeight.w600),
                          ),
                          subtitle: Text(
                            friend.statusMessage.isNotEmpty
                                ? '"${friend.statusMessage}"'
                                : 'Toque para conversar...',
                            style: TextStyle(
                                color: hasUnread
                                    ? Colors.white70
                                    : AppColors.textSecondary,
                                fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: hasUnread
                              ? Container(
                                  constraints: const BoxConstraints(
                                      minWidth: 20, minHeight: 20),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.redAccent.withOpacity(0.4),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.chat_bubble_rounded,
                                  color: AppColors.primary, size: 18),
                          onTap: () {
                            friendsService.markChatAsRead(friend.id);
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(friend: friend),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
