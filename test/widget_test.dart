import 'package:flutter_test/flutter_test.dart';
import 'package:mapa_descoberta/core/utils/geo_utils.dart';
import 'package:mapa_descoberta/models/chat_message.dart';
import 'package:mapa_descoberta/models/friend_model.dart';
import 'package:mapa_descoberta/models/tourist_spot.dart';
import 'package:mapa_descoberta/models/tracked_point.dart';
import 'package:mapa_descoberta/models/user_profile.dart';
import 'package:mapa_descoberta/models/user_stats.dart';
import 'package:mapa_descoberta/services/auth_service.dart';
import 'package:mapa_descoberta/services/exploration_service.dart';
import 'package:mapa_descoberta/services/friends_service.dart';
import 'package:mapa_descoberta/services/theme_service.dart';

void main() {
  group('GeoUtils Unit Tests', () {
    test('Calculates distance between two known coordinates accurately', () {
      final dist = GeoUtils.distanceBetweenMeters(
        -23.550520,
        -46.633308,
        -23.545278,
        -46.638611,
      );

      expect(dist, greaterThan(700));
      expect(dist, lessThan(900));
    });

    test('Bearing between coordinates returns valid degree (0 - 360)', () {
      final bearing = GeoUtils.bearingBetween(
        -23.550520,
        -46.633308,
        -23.545278,
        -46.638611,
      );

      expect(bearing, greaterThanOrEqualTo(0.0));
      expect(bearing, lessThanOrEqualTo(360.0));
    });

    test('Heatmap bins nearby points into frequency cells correctly', () {
      final points = [
        TrackedPoint(
          latitude: -23.55000,
          longitude: -46.63000,
          timestamp: DateTime.now(),
        ),
        TrackedPoint(
          latitude: -23.55001,
          longitude: -46.63001,
          timestamp: DateTime.now(),
        ),
        TrackedPoint(
          latitude: -23.56000,
          longitude: -46.64000,
          timestamp: DateTime.now(),
        ),
      ];

      final cells = GeoUtils.computeHeatmapCells(points);
      expect(cells.length, 2);

      final denseCell = cells.firstWhere((c) => c.intensity > 1);
      expect(denseCell.intensity, 2);
    });
  });

  group('UserStats & Gamification Tests', () {
    test('Level progression and rank titles match XP thresholds', () {
      final novice = UserStats(totalXp: 50);
      expect(novice.level, 1);
      expect(novice.rankTitle, 'Pioneiro de Quintal');

      final explorer = UserStats(totalXp: 350);
      expect(explorer.level, 2);
      expect(explorer.rankTitle, 'Explorador de Bairro');

      final master = UserStats(totalXp: 4000);
      expect(master.level, 5);
      expect(master.rankTitle, 'Cartógrafo Experiente');
    });

    test('TouristSpot unlocking and serializing works correctly', () {
      final spot = TouristSpot(
        id: 'test_1',
        name: 'Monumento Teste',
        category: 'Histórico',
        latitude: -23.55,
        longitude: -46.63,
        shortHistory: 'História do marco histórico',
        funFact: 'Curiosidade interessante',
        xpReward: 200,
      );

      expect(spot.isUnlocked, false);

      final now = DateTime.now();
      final unlocked = spot.copyWith(isUnlocked: true, unlockedAt: now);

      expect(unlocked.isUnlocked, true);
      expect(unlocked.unlockedAt, now);

      final map = unlocked.toMap();
      expect(map['isUnlocked'], 1);

      final restored = TouristSpot.fromMap(map);
      expect(restored.name, spot.name);
      expect(restored.isUnlocked, true);
    });
  });

  group('AuthService & Mandatory Fields Validation Tests', () {
    final auth = AuthService();

    test('validateName validates minimum characters', () {
      expect(auth.validateName(null), isNotNull);
      expect(auth.validateName(''), isNotNull);
      expect(auth.validateName('A'), isNotNull);
      expect(auth.validateName('Arthur Pendelton'), isNull);
    });

    test('validateEmail requires strictly formatted e-mail', () {
      expect(auth.validateEmail(null), isNotNull);
      expect(auth.validateEmail(''), isNotNull);
      expect(auth.validateEmail('invalido'), isNotNull);
      expect(auth.validateEmail('sem_arroba.com'), isNotNull);
      expect(auth.validateEmail('usuario@dominio.com'), isNull);
      expect(auth.validateEmail('contato.explorador@belem.pa.gov.br'), isNull);
    });

    test(
        'validatePhone requires strictly formatted phone with DDD (10 or 11 digits)',
        () {
      expect(auth.validatePhone(null), isNotNull);
      expect(auth.validatePhone(''), isNotNull);
      expect(auth.validatePhone('1234'), isNotNull);
      expect(auth.validatePhone('(91) 98765-4321'), isNull);
      expect(auth.validatePhone('(91) 3222-1111'), isNull);
    });

    test('validatePassword requires at least 6 characters', () {
      expect(auth.validatePassword(null), isNotNull);
      expect(auth.validatePassword('12345'), isNotNull);
      expect(auth.validatePassword('123456'), isNull);
    });
  });

  group('UserProfile & FriendModel Tests', () {
    test('UserProfile serializes and holds status message and ghost mode', () {
      final user = UserProfile(
        id: 'u123',
        name: 'Explorador Silva',
        email: 'silva@explora.com',
        phone: '(91) 99999-8888',
        friendCode: '#EXP-5555',
        statusMessage: 'Explorando o Ver-o-Peso!',
        isGhostMode: true,
      );

      final map = user.toMap();
      expect(map['email'], 'silva@explora.com');
      expect(map['phone'], '(91) 99999-8888');
      expect(map['statusMessage'], 'Explorando o Ver-o-Peso!');
      expect(map['isGhostMode'], 1);

      final restored = UserProfile.fromMap(map);
      expect(restored.name, 'Explorador Silva');
      expect(restored.isGhostMode, true);
      expect(restored.statusMessage, 'Explorando o Ver-o-Peso!');
    });

    test('FriendModel calculates isOnline and serializes custom status message',
        () {
      final onlineFriend = FriendModel(
        id: 'f1',
        friendCode: '#EXP-1001',
        name: 'Clara',
        statusMessage: 'Tomando café no Ver-o-Rio! ☕',
        latitude: -1.45,
        longitude: -48.50,
        lastSeen: DateTime.now().subtract(const Duration(minutes: 2)),
      );

      expect(onlineFriend.isOnline, true);
      expect(onlineFriend.statusMessage, 'Tomando café no Ver-o-Rio! ☕');

      final offlineFriend = onlineFriend.copyWith(
        lastSeen: DateTime.now().subtract(const Duration(minutes: 15)),
        isGhostMode: true,
      );
      expect(offlineFriend.isOnline, false);
      expect(offlineFriend.isGhostMode, true);
    });

    test('ChatMessage serializes and handles wave type correctly', () {
      final msg = ChatMessage(
        id: 'msg_1',
        senderId: 'user_a',
        senderName: 'Arthur',
        receiverId: 'user_b',
        text: 'Acenou para você! 👋',
        type: 'wave',
      );

      expect(msg.isWave, true);
      final map = msg.toMap();
      expect(map['type'], 'wave');
      expect(map['senderName'], 'Arthur');

      final restored = ChatMessage.fromMap(map, id: 'msg_1');
      expect(restored.text, 'Acenou para você! 👋');
      expect(restored.isWave, true);
    });

    test('MapRenderMode supports clean mode', () {
      expect(MapRenderMode.values.contains(MapRenderMode.clean), true);
      expect(MapRenderMode.clean.toString(), contains('clean'));
    });

    test(
        'FriendsService tracks unread messages and clears with markMessagesAsRead',
        () {
      final auth = AuthService();
      final friendsService = FriendsService(auth);

      expect(friendsService.unreadMessagesCount, 0);
      friendsService.markMessagesAsRead();
      expect(friendsService.unreadMessagesCount, 0);
    });

    test(
        'AuthService.generateFriendCode generates 6-character alphanumeric code',
        () {
      final code1 = AuthService.generateFriendCode();
      final code2 = AuthService.generateFriendCode();

      expect(code1.length, 6);
      expect(code2.length, 6);
      expect(code1, isNot(contains('#EXP-')));
      expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(code1), true);
      expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(code2), true);
    });

    test('ThemeService defaults to dark mode and toggles correctly', () async {
      final theme = ThemeService();
      expect(theme.isDarkMode, true);

      await theme.toggleTheme();
      expect(theme.isDarkMode, false);

      await theme.toggleTheme();
      expect(theme.isDarkMode, true);
    });
  });
}
