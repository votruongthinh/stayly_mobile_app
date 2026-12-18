import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/auth/login_model.dart';
import 'package:app_stayly/models/auth/register_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/routes/app_router.dart';
import 'package:app_stayly/screens/admin/admin_screen.dart';
import 'package:app_stayly/screens/auth/login_screen.dart';
import 'package:app_stayly/screens/auth/register_screen.dart';
import 'package:app_stayly/screens/booking/payment_screen.dart';
import 'package:app_stayly/screens/home/home_screen.dart';
import 'package:app_stayly/screens/home/notifications_screen.dart';
import 'package:app_stayly/screens/host/host_bookings_screen.dart';
import 'package:app_stayly/screens/host/host_profile_screen.dart';
import 'package:app_stayly/screens/host/host_rooms_screen.dart';
import 'package:app_stayly/screens/host/host_screen.dart';
import 'package:app_stayly/screens/intro/onboarding_screen.dart';
import 'package:app_stayly/screens/splash_screen.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:app_stayly/widgets/common/stayly_logo.dart';
import 'package:app_stayly/widgets/common/stayly_svg_icon.dart';
import 'package:app_stayly/widgets/host_bottom_nav_shell.dart';
import 'package:app_stayly/widgets/user_bottom_nav_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _oldAccess = 'old-access';
const _oldRefresh = 'old-refresh';
const _newAccess = 'new-access';
const _newRefresh = 'new-refresh';

String _sessionJson({
  String access = _newAccess,
  String refresh = _newRefresh,
  int roleId = 2,
}) {
  return jsonEncode({
    'status': 'success',
    'statusCode': 201,
    'data': {
      'accessToken': access,
      'refreshToken': refresh,
      'user': {
        'id': 1,
        'name': 'Test User',
        'email': 'test@example.com',
        'roleId': roleId,
        'avatar': null,
      },
    },
  });
}

// Response JSON dùng UTF-8 như backend thật (mặc định của http.Response là
// latin1, sẽ lỗi với tiếng Việt).
http.Response _jsonResponse(Object body, int statusCode) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Future<T> _withHttp<T>(MockClient client, Future<T> Function() body) {
  return http.runWithClient(body, () => client);
}

void _seedTokens() {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: _oldAccess,
    refreshTokenKey: _oldRefresh,
    onboardingCompleteKey: 'true',
  });
}

Future<void> _waitInitialized(AuthProvider provider) async {
  for (var i = 0; i < 300 && provider.isInitializing; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

Future<void> _pump() => Future<void>.delayed(const Duration(milliseconds: 50));

MockClient _roleClient(int roleId) {
  return MockClient((req) async {
    if (req.url.path.endsWith('/auth/logout')) {
      return http.Response('true', 201);
    }
    return http.Response(_sessionJson(roleId: roleId), 201);
  });
}

AuthProvider _createProvider(MockClient client) {
  return http.runWithClient(() => AuthProvider(), () => client);
}

GoRouter _pumpedRouter(AuthProvider provider) => AppRouter(provider).router;

Future<void> _pumpApp(
  WidgetTester tester,
  AuthProvider provider,
  GoRouter router,
) {
  return tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: provider,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

Future<void> _settle(WidgetTester tester, AuthProvider provider) async {
  for (var i = 0; i < 50 && provider.isInitializing; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _goTo(WidgetTester tester, GoRouter router, String path) async {
  router.go(path);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Storage giả cho phép mô phỏng lỗi khi xóa key.
class _FlakyRemoveMap extends MapBase<String, String> {
  _FlakyRemoveMap(Map<String, String> initial) : _inner = Map.of(initial);

  final Map<String, String> _inner;
  int removeFailures = 0;

  @override
  String? operator [](Object? key) => _inner[key];

  @override
  void operator []=(String key, String value) => _inner[key] = value;

  @override
  void clear() => _inner.clear();

  @override
  Iterable<String> get keys => _inner.keys;

  @override
  String? remove(Object? key) {
    if (removeFailures > 0) {
      removeFailures--;
      throw StateError('storage failure');
    }
    return _inner.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int sessionExpiredCalls;

  setUp(() {
    sessionExpiredCalls = 0;
    AuthService.onSessionExpired = () => sessionExpiredCalls++;
    _seedTokens();
  });

  group('AuthService timeout (P0-1)', () {
    Future<Object?> errorAfterHang(
      WidgetTester tester,
      Future<Object?> Function() call,
    ) async {
      final hang = Completer<http.Response>();
      Object? error;
      await http.runWithClient(() async {
        unawaited(call().then((_) => null, onError: (Object e) => error = e));
        await tester.pump(const Duration(seconds: 16));
      }, () => MockClient((_) => hang.future));
      return error;
    }

    final isTimeout = isA<AuthException>()
        .having((e) => e.statusCode, 'statusCode', isNull)
        .having((e) => e.message, 'message', contains('quá thời gian'));

    testWidgets('login treo → báo lỗi quá thời gian, không kẹt', (
      tester,
    ) async {
      final error = await errorAfterHang(
        tester,
        () =>
            AuthService.login(const LoginModel(email: 'a@b.vn', password: 'x')),
      );
      expect(error, isTimeout);
    });

    testWidgets('register treo → báo lỗi quá thời gian', (tester) async {
      final error = await errorAfterHang(
        tester,
        () => AuthService.register(
          RegisterModel(
            name: 'A',
            email: 'a@b.vn',
            password: 'x',
            phone: '0912345678',
            birthDay: DateTime(2000),
            gender: true,
          ),
        ),
      );
      expect(error, isTimeout);
    });

    testWidgets(
      'refresh-token treo → báo lỗi quá thời gian (splash không kẹt)',
      (tester) async {
        final error = await errorAfterHang(
          tester,
          () => AuthService.refreshToken(
            accessToken: _oldAccess,
            refreshToken: _oldRefresh,
          ),
        );
        expect(error, isTimeout);
      },
    );
  });

  group('AuthService.authorizedSend', () {
    test('gắn Bearer token và không refresh khi token còn hạn', () async {
      var refreshCalls = 0;
      final client = MockClient((_) async {
        refreshCalls++;
        return http.Response(_sessionJson(), 201);
      });
      final seenHeaders = <Map<String, String>>[];

      final res = await _withHttp(client, () {
        return AuthService.authorizedSend((headers) async {
          seenHeaders.add(headers);
          return http.Response('ok', 200);
        });
      });

      expect(res.statusCode, 200);
      expect(refreshCalls, 0);
      expect(seenHeaders, hasLength(1));
      expect(seenHeaders.single['Authorization'], 'Bearer $_oldAccess');
      expect(sessionExpiredCalls, 0);
    });

    test(
      '403 (token hết hạn) → refresh 1 lần, lưu token mới, retry 1 lần',
      () async {
        http.Request? refreshRequest;
        final client = MockClient((req) async {
          refreshRequest = req;
          return http.Response(_sessionJson(), 201);
        });
        final sentTokens = <String>[];

        final res = await _withHttp(client, () {
          return AuthService.authorizedSend((headers) async {
            final auth = headers['Authorization']!;
            sentTokens.add(auth);
            return http.Response('', auth == 'Bearer $_oldAccess' ? 403 : 200);
          });
        });

        expect(res.statusCode, 200);
        expect(sentTokens, ['Bearer $_oldAccess', 'Bearer $_newAccess']);

        expect(refreshRequest!.method, 'POST');
        expect(refreshRequest!.url.path, endsWith('/auth/refresh-token'));
        expect(jsonDecode(refreshRequest!.body), {
          'accessToken': _oldAccess,
          'refreshToken': _oldRefresh,
        });

        final tokens = await readAuthTokens();
        expect(tokens.accessToken, _newAccess);
        expect(tokens.refreshToken, _newRefresh);
        expect(sessionExpiredCalls, 0);
      },
    );

    test('401 cũng kích hoạt refresh', () async {
      final client = MockClient(
        (_) async => http.Response(_sessionJson(), 201),
      );
      final sentTokens = <String>[];

      final res = await _withHttp(client, () {
        return AuthService.authorizedSend((headers) async {
          final auth = headers['Authorization']!;
          sentTokens.add(auth);
          return http.Response('', auth == 'Bearer $_oldAccess' ? 401 : 200);
        });
      });

      expect(res.statusCode, 200);
      expect(sentTokens, ['Bearer $_oldAccess', 'Bearer $_newAccess']);
    });

    test('nhiều request hết hạn cùng lúc → chỉ refresh 1 lần', () async {
      var refreshCalls = 0;
      final client = MockClient((_) async {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response(_sessionJson(), 201);
      });
      var sendCalls = 0;

      Future<http.Response> send(Map<String, String> headers) async {
        sendCalls++;
        final expired = headers['Authorization'] == 'Bearer $_oldAccess';
        return http.Response('', expired ? 403 : 200);
      }

      final results = await _withHttp(client, () {
        return Future.wait([
          AuthService.authorizedSend(send),
          AuthService.authorizedSend(send),
          AuthService.authorizedSend(send),
        ]);
      });

      expect(results.map((r) => r.statusCode), [200, 200, 200]);
      expect(refreshCalls, 1);
      expect(sendCalls, 6);
    });

    test(
      '403 phân quyền thật (vẫn 403 sau retry) → không xóa phiên, retry đúng 1 lần',
      () async {
        final client = MockClient(
          (_) async => http.Response(_sessionJson(), 201),
        );
        var sendCalls = 0;

        final res = await _withHttp(client, () {
          return AuthService.authorizedSend((headers) async {
            sendCalls++;
            return http.Response('', 403);
          });
        });

        expect(res.statusCode, 403);
        expect(sendCalls, 2);
        expect(sessionExpiredCalls, 0);
        expect((await readAuthTokens()).accessToken, _newAccess);
      },
    );

    test(
      'vẫn 401 sau khi refresh → báo phiên hết hạn, không lặp vô hạn',
      () async {
        final client = MockClient(
          (_) async => http.Response(_sessionJson(), 201),
        );
        var sendCalls = 0;

        final res = await _withHttp(client, () {
          return AuthService.authorizedSend((headers) async {
            sendCalls++;
            return http.Response('', 401);
          });
        });

        expect(res.statusCode, 401);
        expect(sendCalls, 2);
        expect(sessionExpiredCalls, 1);
      },
    );

    test(
      'backend từ chối refresh → báo phiên hết hạn và ném AuthException',
      () async {
        final client = MockClient(
          (_) async => _jsonResponse({'message': 'Token không hợp lệ'}, 401),
        );
        var sendCalls = 0;

        await expectLater(
          _withHttp(client, () {
            return AuthService.authorizedSend((headers) async {
              sendCalls++;
              return http.Response('', 403);
            });
          }),
          throwsA(
            isA<AuthException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );

        expect(sendCalls, 1);
        expect(sessionExpiredCalls, 1);
      },
    );

    test(
      'P0-8 – refresh gặp 503 → ném lỗi nhưng không báo phiên hết hạn',
      () async {
        final client = MockClient(
          (_) async => _jsonResponse({'message': 'Bad gateway'}, 503),
        );

        await expectLater(
          _withHttp(client, () {
            return AuthService.authorizedSend((headers) async {
              return http.Response('', 403);
            });
          }),
          throwsA(isA<AuthException>()),
        );

        expect(sessionExpiredCalls, 0);
        expect((await readAuthTokens()).accessToken, _oldAccess);
      },
    );

    test('lỗi mạng khi refresh → giữ token, không báo phiên hết hạn', () async {
      final client = MockClient(
        (_) async => throw http.ClientException('offline'),
      );

      await expectLater(
        _withHttp(client, () {
          return AuthService.authorizedSend((headers) async {
            return http.Response('', 403);
          });
        }),
        throwsA(
          isA<AuthException>().having(
            (e) => e.statusCode,
            'statusCode',
            isNull,
          ),
        ),
      );

      expect(sessionExpiredCalls, 0);
      final tokens = await readAuthTokens();
      expect(tokens.accessToken, _oldAccess);
      expect(tokens.refreshToken, _oldRefresh);
    });

    test(
      'không có token trong storage → báo phiên hết hạn, không gửi request',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        var sendCalls = 0;

        await expectLater(
          AuthService.authorizedSend((headers) async {
            sendCalls++;
            return http.Response('', 200);
          }),
          throwsA(
            isA<AuthException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );

        expect(sendCalls, 0);
        expect(sessionExpiredCalls, 1);
      },
    );

    test(
      'sau một lần refresh lỗi, lần gọi sau vẫn refresh được (không kẹt in-flight)',
      () async {
        var attempt = 0;
        final client = MockClient((_) async {
          attempt++;
          if (attempt == 1) throw http.ClientException('offline');
          return http.Response(_sessionJson(), 201);
        });

        Future<http.Response> send(Map<String, String> headers) async {
          final expired = headers['Authorization'] == 'Bearer $_oldAccess';
          return http.Response('', expired ? 403 : 200);
        }

        await _withHttp(client, () async {
          await expectLater(
            AuthService.authorizedSend(send),
            throwsA(isA<AuthException>()),
          );
          final res = await AuthService.authorizedSend(send);
          expect(res.statusCode, 200);
        });

        expect(attempt, 2);
      },
    );
  });

  group('AuthProvider khôi phục phiên khi mở app', () {
    test('không có token → unauthenticated, không gọi API', () async {
      FlutterSecureStorage.setMockInitialValues({
        onboardingCompleteKey: 'true',
      });
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(_sessionJson(), 201);
      });

      final provider = await _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });

      expect(provider.status, AuthStatus.unauthenticated);
      expect(calls, 0);
    });

    test('refresh thành công → tự đăng nhập lại và cập nhật token', () async {
      final client = MockClient(
        (_) async => http.Response(_sessionJson(), 201),
      );

      final provider = await _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });

      expect(provider.isAuthenticated, isTrue);
      expect(provider.user?.name, 'Test User');
      final tokens = await readAuthTokens();
      expect(tokens.accessToken, _newAccess);
      expect(tokens.refreshToken, _newRefresh);
    });

    for (final code in [500, 502, 503]) {
      test(
        'P0-8 – lỗi máy chủ khi refresh ($code) → unauthenticated nhưng GIỮ token',
        () async {
          final client = MockClient(
            (_) async => _jsonResponse({'message': 'lỗi'}, code),
          );

          final provider = await _withHttp(client, () async {
            final p = AuthProvider();
            await _waitInitialized(p);
            return p;
          });

          expect(provider.status, AuthStatus.unauthenticated);
          final tokens = await readAuthTokens();
          expect(tokens.accessToken, _oldAccess);
          expect(tokens.refreshToken, isNotNull);
        },
      );
    }

    for (final code in [400, 401, 403]) {
      test(
        'backend từ chối refresh ($code) → về unauthenticated và xóa token',
        () async {
          final client = MockClient(
            (_) async => _jsonResponse({'message': 'lỗi'}, code),
          );

          final provider = await _withHttp(client, () async {
            final p = AuthProvider();
            await _waitInitialized(p);
            return p;
          });

          expect(provider.status, AuthStatus.unauthenticated);
          final tokens = await readAuthTokens();
          expect(tokens.accessToken, isNull);
          expect(tokens.refreshToken, isNull);
        },
      );
    }

    test('mất mạng khi mở app → unauthenticated nhưng GIỮ token', () async {
      final client = MockClient(
        (_) async => throw http.ClientException('offline'),
      );

      final provider = await _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });

      expect(provider.status, AuthStatus.unauthenticated);
      final tokens = await readAuthTokens();
      expect(tokens.accessToken, _oldAccess);
      expect(tokens.refreshToken, _oldRefresh);
    });

    test(
      'phiên hết hạn trong lúc dùng app → xóa token và về unauthenticated',
      () async {
        final client = MockClient(
          (_) async => http.Response(_sessionJson(), 201),
        );

        final provider = await _withHttp(client, () async {
          final p = AuthProvider();
          await _waitInitialized(p);
          return p;
        });
        expect(provider.isAuthenticated, isTrue);

        var notified = 0;
        provider.addListener(() => notified++);
        AuthService.onSessionExpired!.call();
        await _pump();

        expect(provider.status, AuthStatus.unauthenticated);
        expect(provider.user, isNull);
        expect(notified, greaterThan(0));
        final tokens = await readAuthTokens();
        expect(tokens.accessToken, isNull);
        expect(tokens.refreshToken, isNull);
      },
    );
  });

  group('Đăng xuất', () {
    test('đăng xuất cục bộ ngay, không chờ API logout của Backend', () async {
      var logoutFinished = false;
      String? logoutAuthHeader;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/logout')) {
          logoutAuthHeader = req.headers['Authorization'];
          await Future<void>.delayed(const Duration(milliseconds: 300));
          logoutFinished = true;
          return http.Response('true', 201);
        }
        return http.Response(_sessionJson(), 201);
      });

      await _withHttp(client, () async {
        final provider = AuthProvider();
        await _waitInitialized(provider);
        expect(provider.isAuthenticated, isTrue);

        final ok = await provider.logout();

        expect(ok, isTrue);
        expect(logoutFinished, isFalse);
        expect(provider.status, AuthStatus.unauthenticated);
        expect(provider.user, isNull);
        final tokens = await readAuthTokens();
        expect(tokens.accessToken, isNull);
        expect(tokens.refreshToken, isNull);

        await Future<void>.delayed(const Duration(milliseconds: 500));
        expect(logoutFinished, isTrue);
        expect(logoutAuthHeader, 'Bearer $_newAccess');
      });
    });

    test(
      'Backend lỗi hoặc mất mạng khi logout → vẫn đăng xuất thành công',
      () async {
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/auth/logout')) {
            throw http.ClientException('offline');
          }
          return http.Response(_sessionJson(), 201);
        });

        await _withHttp(client, () async {
          final provider = AuthProvider();
          await _waitInitialized(provider);

          expect(await provider.logout(), isTrue);
          await _pump();

          expect(provider.status, AuthStatus.unauthenticated);
          expect((await readAuthTokens()).accessToken, isNull);
        });
      },
    );

    test(
      'đăng xuất khi refresh đang chạy → token mới không bị ghi lại',
      () async {
        var refreshCalls = 0;
        final refreshStarted = Completer<void>();
        final refreshGate = Completer<void>();
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/auth/logout')) {
            return http.Response('true', 201);
          }
          refreshCalls++;
          if (refreshCalls == 1) {
            return http.Response(
              _sessionJson(access: 'a1', refresh: 'r1'),
              201,
            );
          }
          refreshStarted.complete();
          await refreshGate.future;
          return http.Response(_sessionJson(access: 'a2', refresh: 'r2'), 201);
        });

        await _withHttp(client, () async {
          final provider = AuthProvider();
          await _waitInitialized(provider);
          expect(provider.isAuthenticated, isTrue);

          final pending = AuthService.authorizedSend((headers) async {
            final expired = headers['Authorization'] == 'Bearer a1';
            return http.Response('', expired ? 403 : 200);
          }).then<Object?>((r) => r, onError: (Object e) => e);
          await refreshStarted.future;

          expect(await provider.logout(), isTrue);

          refreshGate.complete();
          final outcome = await pending;

          expect(outcome, isA<AuthException>());
          final tokens = await readAuthTokens();
          expect(tokens.accessToken, isNull);
          expect(tokens.refreshToken, isNull);
          expect(provider.status, AuthStatus.unauthenticated);
        });
      },
    );

    test(
      'đăng xuất khi refresh đang chạy → không báo hết hạn, không retry',
      () async {
        final started = Completer<void>();
        final gate = Completer<void>();
        final client = MockClient((_) async {
          started.complete();
          await gate.future;
          return http.Response(_sessionJson(), 201);
        });
        var sendCalls = 0;

        await _withHttp(client, () async {
          final pending = AuthService.authorizedSend((headers) async {
            sendCalls++;
            return http.Response('', 403);
          }).then<Object?>((r) => r, onError: (Object e) => e);
          await started.future;

          AuthService.endSession();
          await deleteAuthTokens();
          gate.complete();

          final outcome = await pending;
          expect(outcome, isA<AuthException>());
          expect((outcome as AuthException).statusCode, 401);
        });

        expect(sendCalls, 1);
        expect(sessionExpiredCalls, 0);
        expect((await readAuthTokens()).accessToken, isNull);
      },
    );

    test('xóa token lỗi → thử lại 1 lần rồi vẫn đăng xuất được', () async {
      final data = _FlakyRemoveMap({
        accessTokenKey: _oldAccess,
        refreshTokenKey: _oldRefresh,
        onboardingCompleteKey: 'true',
      });
      FlutterSecureStorage.setMockInitialValues(data);
      final client = MockClient(
        (_) async => http.Response(_sessionJson(), 201),
      );

      await _withHttp(client, () async {
        final provider = AuthProvider();
        await _waitInitialized(provider);

        data.removeFailures = 1;
        expect(await provider.logout(), isTrue);

        expect(provider.status, AuthStatus.unauthenticated);
        expect((await readAuthTokens()).accessToken, isNull);
      });
    });

    test(
      'xóa token lỗi liên tục → báo lỗi, giữ đăng nhập, không gọi API logout',
      () async {
        final data = _FlakyRemoveMap({
          accessTokenKey: _oldAccess,
          refreshTokenKey: _oldRefresh,
          onboardingCompleteKey: 'true',
        });
        FlutterSecureStorage.setMockInitialValues(data);
        var logoutCalls = 0;
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/auth/logout')) {
            logoutCalls++;
            return http.Response('true', 201);
          }
          return http.Response(_sessionJson(), 201);
        });

        await _withHttp(client, () async {
          final provider = AuthProvider();
          await _waitInitialized(provider);

          data.removeFailures = 100;
          expect(await provider.logout(), isFalse);
          await _pump();

          expect(provider.isAuthenticated, isTrue);
          expect(provider.errorMessage, isNotNull);
          expect(provider.isLoading, isFalse);
          expect(logoutCalls, 0);
          expect((await readAuthTokens()).accessToken, _newAccess);

          data.removeFailures = 0;
          expect(await provider.logout(), isTrue);
          await _pump();

          expect(provider.status, AuthStatus.unauthenticated);
          expect((await readAuthTokens()).accessToken, isNull);
          expect(logoutCalls, 1);
        });
      },
    );
  });

  group('Phân quyền theo vai trò (AuthProvider)', () {
    final cases = <({int roleId, bool admin, bool host, String route})>[
      (roleId: 1, admin: true, host: false, route: '/admin'),
      (roleId: 2, admin: false, host: false, route: '/home'),
      (roleId: 3, admin: false, host: true, route: '/host'),
      (roleId: 99, admin: false, host: false, route: '/home'),
    ];

    for (final c in cases) {
      test('roleId ${c.roleId} → trang đích ${c.route}', () async {
        final provider = await _withHttp(_roleClient(c.roleId), () async {
          final p = AuthProvider();
          await _waitInitialized(p);
          return p;
        });

        expect(provider.isAuthenticated, isTrue);
        expect(provider.isAdmin, c.admin);
        expect(provider.isHost, c.host);
        expect(provider.homeRoute, c.route);
      });
    }

    test('chưa đăng nhập → không có quyền nào', () async {
      FlutterSecureStorage.setMockInitialValues({
        onboardingCompleteKey: 'true',
      });

      final provider = await _withHttp(_roleClient(1), () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });

      expect(provider.isAuthenticated, isFalse);
      expect(provider.isAdmin, isFalse);
      expect(provider.isHost, isFalse);
    });

    test('đăng xuất → role bị xóa khỏi trạng thái phiên', () async {
      final provider = await _withHttp(_roleClient(1), () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });
      expect(provider.isAdmin, isTrue);

      await _withHttp(_roleClient(1), () => provider.logout());

      expect(provider.user, isNull);
      expect(provider.isAdmin, isFalse);
      expect(provider.isHost, isFalse);
    });

    test('phiên hết hạn → role bị xóa khỏi trạng thái phiên', () async {
      final provider = await _withHttp(_roleClient(3), () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });
      expect(provider.isHost, isTrue);

      AuthService.onSessionExpired!.call();
      await _pump();

      expect(provider.isHost, isFalse);
      expect(provider.user, isNull);
    });

    test('role đổi ở Backend → lần khôi phục phiên sau lấy role mới', () async {
      var roleId = 2;
      final client = MockClient(
        (_) async => http.Response(_sessionJson(roleId: roleId), 201),
      );

      final first = await _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });
      expect(first.homeRoute, '/home');

      roleId = 3;
      final second = await _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        return p;
      });
      expect(second.homeRoute, '/host');
    });
  });

  group('Điều hướng theo vai trò (GoRouter)', () {
    testWidgets('Admin → /admin, không vào được /home và /host', (
      tester,
    ) async {
      final provider = _createProvider(_roleClient(1));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);

      expect(find.byType(AdminScreen), findsOneWidget);

      await _goTo(tester, router, '/home');
      expect(find.byType(AdminScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      await _goTo(tester, router, '/host');
      expect(find.byType(AdminScreen), findsOneWidget);
      expect(find.byType(HostScreen), findsNothing);
    });

    testWidgets('Host → /host, không vào được /home và /admin', (tester) async {
      final provider = _createProvider(_roleClient(3));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);

      expect(find.byType(HostScreen), findsOneWidget);

      await _goTo(tester, router, '/home');
      expect(find.byType(HostScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      await _goTo(tester, router, '/admin');
      expect(find.byType(HostScreen), findsOneWidget);
      expect(find.byType(AdminScreen), findsNothing);
    });

    testWidgets('User → /home, không vào được /host và /admin', (tester) async {
      final provider = _createProvider(_roleClient(2));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);

      expect(find.byType(HomeScreen), findsOneWidget);

      await _goTo(tester, router, '/admin');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AdminScreen), findsNothing);

      await _goTo(tester, router, '/host');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(HostScreen), findsNothing);
    });

    testWidgets('role không xác định → /home, không vào được /admin', (
      tester,
    ) async {
      final provider = _createProvider(_roleClient(99));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);

      expect(find.byType(HomeScreen), findsOneWidget);

      await _goTo(tester, router, '/admin');
      expect(find.byType(AdminScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('chưa đăng nhập → /login, không vào được /admin và /host', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({
        onboardingCompleteKey: 'true',
      });
      final provider = _createProvider(_roleClient(1));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);

      expect(find.byType(LoginScreen), findsOneWidget);

      await _goTo(tester, router, '/admin');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AdminScreen), findsNothing);

      await _goTo(tester, router, '/host');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HostScreen), findsNothing);
    });

    testWidgets('đang khôi phục phiên → giữ ở splash, không điều hướng sớm', (
      tester,
    ) async {
      final gate = Completer<void>();
      final client = MockClient((_) async {
        await gate.future;
        return http.Response(_sessionJson(roleId: 1), 201);
      });
      final provider = _createProvider(client);
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SplashScreen), findsOneWidget);

      await _goTo(tester, router, '/admin');
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(AdminScreen), findsNothing);

      gate.complete();
      await _settle(tester, provider);

      expect(find.byType(AdminScreen), findsOneWidget);
    });

    group('Mở link màn thanh toán lúc đang khôi phục phiên', () {
      Future<GoRouter> openDeepLinkDuringRestore(
        WidgetTester tester,
        int roleId,
      ) async {
        final gate = Completer<void>();
        final client = MockClient((_) async {
          await gate.future;
          return http.Response(_sessionJson(roleId: roleId), 201);
        });
        final provider = _createProvider(client);
        final router = _pumpedRouter(provider);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: provider),
              ChangeNotifierProvider(create: (_) => PaymentProvider()),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        await _goTo(tester, router, '/home/bookings/12/payment');
        expect(find.byType(SplashScreen), findsOneWidget);

        gate.complete();
        await _settle(tester, provider);
        return router;
      }

      testWidgets('User: không giữ đích, về trang chủ', (tester) async {
        final router = await openDeepLinkDuringRestore(tester, 2);

        expect(find.byType(PaymentScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
      });

      testWidgets('Host: không bị đưa vào khu /home của khách', (tester) async {
        await openDeepLinkDuringRestore(tester, 3);

        expect(find.byType(HostScreen), findsOneWidget);
        expect(find.byType(PaymentScreen), findsNothing);
      });
    });

    testWidgets('Admin đăng xuất → về /login và role bị xóa', (tester) async {
      final provider = _createProvider(_roleClient(1));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);
      expect(find.byType(AdminScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Tài khoản quản trị'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Đăng xuất'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Đăng xuất').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(provider.isAdmin, isFalse);
      expect(provider.user, isNull);
    });

    testWidgets('Host đăng xuất thất bại → hiện SnackBar, vẫn ở /host', (
      tester,
    ) async {
      final data = _FlakyRemoveMap({
        accessTokenKey: _oldAccess,
        refreshTokenKey: _oldRefresh,
        onboardingCompleteKey: 'true',
      });
      FlutterSecureStorage.setMockInitialValues(data);
      final provider = _createProvider(_roleClient(3));
      final router = _pumpedRouter(provider);
      await _pumpApp(tester, provider, router);
      await _settle(tester, provider);
      expect(find.byType(HostScreen), findsOneWidget);

      await _goTo(tester, router, '/host/profile');
      data.removeFailures = 100;
      final logoutButton = find.text('Đăng xuất');
      await tester.scrollUntilVisible(
        logoutButton,
        300,
        scrollable: find
            .descendant(
              of: find.byType(HostProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(logoutButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(HostProfileScreen), findsOneWidget);
      expect(
        find.text('Không thể đăng xuất. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(provider.isHost, isTrue);
    });

    testWidgets(
      'Host chuyển đổi 4 tab BottomNavigationBar và giữ cấu trúc Shell',
      (tester) async {
        final provider = _createProvider(_roleClient(3));
        final router = _pumpedRouter(provider);
        await _pumpApp(tester, provider, router);
        await _settle(tester, provider);

        expect(find.byType(HostBottomNavShell), findsOneWidget);
        expect(find.byType(HostScreen), findsOneWidget);

        final navBar = find.byKey(const ValueKey('stayly_bottom_nav'));

        await tester.tap(
          find.descendant(of: navBar, matching: find.byTooltip('Phòng')),
        );
        await _settle(tester, provider);
        expect(find.byType(HostRoomsScreen), findsOneWidget);
        expect(find.text('Phòng của tôi'), findsWidgets);

        await tester.tap(
          find.descendant(of: navBar, matching: find.byTooltip('Đặt phòng')),
        );
        await _settle(tester, provider);
        expect(find.byType(HostBookingsScreen), findsOneWidget);

        await tester.tap(
          find.descendant(of: navBar, matching: find.byTooltip('Cá nhân')),
        );
        await _settle(tester, provider);
        expect(find.byType(HostProfileScreen), findsOneWidget);

        await tester.tap(
          find.descendant(of: navBar, matching: find.byTooltip('Tổng quan')),
        );
        await _settle(tester, provider);
        expect(find.byType(HostScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Host mở được /host/notifications, User và Admin bị chặn về khu vực riêng',
      (tester) async {
        final hostProvider = _createProvider(_roleClient(3));
        final hostRouter = _pumpedRouter(hostProvider);
        await _pumpApp(tester, hostProvider, hostRouter);
        await _settle(tester, hostProvider);

        await tester.tap(find.byTooltip('Thông báo'));
        await _settle(tester, hostProvider);
        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('stayly_bottom_nav')), findsNothing);

        final userProvider = _createProvider(_roleClient(2));
        final userRouter = _pumpedRouter(userProvider);
        await _pumpApp(tester, userProvider, userRouter);
        await _settle(tester, userProvider);

        await _goTo(tester, userRouter, '/host/notifications');
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(NotificationsScreen), findsNothing);
      },
    );

    testWidgets(
      'Thu hồi quyền Host trong phiên đang chạy → GoRouter tự chuyển về /home',
      (tester) async {
        final provider = _createProvider(_roleClient(3));
        final router = _pumpedRouter(provider);
        await _pumpApp(tester, provider, router);
        await _settle(tester, provider);
        expect(find.byType(HostScreen), findsOneWidget);

        provider.syncUserProfile(roleId: 2);
        await _settle(tester, provider);

        expect(provider.isHost, isFalse);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(HostScreen), findsNothing);
      },
    );
  });

  group('AuthProvider.register', () {
    final data = RegisterModel(
      name: 'Test',
      email: 'test@example.com',
      password: 'Abcdef1!',
      phone: '0900000000',
      birthDay: DateTime(2000, 1, 1),
      gender: true,
    );

    Future<({bool ok, AuthProvider provider})> run(MockClient client) {
      FlutterSecureStorage.setMockInitialValues({
        onboardingCompleteKey: 'true',
      });
      return _withHttp(client, () async {
        final p = AuthProvider();
        await _waitInitialized(p);
        final ok = await p.register(data);
        return (ok: ok, provider: p);
      });
    }

    test('backend trả data=true → đăng ký thành công', () async {
      final result = await run(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'status': 'success', 'statusCode': 201, 'data': true}),
            201,
          ),
        ),
      );

      expect(result.ok, isTrue);
      expect(result.provider.status, AuthStatus.unauthenticated);
      expect(result.provider.errorMessage, isNull);
    });

    test('backend trả data=false → đăng ký thất bại', () async {
      final result = await run(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'status': 'success', 'statusCode': 201, 'data': false}),
            201,
          ),
        ),
      );

      expect(result.ok, isFalse);
      expect(result.provider.status, AuthStatus.error);
    });

    test('backend trả lỗi 400 → hiển thị message từ backend', () async {
      final result = await run(
        MockClient(
          (_) async => _jsonResponse({
            'message': 'Người dùng đã tồn tại, vui lòng đăng nhập',
          }, 400),
        ),
      );

      expect(result.ok, isFalse);
      expect(
        result.provider.errorMessage,
        'Người dùng đã tồn tại, vui lòng đăng nhập',
      );
    });
  });

  group('Stayly branding, loading splash & Chuyến đi SVG icon', () {
    testWidgets(
      'SplashScreen, LoginScreen, RegisterScreen và OnboardingScreen đều hiển thị StaylyLogo',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          onboardingCompleteKey: 'true',
        });
        final auth = _createProvider(_roleClient(2));
        await tester.pump();
        for (var i = 0; i < 50 && auth.isInitializing; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(home: SplashScreen()),
          ),
        );
        await tester.pump();
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(StaylyLogo), findsOneWidget);
        expect(find.byIcon(Icons.home_work_rounded), findsNothing);
        expect(StaylyLogo.assetPath, 'assets/logo/stayly_app_logo.png');

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pump();
        final loginImg = tester.widget<Image>(find.byType(Image));
        await tester.runAsync(
          () => precacheImage(
            loginImg.image,
            tester.element(find.byType(StaylyLogo)),
          ),
        );
        await tester.pump();
        expect(find.byType(StaylyBrandHeader), findsOneWidget);
        expect(find.byType(StaylyLogo), findsOneWidget);
        expect(find.text('S'), findsNothing);
        expect(find.byType(StaylySvgIcon), findsNothing);
        expect(find.byIcon(Icons.home_work_rounded), findsNothing);

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(home: RegisterScreen()),
          ),
        );
        await tester.pump();
        final registerImg = tester.widget<Image>(find.byType(Image));
        await tester.runAsync(
          () => precacheImage(
            registerImg.image,
            tester.element(find.byType(StaylyLogo)),
          ),
        );
        await tester.pump();
        expect(find.byType(StaylyBrandHeader), findsOneWidget);
        expect(find.byType(StaylyLogo), findsOneWidget);
        expect(find.text('S'), findsNothing);
        expect(find.byType(StaylySvgIcon), findsNothing);
        expect(find.byIcon(Icons.home_work_rounded), findsNothing);

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(home: OnboardingScreen()),
          ),
        );
        await tester.pump();
        expect(find.byType(StaylyLogo), findsOneWidget);
        expect(find.byIcon(Icons.home_work_rounded), findsNothing);
      },
    );

    testWidgets(
      'OnboardingScreen không tràn layout ở 360/390/430 và giữ luồng Quay lại/Tiếp tục/Bắt đầu',
      (tester) async {
        final auth = _createProvider(_roleClient(2));
        await tester.pump();
        for (var i = 0; i < 50 && auth.isInitializing; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        addTearDown(tester.view.reset);

        for (final size in const [
          Size(360, 640),
          Size(390, 844),
          Size(430, 932),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthProvider>.value(
              value: auth,
              child: MaterialApp(
                key: ValueKey(size),
                home: const OnboardingScreen(),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 600));
          expect(tester.takeException(), isNull);

          final back = find.widgetWithIcon(
            IconButton,
            Icons.arrow_back_rounded,
          );
          expect(tester.widget<IconButton>(back).onPressed, isNull);

          await tester.tap(find.byTooltip('Tiếp tục'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          expect(find.text('Chọn nơi ở theo cách của bạn'), findsOneWidget);
          expect(find.text('Glory Hotel'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is ResizeImage &&
                  (widget.image as ResizeImage).imageProvider ==
                      const AssetImage(
                        'assets/images/onboarding_glory_hotel.jpg',
                      ),
            ),
            findsOneWidget,
          );
          expect(tester.widget<IconButton>(back).onPressed, isNotNull);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byTooltip('Tiếp tục'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          expect(find.text('Bắt đầu'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'LoginScreen hiển thị StaylyBrandLoadingOverlay có logo Stayly khi đang đăng nhập',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          onboardingCompleteKey: 'true',
        });
        final gate = Completer<void>();
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/auth/login')) {
            await gate.future;
            return http.Response(_sessionJson(roleId: 2), 201);
          }
          return http.Response('[]', 200);
        });
        final auth = _createProvider(client);
        final router = _pumpedRouter(auth);

        await _withHttp(client, () async {
          await _pumpApp(tester, auth, router);
          await _settle(tester, auth);
          expect(find.byType(LoginScreen), findsOneWidget);

          await tester.enterText(
            find.byType(TextFormField).first,
            'guest@stayly.vn',
          );
          await tester.enterText(find.byType(TextFormField).last, 'Secret123!');
          await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
          await tester.pump();

          expect(find.byType(StaylyBrandLoadingOverlay), findsOneWidget);
          expect(find.text('Đang đăng nhập vào Stayly...'), findsOneWidget);
          expect(find.byType(StaylyLogo), findsNWidgets(2));

          gate.complete();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.byType(HomeScreen), findsOneWidget);
        });
      },
    );

    testWidgets(
      'UserBottomNavShell dùng icon vali cho tab Chuyến đi và đổi màu #D70466 khi chọn',
      (tester) async {
        final client = MockClient((req) async {
          if (req.url.path.contains('/auth/')) {
            return http.Response(_sessionJson(roleId: 2), 201);
          }
          return http.Response(
            jsonEncode({'status': 'success', 'statusCode': 200, 'data': []}),
            200,
          );
        });
        final auth = _createProvider(client);
        final bookingProvider = BookingProvider();
        final router = _pumpedRouter(auth);

        await _withHttp(client, () async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await _settle(tester, auth);
          expect(find.byType(UserBottomNavShell), findsOneWidget);
          expect(find.text('Trang chủ'), findsOneWidget);
          expect(find.text('Chuyến đi'), findsNothing);
          for (final label in const [
            'Trang chủ',
            'Chuyến đi',
            'Trợ lý AI',
            'Voucher',
            'Hồ sơ',
          ]) {
            expect(find.byTooltip(label), findsOneWidget);
          }
          final unselectedIcon = tester.widget<Icon>(
            find.byIcon(Icons.luggage_outlined),
          );
          expect(unselectedIcon.color, isNull);

          await tester.tap(
            find.descendant(
              of: find.byKey(const ValueKey('stayly_bottom_nav')),
              matching: find.byTooltip('Chuyến đi'),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));

          final selectedIcon = tester.widget<Icon>(find.byIcon(Icons.luggage));
          expect(selectedIcon.color, AppColors.primary);
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('stayly_bottom_nav')),
              matching: find.text('Chuyến đi'),
            ),
            findsOneWidget,
          );
          expect(find.text('Phòng đã lưu'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      },
    );

    testWidgets(
      'AuthProvider với minimumSplashDuration giữ SplashScreen trước Login/Home và sau Onboarding, không rò rỉ Timer',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({});
        final auth = http.runWithClient(
          () => AuthProvider(
            minimumSplashDuration: const Duration(milliseconds: 220),
          ),
          () => _roleClient(2),
        );
        final router = _pumpedRouter(auth);

        await _pumpApp(tester, auth, router);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(auth.isInitializing, isTrue);
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        expect(auth.isInitializing, isFalse);
        expect(find.byType(OnboardingScreen), findsOneWidget);

        await tester.tap(find.text('Bỏ qua'));
        await tester.pump();
        expect(auth.isTransitioning, isTrue);
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Đang chuẩn bị trang đăng nhập...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 850));
        await tester.pump();
        expect(auth.isTransitioning, isFalse);
        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.ensureVisible(
          find.text('Chưa có tài khoản? Đăng ký ngay'),
        );
        await tester.tap(find.text('Chưa có tài khoản? Đăng ký ngay'));
        await tester.pump();
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Đang chuẩn bị trang đăng ký...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pump();
        expect(find.byType(RegisterScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Đã có tài khoản? Đăng nhập'));
        await tester.tap(find.text('Đã có tài khoản? Đăng nhập'));
        await tester.pump();
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Đang chuẩn bị trang đăng nhập...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pump();
        expect(find.byType(LoginScreen), findsOneWidget);

        _seedTokens();
        final authed = http.runWithClient(
          () => AuthProvider(
            minimumSplashDuration: const Duration(milliseconds: 220),
          ),
          () => _roleClient(2),
        );
        final authedRouter = _pumpedRouter(authed);
        await _pumpApp(tester, authed, authedRouter);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Đang khôi phục phiên đăng nhập...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        expect(find.byType(HomeScreen), findsOneWidget);

        await authed.completeOnboarding(
          transitionDuration: const Duration(milliseconds: 500),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        auth.dispose();
        authed.dispose();
      },
    );
  });
}
