import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/chat/chat_message_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/chat/chat_provider.dart';
import 'package:app_stayly/screens/chat/chat_screen.dart';
import 'package:app_stayly/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _FakeChatService extends ChatService {
  final List<List<ChatMessage>> calls = [];
  late Future<ChatReply> Function(List<ChatMessage> history) handler;

  @override
  Future<ChatReply> sendMessage(List<ChatMessage> history) {
    calls.add(List.of(history));
    return handler(history);
  }
}

http.Response _jsonResponse(Object body, int statusCode) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

final _roomJson = <String, dynamic>{
  'id': 7,
  'ten_phong': 'Villa Đồi Thông',
  'gia_tien': '800000',
  'khach': 4,
  'ViTri': {'ten_vi_tri': 'Trung tâm', 'tinh_thanh': 'Đà Lạt'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatProvider', () {
    late _FakeChatService service;
    late ChatProvider provider;

    setUp(() {
      service = _FakeChatService();
      provider = ChatProvider(chatService: service)
        ..syncAuthSession(isAuthenticated: true, userId: 1);
    });

    test('gửi thành công: thêm tin của user và trả lời kèm phòng', () async {
      final room = RoomModel.fromJson(_roomJson);
      service.handler = (_) async =>
          ChatReply(reply: 'Có 1 phòng ở Đà Lạt.', rooms: [room]);

      final ok = await provider.send('  Phòng ở Đà Lạt  ');

      expect(ok, isTrue);
      expect(provider.isSending, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.messages, hasLength(2));
      expect(provider.messages[0].isUser, isTrue);
      expect(provider.messages[0].text, 'Phòng ở Đà Lạt');
      expect(provider.messages[1].isUser, isFalse);
      expect(provider.messages[1].text, 'Có 1 phòng ở Đà Lạt.');
      expect(provider.messages[1].rooms.single.id, 7);
    });

    test('bỏ qua tin rỗng', () async {
      service.handler = (_) async => const ChatReply(reply: 'x', rooms: []);

      expect(await provider.send('   '), isFalse);
      expect(service.calls, isEmpty);
      expect(provider.messages, isEmpty);
    });

    test('lỗi: giữ tin của user, có errorMessage, thử lại được', () async {
      service.handler = (_) async => throw const ChatException(
        'Trợ lý AI đang bận, vui lòng thử lại sau.',
      );

      expect(await provider.send('Xin chào'), isFalse);
      expect(provider.messages, hasLength(1));
      expect(
        provider.errorMessage,
        'Trợ lý AI đang bận, vui lòng thử lại sau.',
      );

      service.handler = (_) async =>
          const ChatReply(reply: 'Chào bạn!', rooms: []);
      expect(await provider.retry(), isTrue);

      expect(provider.errorMessage, isNull);
      expect(provider.messages.map((m) => m.text), ['Xin chào', 'Chào bạn!']);
      expect(service.calls[1].map((m) => m.text), ['Xin chào']);
    });

    test('đang gửi thì không gửi thêm', () async {
      final completer = Completer<ChatReply>();
      service.handler = (_) => completer.future;

      final first = provider.send('Tin 1');
      expect(provider.isSending, isTrue);
      expect(await provider.send('Tin 2'), isFalse);

      completer.complete(const ChatReply(reply: 'ok', rooms: []));
      expect(await first, isTrue);
      expect(service.calls, hasLength(1));
    });

    test(
      'chỉ gửi tối đa 20 tin gần nhất và bắt đầu bằng tin của user',
      () async {
        service.handler = (_) async => const ChatReply(reply: 'ok', rooms: []);

        for (var i = 0; i < 12; i++) {
          await provider.send('Tin $i');
        }

        final lastHistory = service.calls.last;
        expect(lastHistory.length, lessThanOrEqualTo(chatHistoryLimit));
        expect(lastHistory.first.isUser, isTrue);
        expect(lastHistory.last.text, 'Tin 11');
      },
    );

    test('đăng xuất: xóa lịch sử và bỏ trả lời đến muộn', () async {
      final completer = Completer<ChatReply>();
      service.handler = (_) => completer.future;

      final pending = provider.send('Tin bí mật');
      provider.syncAuthSession(isAuthenticated: false);
      expect(provider.messages, isEmpty);

      completer.complete(const ChatReply(reply: 'Trả lời cũ', rooms: []));
      await pending;

      expect(provider.messages, isEmpty);
      expect(provider.isSending, isFalse);
    });

    test('đổi tài khoản: xóa lịch sử của tài khoản cũ', () async {
      service.handler = (_) async => const ChatReply(reply: 'ok', rooms: []);
      await provider.send('Tin của user 1');

      provider.syncAuthSession(isAuthenticated: true, userId: 2);

      expect(provider.messages, isEmpty);
    });
  });

  group('ChatService', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({
        accessTokenKey: 'access-token',
        refreshTokenKey: 'refresh-token',
      });
    });

    const history = [ChatMessage(role: ChatRole.user, text: 'Phòng ở Đà Lạt')];

    test('POST /ai/chat kèm Bearer token và parse reply + rooms', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return _jsonResponse({
          'status': 'success',
          'statusCode': 201,
          'data': {
            'reply': 'Có 1 phòng.',
            'rooms': [_roomJson],
          },
        }, 201);
      });

      final reply = await http.runWithClient(
        () => ChatService().sendMessage(history),
        () => client,
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, endsWith('/ai/chat'));
      expect(captured.headers['Authorization'], 'Bearer access-token');
      expect(jsonDecode(captured.body), {
        'messages': [
          {'role': 'user', 'text': 'Phòng ở Đà Lạt'},
        ],
      });
      expect(reply.reply, 'Có 1 phòng.');
      expect(reply.rooms.single.tenPhong, 'Villa Đồi Thông');
    });

    Future<ChatException> sendExpectingError(http.Response response) async {
      final client = MockClient((_) async => response);
      try {
        await http.runWithClient(
          () => ChatService().sendMessage(history),
          () => client,
        );
      } on ChatException catch (error) {
        return error;
      }
      fail('Phải ném ChatException');
    }

    test('429: hiện thông báo vượt giới hạn từ backend', () async {
      final error = await sendExpectingError(
        _jsonResponse({
          'statusCode': 429,
          'message':
              'Bạn đã hỏi quá nhiều trong thời gian ngắn, vui lòng thử lại sau ít phút.',
        }, 429),
      );

      expect(error.statusCode, 429);
      expect(error.message, contains('hỏi quá nhiều'));
    });

    test('503: hiện thông báo trợ lý đang bận', () async {
      final error = await sendExpectingError(
        _jsonResponse({
          'statusCode': 503,
          'message': 'Trợ lý AI đang bận, vui lòng thử lại sau.',
        }, 503),
      );

      expect(error.message, 'Trợ lý AI đang bận, vui lòng thử lại sau.');
    });

    test('500: không lộ lỗi kỹ thuật tiếng Anh', () async {
      final error = await sendExpectingError(
        _jsonResponse({
          'statusCode': 500,
          'message': 'Internal server error',
        }, 500),
      );

      expect(error.message, isNot(contains('Internal')));
    });
  });

  group('ChatScreen', () {
    testWidgets('bấm câu gợi ý → hiện tin, câu trả lời và thẻ phòng', (
      tester,
    ) async {
      final service = _FakeChatService()
        ..handler = (_) async => ChatReply(
          reply: 'Mình tìm được Villa Đồi Thông.',
          rooms: [RoomModel.fromJson(_roomJson)],
        );
      final provider = ChatProvider(chatService: service)
        ..syncAuthSession(isAuthenticated: true, userId: 1);

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: provider,
          child: const MaterialApp(home: ChatScreen()),
        ),
      );

      expect(find.text('Trợ lý Stayly'), findsOneWidget);
      expect(
        find.text('Tin nhắn được gửi tới Google Gemini để xử lý.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('chat_suggestion_0')));
      await tester.pumpAndSettle();

      expect(service.calls, hasLength(1));
      expect(find.text('Mình tìm được Villa Đồi Thông.'), findsOneWidget);
      expect(find.text('Villa Đồi Thông'), findsOneWidget);
    });

    testWidgets('gõ tin rồi bấm gửi; lỗi thì hiện banner thử lại', (
      tester,
    ) async {
      final service = _FakeChatService()
        ..handler = (_) async => throw const ChatException(
          'Trợ lý AI đang bận, vui lòng thử lại sau.',
        );
      final provider = ChatProvider(chatService: service)
        ..syncAuthSession(isAuthenticated: true, userId: 1);

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: provider,
          child: const MaterialApp(home: ChatScreen()),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Xin chào');
      await tester.tap(find.byTooltip('Gửi'));
      await tester.pumpAndSettle();

      expect(find.text('Xin chào'), findsOneWidget);
      expect(
        find.text('Trợ lý AI đang bận, vui lòng thử lại sau.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);
    });
  });
}
