import 'dart:convert';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/notification/notification_model.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/screens/home/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _jsonRes(Object data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _notificationJson({
  int id = 1,
  String type = 'room_approved',
  String title = 'Phòng đã được duyệt',
  String content = 'Phòng Villa Đà Lạt đã sẵn sàng hiển thị.',
  String? path,
  bool read = false,
}) {
  return {
    'id': id,
    'nguoi_dung_id': 3,
    'loai': type,
    'tieu_de': title,
    'noi_dung': content,
    'duong_dan': path,
    'da_doc': read,
    'da_doc_luc': read ? '2026-11-12T09:00:00.000Z' : null,
    'createdAt': '2026-11-12T08:00:00.000Z',
    'updatedAt': '2026-11-12T08:00:00.000Z',
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      accessTokenKey: 'access-token',
      refreshTokenKey: 'refresh-token',
    });
  });

  group('NotificationModel & NotificationFeed', () {
    test('parses backend notification items and unreadCount', () {
      final feed = NotificationFeed.fromJson({
        'items': [
          _notificationJson(
            id: 11,
            type: 'booking_created',
            title: 'Đơn đặt phòng mới',
            path: '/app/host/bookings',
            read: false,
          ),
          _notificationJson(id: 12, read: true),
        ],
        'unreadCount': 1,
      });

      expect(feed.unreadCount, 1);
      expect(feed.items, hasLength(2));
      expect(feed.items.first.id, 11);
      expect(feed.items.first.duongDan, '/app/host/bookings');
      expect(feed.items.first.daDoc, isFalse);
      expect(feed.items.last.daDoc, isTrue);
    });
  });

  group('NotificationProvider & NotificationService', () {
    test(
      'fetches notifications, marks single item as read, and marks all as read',
      () async {
        final calledEndpoints = <String>[];
        final client = MockClient((request) async {
          calledEndpoints.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' &&
              request.url.path.endsWith('/notifications')) {
            return _jsonRes({
              'items': [
                _notificationJson(id: 1, read: false),
                _notificationJson(id: 2, title: 'Đơn mới', read: false),
              ],
              'unreadCount': 2,
            });
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/notifications/1/read')) {
            return _jsonRes(_notificationJson(id: 1, read: true));
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/notifications/read-all')) {
            return _jsonRes({'count': 1});
          }
          return http.Response('Not found', 404);
        });

        final provider = NotificationProvider();
        await http.runWithClient(() async {
          await provider.fetchNotifications();
          expect(provider.hasLoaded, isTrue);
          expect(provider.unreadCount, 2);
          expect(provider.items, hasLength(2));

          expect(await provider.markAsRead(1), isTrue);
          expect(provider.items.first.daDoc, isTrue);
          expect(provider.unreadCount, 1);

          expect(await provider.markAllAsRead(), isTrue);
          expect(provider.unreadCount, 0);
          expect(provider.items.every((item) => item.daDoc), isTrue);
        }, () => client);

        expect(calledEndpoints, [
          'GET /api/notifications',
          'PATCH /api/notifications/1/read',
          'PATCH /api/notifications/read-all',
        ]);
      },
    );

    test('surfaces server error message and clears state on clear()', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Không thể tải thông báo lúc này'}),
          500,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final provider = NotificationProvider();
      await http.runWithClient(
        () => provider.fetchNotifications(),
        () => client,
      );

      expect(provider.hasLoaded, isFalse);
      expect(provider.errorMessage, 'Không thể tải thông báo lúc này');

      provider.clear();
      expect(provider.errorMessage, isNull);
      expect(provider.items, isEmpty);
      expect(provider.unreadCount, 0);
    });
  });

  group('NotificationsScreen Widget', () {
    testWidgets('renders notifications, marks single & all read', (
      tester,
    ) async {
      final client = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path.endsWith('/notifications')) {
          return _jsonRes({
            'items': [
              _notificationJson(
                id: 5,
                title: 'Phòng Villa đã được duyệt',
                read: false,
              ),
              _notificationJson(
                id: 6,
                type: 'booking_created',
                title: 'Có đơn đặt phòng mới',
                read: false,
              ),
            ],
            'unreadCount': 2,
          });
        }
        if (request.method == 'PATCH' &&
            request.url.path.endsWith('/notifications/5/read')) {
          return _jsonRes(_notificationJson(id: 5, read: true));
        }
        if (request.method == 'PATCH' &&
            request.url.path.endsWith('/notifications/read-all')) {
          return _jsonRes({'count': 1});
        }
        return http.Response('Not found', 404);
      });

      await http.runWithClient(() async {
        final provider = NotificationProvider();
        await provider.fetchNotifications();

        await tester.pumpWidget(
          ChangeNotifierProvider<NotificationProvider>.value(
            value: provider,
            child: const MaterialApp(home: NotificationsScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('2 mới'), findsOneWidget);
        expect(find.text('Phòng Villa đã được duyệt'), findsOneWidget);
        expect(find.text('Có đơn đặt phòng mới'), findsOneWidget);

        await tester.tap(find.text('Phòng Villa đã được duyệt'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('1 mới'), findsOneWidget);

        await tester.tap(find.text('Đọc tất cả'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(provider.unreadCount, 0);
        expect(find.text('1 mới'), findsNothing);
      }, () => client);
    });
  });
}
