import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../core/utils/geo_utils.dart';

enum LocationTrackingStatus { stopped, tracking, permissionDenied, error }

class LocationService extends ChangeNotifier {
  // Ponto inicial: Belém / Pará
  LatLng _currentLocation = const LatLng(-1.4526, -48.4764);
  double _currentHeading = 0.0; // Rumo / Direção em graus
  double _currentSpeed = 0.0; // m/s
  bool _isSimulating = false;
  final double _simulationStepMeters = 8.0; // Passo da simulação

  LocationTrackingStatus _status = LocationTrackingStatus.stopped;
  StreamSubscription<Position>? _positionStreamSub;
  StreamSubscription<CompassEvent>? _compassStreamSub;
  Timer? _autoWalkTimer;

  LatLng get currentLocation => _currentLocation;
  double get currentHeading => _currentHeading;
  double get currentSpeed => _currentSpeed;
  bool get isSimulating => _isSimulating;
  LocationTrackingStatus get status => _status;
  bool get isAutoWalking => _autoWalkTimer != null;

  // Callback chamado quando uma nova coordenada válida é registrada
  Function(LatLng position, double heading, double speed, double accuracy)?
      onLocationUpdate;

  /// Inicia o rastreamento GPS real do dispositivo e a bússola/giroscópio
  Future<bool> startTracking() async {
    _isSimulating = false;
    _stopAutoWalk();

    // 1. Inicia o giroscópio/bússola magnética para rotação do boneco em tempo real
    _initCompass();

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _status = LocationTrackingStatus.error;
      notifyListeners();
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _status = LocationTrackingStatus.permissionDenied;
        notifyListeners();
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _status = LocationTrackingStatus.permissionDenied;
      notifyListeners();
      return false;
    }

    // Pega a posição inicial
    try {
      final initialPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _updateFromPosition(initialPos);
    } catch (e) {
      debugPrint('Erro ao obter posição inicial: $e');
    }

    // Configura fluxo de alta precisão com suporte a Foreground Service no Android
    LocationSettings locationSettings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 4, // Dispara a cada 4 metros de deslocamento
        forceLocationManager: false,
        intervalDuration: const Duration(seconds: 3),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: "Desbravo - Exploração em Andamento 🧭",
          notificationText: "Rastreando sua movimentação e revelando o mapa em tempo real...",
          enableWakeLock: true,
        ),
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 4,
      );
    }

    _positionStreamSub?.cancel();
    _positionStreamSub = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _updateFromPosition(position);
      },
      onError: (err) {
        debugPrint('Erro no fluxo de localização: $err');
      },
    );

    _status = LocationTrackingStatus.tracking;
    notifyListeners();
    return true;
  }

  void _initCompass() {
    _compassStreamSub?.cancel();
    try {
      _compassStreamSub = FlutterCompass.events?.listen((CompassEvent event) {
        // Se estiver em simulação, o joystick controla o rumo
        if (_isSimulating) return;

        if (event.heading != null) {
          // Normaliza o ângulo de 0 a 360 graus
          final newHeading = (event.heading! + 360) % 360;
          // Filtro de jitter: só atualiza se a rotação for perceptível (> 1.2 graus)
          if ((newHeading - _currentHeading).abs() > 1.2) {
            _currentHeading = newHeading;
            notifyListeners();
          }
        }
      });
    } catch (e) {
      debugPrint('Giroscópio / Bússola indisponível: $e');
    }
  }

  void _updateFromPosition(Position position) {
    final newLoc = LatLng(position.latitude, position.longitude);
    double heading = position.heading;

    // Se o sensor de heading for 0 ou inválido, calcula pela diferença das posições
    if (heading == 0.0) {
      heading = GeoUtils.bearingBetween(
        _currentLocation.latitude,
        _currentLocation.longitude,
        newLoc.latitude,
        newLoc.longitude,
      );
    }

    // Se o dispositivo não tiver giroscópio ou estiver parado, usa o rumo do GPS se disponível
    if (_compassStreamSub == null && position.heading != 0.0) {
      _currentHeading = position.heading;
    }

    _currentLocation = newLoc;
    _currentHeading = heading;
    _currentSpeed = position.speed;

    notifyListeners();

    onLocationUpdate?.call(
      _currentLocation,
      _currentHeading,
      _currentSpeed,
      position.accuracy,
    );
  }

  /// Pausa ou para o rastreamento
  void stopTracking() {
    _positionStreamSub?.cancel();
    _positionStreamSub = null;
    _compassStreamSub?.cancel();
    _compassStreamSub = null;
    _stopAutoWalk();
    _status = LocationTrackingStatus.stopped;
    notifyListeners();
  }

  // --- MODO SIMULAÇÃO (Para testar sem precisar sair caminhando de casa) ---

  void enableSimulation(LatLng initialPosition) {
    stopTracking();
    _isSimulating = true;
    _currentLocation = initialPosition;
    _status = LocationTrackingStatus.tracking;
    notifyListeners();

    onLocationUpdate?.call(_currentLocation, _currentHeading, 1.4, 3.0);
  }

  /// Move o usuário manualmente em uma direção (ângulo em graus)
  void moveInDirection(double angleDegrees) {
    if (!_isSimulating) _isSimulating = true;

    final rad = angleDegrees * (math.pi / 180.0);
    // 1 grau lat ~ 111320m
    const degPerMeter = 1.0 / 111320.0;
    final dLat = (_simulationStepMeters * math.cos(rad)) * degPerMeter;
    final dLng = (_simulationStepMeters * math.sin(rad)) *
        (degPerMeter / math.cos(_currentLocation.latitude * (math.pi / 180.0)));

    _currentHeading = angleDegrees;
    _currentLocation = LatLng(
      _currentLocation.latitude + dLat,
      _currentLocation.longitude + dLng,
    );
    _currentSpeed = 1.4; // ~ 5 km/h velocidade de caminhada

    notifyListeners();

    onLocationUpdate?.call(
        _currentLocation, _currentHeading, _currentSpeed, 2.0);
  }

  /// Inicia caminhada automática (Auto-Walk) para demonstração contínua
  void toggleAutoWalk() {
    if (_autoWalkTimer != null) {
      _stopAutoWalk();
    } else {
      _isSimulating = true;
      _status = LocationTrackingStatus.tracking;
      double wanderAngle = _currentHeading;
      final rnd = math.Random();

      _autoWalkTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
        // Leve desvio aleatório na rota para parecer caminhada real pelas ruas
        wanderAngle += (rnd.nextDouble() - 0.5) * 35.0;
        wanderAngle = (wanderAngle + 360) % 360;
        moveInDirection(wanderAngle);
      });
      notifyListeners();
    }
  }

  void _stopAutoWalk() {
    _autoWalkTimer?.cancel();
    _autoWalkTimer = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _positionStreamSub?.cancel();
    _compassStreamSub?.cancel();
    _autoWalkTimer?.cancel();
    super.dispose();
  }
}
