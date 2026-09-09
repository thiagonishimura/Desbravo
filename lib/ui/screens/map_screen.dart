import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/friend_model.dart';
import '../../models/tourist_spot.dart';
import '../../services/auth_service.dart';
import '../../services/exploration_service.dart';
import '../../services/friends_service.dart';
import '../../services/gamification_service.dart';
import '../../services/location_service.dart';
import '../widgets/avatar_marker.dart';
import '../widgets/explorer_menu_drawer.dart';
import '../widgets/fog_of_war_painter.dart';
import '../widgets/friend_info_dialog.dart';
import '../widgets/friend_marker.dart';
import '../widgets/heatmap_painter.dart';
import '../widgets/hud_overlay.dart';
import '../widgets/poi_unlock_dialog.dart';
import 'chat_screen.dart';
import 'friends_screen.dart';
import 'stats_screen.dart';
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

    // Inicializa a camada de exploração
    await explorationService.init(locationService.currentLocation);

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
      backgroundColor: AppColors.darkBackground,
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
              // 1. Camada de Tiles do Mapa (OpenStreetMap oficial sem marca d'água com filtro escuro)
              TileLayer(
                urlTemplate: AppConstants.tileServerOsm,
                userAgentPackageName: 'com.mapadescoberta.app',
                backgroundColor: AppColors.darkBackground,
                tileBuilder: (context, tileWidget, tile) {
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
                ),

              // 3. Camada de Mapa de Calor (Heatmap)
              if (exploration.renderMode == MapRenderMode.heatmap)
                HeatmapLayer(
                  cells: exploration.heatmapCells,
                ),

              // 4. Marcadores de Pontos Turísticos Reais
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

              // 6. Marcador do Avatar do Usuário (Centralizado)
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
                    ),
                  ),
                ],
              ),
            ],
          ),

          // HUD SUPERIOR (Nível, Barra de XP, Área, Amigos e Acessos Rápidos)
          HudTopBar(
            stats: gamification.stats,
            onlineFriendsCount: friendsService.onlineFriendsCount,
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
          ),

          // CONTROLES INFERIORES (Alternar Névoa/Calor, Centralizar, Joystick de Simulação)
          MapControlsOverlay(
            currentMode: exploration.renderMode,
            onModeChanged: (mode) => exploration.setRenderMode(mode),
            onRecenter: _recenterOnUser,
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
        .where((f) => !f.isGhostMode && (f.latitude != 0.0 || f.longitude != 0.0))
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
}
