import 'dart:convert';
import 'dart:typed_data';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/screens/home/profile_screen.dart';
import 'package:app_stayly/screens/profile/change_avatar_screen.dart';
import 'package:app_stayly/screens/profile/edit_profile_screen.dart';
import 'package:app_stayly/screens/profile/profile_detail_screen.dart';
import 'package:app_stayly/services/profile_service.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

const _initialAccess = 'access-initial';
const _initialRefresh = 'refresh-initial';
const _refreshedAccess = 'access-refreshed';
const _refreshedRefresh = 'refresh-refreshed';

Map<String, dynamic> _sampleUserJson({
  int id = 2,
  String name = 'Nguyễn Văn An',
  String email = 'an.nguyen@stayly.vn',
  String? phone = '0912345678',
  bool? gender = true,
  String? birthDay = '1999-05-20T00:00:00.000Z',
  String? avatar =
      'https://res.cloudinary.com/demo/image/upload/avatar_old.jpg',
  int roleId = 2,
}) {
  return {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'gender': gender,
    'birth_day': birthDay,
    'avatar': avatar,
    'roleId': roleId,
    'createdAt': '2026-10-01T00:00:00.000Z',
    'updatedAt': '2026-11-01T00:00:00.000Z',
  };
}

http.Response _utf8JsonResponse(Object body, int statusCode) {
  final bytes = utf8.encode(jsonEncode(body));
  return http.Response.bytes(
    bytes,
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

http.Response _utf8SessionResponse({
  String access = _initialAccess,
  String refresh = _initialRefresh,
  String name = 'Nguyễn Văn An',
  String email = 'an.nguyen@stayly.vn',
  String? avatar,
  int roleId = 2,
}) {
  return _utf8JsonResponse({
    'status': 'success',
    'statusCode': 201,
    'data': {
      'accessToken': access,
      'refreshToken': refresh,
      'user': {
        'id': 2,
        'name': name,
        'email': email,
        'roleId': roleId,
        'avatar': avatar,
      },
    },
  }, 201);
}

void _seedStoredSession({
  String access = _initialAccess,
  String refresh = _initialRefresh,
}) {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: access,
    refreshTokenKey: refresh,
    onboardingCompleteKey: 'true',
  });
}

Future<void> _waitAuthReady(AuthProvider auth) async {
  for (var i = 0; i < 200 && auth.isInitializing; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

class _FakeImagePicker extends ImagePicker {
  XFile? nextPickedFile;
  int pickCalls = 0;

  @override
  bool supportsImageSource(ImageSource source) => true;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    pickCalls++;
    return nextPickedFile;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeImagePicker fakePicker;

  setUp(() {
    fakePicker = _FakeImagePicker();
    _seedStoredSession();
  });

  group('1. Models & Validation ảnh ở ProfileService', () {
    test(
      'UserProfileModel.fromJson và UpdateProfileRequest.toJson khớp DTO Backend',
      () {
        final model = UserProfileModel.fromJson(_sampleUserJson(gender: false));

        expect(model.id, 2);
        expect(model.name, 'Nguyễn Văn An');
        expect(model.email, 'an.nguyen@stayly.vn');
        expect(model.phone, '0912345678');
        expect(model.gender, isFalse);
        expect(model.genderLabel, 'Nữ');
        expect(model.roleLabel, 'Khách hàng');
        expect(model.birthDay?.year, 1999);

        final request = UpdateProfileRequest(
          name: 'Trần Thị Bình',
          email: 'binh@stayly.vn',
          phone: '0987654321',
          birthDay: DateTime(1998, 12, 5),
          gender: false,
        );
        final json = request.toJson();

        expect(json, {
          'name': 'Trần Thị Bình',
          'email': 'binh@stayly.vn',
          'phone': '0987654321',
          'birth_day': '1998-12-05',
          'gender': false,
        });
        expect(json.containsKey('roleId'), isFalse);
        expect(json.containsKey('pass_word'), isFalse);
      },
    );

    test('Kiểm tra giới hạn dung lượng 5MB và định dạng ảnh hợp lệ', () async {
      final validBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      final validFile = XFile.fromData(
        validBytes,
        name: 'avatar.jpg',
        mimeType: 'image/jpeg',
      );
      final mediaType = await ProfileService.validateAvatarFile(validFile);
      expect(mediaType.mimeType, 'image/jpeg');

      final oversizedBytes = Uint8List(ProfileService.maxAvatarSizeBytes + 10);
      final oversizedFile = XFile.fromData(
        oversizedBytes,
        name: 'large.png',
        mimeType: 'image/png',
      );
      await expectLater(
        ProfileService.validateAvatarFile(oversizedFile),
        throwsA(
          isA<ProfileException>().having(
            (e) => e.message,
            'message',
            contains('5MB'),
          ),
        ),
      );

      final invalidFile = XFile.fromData(
        Uint8List.fromList([1, 2, 3, 4]),
        name: 'document.pdf',
        mimeType: 'application/pdf',
      );
      await expectLater(
        ProfileService.validateAvatarFile(invalidFile),
        throwsA(
          isA<ProfileException>().having(
            (e) => e.message,
            'message',
            contains('Định dạng tệp không hợp lệ'),
          ),
        ),
      );
    });
  });

  group(
    '2. Multipart Auth, Refresh Token & Đồng bộ ProfileProvider <-> AuthProvider',
    () {
      test(
        'Upload Avatar qua MultipartRequest: không ép application/json, tự refresh khi 401',
        () async {
          final seenContentTypes = <String?>[];
          final seenAuthHeaders = <String?>[];
          var refreshCalls = 0;

          final client = MockClient((req) async {
            if (req.url.path.endsWith('/auth/refresh-token')) {
              refreshCalls++;
              return _utf8SessionResponse(
                access: _refreshedAccess,
                refresh: _refreshedRefresh,
              );
            }
            if (req.url.path.endsWith('/users/upload-avatar')) {
              seenContentTypes.add(
                req.headers['content-type'] ?? req.headers['Content-Type'],
              );
              final authHeader = req.headers['Authorization'];
              seenAuthHeaders.add(authHeader);

              if (authHeader == 'Bearer $_initialAccess') {
                return _utf8JsonResponse({'message': 'Unauthorized'}, 401);
              }

              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 201,
                'data': {
                  'message': 'Upload avatar user thành công',
                  'user': {
                    'id': 2,
                    'name': 'Nguyễn Văn An',
                    'email': 'an.nguyen@stayly.vn',
                    'avatar':
                        'https://res.cloudinary.com/demo/image/upload/avatar_new.png',
                  },
                },
              }, 201);
            }
            return _utf8JsonResponse({'message': 'Not found'}, 404);
          });

          final imageFile = XFile.fromData(
            Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
            name: 'my_avatar.png',
            mimeType: 'image/png',
          );

          final result = await http.runWithClient(() async {
            final service = ProfileService();
            return service.uploadAvatar(imageFile);
          }, () => client);

          expect(refreshCalls, 1);
          expect(seenAuthHeaders, [
            'Bearer $_initialAccess',
            'Bearer $_refreshedAccess',
          ]);
          for (final ct in seenContentTypes) {
            expect(ct, isNotNull);
            expect(ct!.startsWith('multipart/form-data; boundary='), isTrue);
            expect(ct.contains('application/json'), isFalse);
          }
          expect(
            result.avatarUrl,
            'https://res.cloudinary.com/demo/image/upload/avatar_new.png',
          );
        },
      );

      test(
        'Đồng bộ tên & avatar sang AuthProvider ngay lập tức và xóa sạch khi đăng xuất',
        () async {
          var uploadShouldFail = false;

          final client = MockClient((req) async {
            final path = req.url.path;
            if (path.endsWith('/auth/refresh-token')) {
              return _utf8SessionResponse();
            }
            if (path.endsWith('/auth/logout')) {
              return http.Response('true', 201);
            }
            if (path.endsWith('/users/me') && req.method == 'GET') {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'message': 'Lấy thông tin profile thành công',
                  'user': _sampleUserJson(),
                },
              }, 200);
            }
            if (path.endsWith('/users/me') && req.method == 'PATCH') {
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'message': 'Cập nhật profile thành công',
                  'user': _sampleUserJson(
                    name: body['name'] as String? ?? 'Nguyễn Văn An',
                    phone: body['phone'] as String? ?? '0912345678',
                  ),
                },
              }, 200);
            }
            if (path.endsWith('/users/upload-avatar')) {
              if (uploadShouldFail) {
                return _utf8JsonResponse({
                  'message': 'Lỗi máy chủ upload',
                }, 500);
              }
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 201,
                'data': {
                  'message': 'Upload avatar user thành công',
                  'user': {
                    'id': 2,
                    'name': 'Nguyễn Minh Khôi',
                    'email': 'an.nguyen@stayly.vn',
                    'avatar':
                        'https://res.cloudinary.com/demo/image/upload/avatar_v2.jpg',
                  },
                },
              }, 201);
            }
            return _utf8JsonResponse({'message': 'Not found'}, 404);
          });

          await http.runWithClient(() async {
            final authProvider = AuthProvider();
            await _waitAuthReady(authProvider);
            expect(authProvider.isAuthenticated, isTrue);

            final profileProvider = ProfileProvider();
            profileProvider.syncAuthSession(authProvider);
            await Future<void>.delayed(const Duration(milliseconds: 50));

            expect(profileProvider.profile?.name, 'Nguyễn Văn An');
            expect(
              authProvider.user?.avatar,
              'https://res.cloudinary.com/demo/image/upload/avatar_old.jpg',
            );

            final updatedOk = await profileProvider.updatePersonalInfo(
              const UpdateProfileRequest(
                name: 'Nguyễn Minh Khôi',
                phone: '0988112233',
              ),
            );
            expect(updatedOk, isTrue);
            expect(profileProvider.profile?.name, 'Nguyễn Minh Khôi');
            expect(profileProvider.profile?.phone, '0988112233');
            expect(authProvider.user?.name, 'Nguyễn Minh Khôi');
            expect(authProvider.user?.roleId, 2);

            uploadShouldFail = true;
            final failedAvatar = XFile.fromData(
              Uint8List.fromList([0xFF, 0xD8, 0xFF]),
              name: 'fail.jpg',
              mimeType: 'image/jpeg',
            );
            final uploadFailOk = await profileProvider.uploadAvatar(
              failedAvatar,
            );
            expect(uploadFailOk, isFalse);
            expect(
              profileProvider.profile?.avatar,
              'https://res.cloudinary.com/demo/image/upload/avatar_old.jpg',
            );
            expect(
              authProvider.user?.avatar,
              'https://res.cloudinary.com/demo/image/upload/avatar_old.jpg',
            );

            uploadShouldFail = false;
            final validAvatar = XFile.fromData(
              Uint8List.fromList([0xFF, 0xD8, 0xFF]),
              name: 'ok.jpg',
              mimeType: 'image/jpeg',
            );
            final uploadOk = await profileProvider.uploadAvatar(validAvatar);
            expect(uploadOk, isTrue);
            expect(
              profileProvider.profile?.avatar,
              'https://res.cloudinary.com/demo/image/upload/avatar_v2.jpg',
            );
            expect(profileProvider.profile?.phone, '0988112233');
            expect(
              authProvider.user?.avatar,
              'https://res.cloudinary.com/demo/image/upload/avatar_v2.jpg',
            );

            expect(await authProvider.logout(), isTrue);
            profileProvider.syncAuthSession(authProvider);
            expect(profileProvider.profile, isNull);
            expect(profileProvider.hasLoaded, isFalse);
            expect(profileProvider.errorMessage, isNull);
          }, () => client);
        },
      );
    },
  );

  group(
    '3. Giao diện Hồ sơ chuẩn Design System (ProfileScreen -> ProfileDetailScreen -> EditProfileScreen)',
    () {
      Future<({AuthProvider auth, ProfileProvider profile})>
      createSyncedProviders(WidgetTester tester, MockClient client) async {
        final auth = http.runWithClient(() => AuthProvider(), () => client);
        for (var i = 0; i < 200 && auth.isInitializing; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        final profile = ProfileProvider(
          profileService: _ClientScopedProfileService(client),
        );
        profile.syncAuthSession(auth);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        return (auth: auth, profile: profile);
      }

      testWidgets(
        'Luồng 3 màn hình Profile, Error/Retry, Hủy chọn ảnh an toàn và hiển thị tốt trên màn hình nhỏ & lớn',
        (tester) async {
          var failFetch = true;
          var uploadCalls = 0;
          final client = MockClient((req) async {
            if (req.url.path.endsWith('/auth/refresh-token')) {
              return _utf8SessionResponse();
            }
            if (req.url.path.endsWith('/users/upload-avatar')) {
              uploadCalls++;
            }
            if (req.url.path.endsWith('/host/my-requests')) {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'items': <dynamic>[],
                  'totalItem': 0,
                  'totalPage': 1,
                  'page': 1,
                  'pageSize': 20,
                },
              }, 200);
            }
            if (req.url.path.endsWith('/users/me')) {
              if (failFetch) {
                return _utf8JsonResponse({'message': 'Máy chủ bảo trì'}, 503);
              }
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'message': 'OK',
                  'user': _sampleUserJson(avatar: null),
                },
              }, 200);
            }
            return _utf8JsonResponse({'message': 'Not found'}, 404);
          });

          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final providers = await createSyncedProviders(tester, client);
          final router = GoRouter(
            initialLocation: '/home/profile',
            routes: [
              GoRoute(
                path: '/home/profile',
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (_, _) => const ProfileDetailScreen(),
                  ),
                  GoRoute(
                    path: 'change-avatar',
                    builder: (_, _) =>
                        ChangeAvatarScreen(imagePicker: fakePicker),
                  ),
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                    routes: [
                      GoRoute(
                        path: 'change-avatar',
                        builder: (_, _) =>
                            ChangeAvatarScreen(imagePicker: fakePicker),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(
                  value: providers.auth,
                ),
                ChangeNotifierProvider<ProfileProvider>.value(
                  value: providers.profile,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chào mừng, Nguyễn Văn An'), findsOneWidget);
          expect(find.text('Tài khoản của tôi'), findsOneWidget);
          expect(find.text('Quyền lợi thành viên'), findsOneWidget);
          expect(find.text('Cài đặt'), findsOneWidget);
          expect(find.text('Chỉnh sửa'), findsNothing);
          expect(find.text('Hoạt động'), findsNothing);
          expect(find.text('Không thể tải hồ sơ cá nhân'), findsOneWidget);
          expect(find.text('Máy chủ bảo trì'), findsOneWidget);
          expect(tester.takeException(), isNull);

          failFetch = false;
          await tester.tap(find.text('Thử tải lại'));
          await tester.pumpAndSettle();

          expect(find.text('Máy chủ bảo trì'), findsNothing);
          expect(find.textContaining('mật khẩu'), findsNothing);
          expect(find.textContaining('Mật khẩu'), findsNothing);
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(
            find.byKey(const Key('profile_view_detail_item')),
          );
          await tester.tap(find.byKey(const Key('profile_view_detail_item')));
          await tester.pumpAndSettle();

          expect(find.text('Chi tiết hồ sơ'), findsOneWidget);
          expect(find.text('Nguyễn Văn An'), findsWidgets);
          expect(find.text('Tham gia Stayly năm 2026'), findsOneWidget);
          expect(find.text('Thông tin cá nhân'), findsOneWidget);
          expect(find.text('Email'), findsOneWidget);
          expect(find.text('0912345678'), findsOneWidget);
          expect(find.text('20/05/1999'), findsOneWidget);
          expect(find.textContaining('mật khẩu'), findsNothing);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byType(AirbnbProfileAvatar));
          await tester.pumpAndSettle();
          expect(find.text('Ảnh đại diện'), findsOneWidget);
          expect(fakePicker.pickCalls, 0);
          expect(
            tester
                .widget<ListTile>(
                  find.byKey(const Key('profile_avatar_view_action')),
                )
                .enabled,
            isFalse,
          );
          expect(find.text('Bạn chưa có ảnh đại diện'), findsOneWidget);
          await tester.tap(find.text('Hủy'));
          await tester.pumpAndSettle();
          expect(find.text('Ảnh đại diện'), findsNothing);

          await tester.tap(find.text('Chỉnh sửa'));
          await tester.pumpAndSettle();

          expect(find.text('Chỉnh sửa hồ sơ'), findsOneWidget);
          expect(
            find.byKey(const Key('edit_profile_camera_button')),
            findsOneWidget,
          );
          expect(find.textContaining('mật khẩu'), findsNothing);

          fakePicker.nextPickedFile = null;
          await tester.tap(find.byKey(const Key('edit_profile_camera_button')));
          await tester.pumpAndSettle();
          expect(find.text('Chọn từ thư viện'), findsOneWidget);
          expect(fakePicker.pickCalls, 0);

          await tester.tap(find.text('Chọn từ thư viện'));
          await tester.pumpAndSettle();
          expect(fakePicker.pickCalls, 1);
          expect(providers.profile.errorMessage, isNull);
          expect(tester.takeException(), isNull);

          fakePicker.nextPickedFile = XFile.fromData(
            Uint8List.fromList([1, 2, 3]),
            name: 'tai-lieu.pdf',
            mimeType: 'application/pdf',
          );
          await tester.tap(find.text('Chọn từ thư viện'));
          await tester.pumpAndSettle();
          expect(fakePicker.pickCalls, 2);
          expect(
            find.textContaining('Định dạng tệp không hợp lệ'),
            findsOneWidget,
          );
          expect(uploadCalls, 0);
          expect(tester.takeException(), isNull);

          tester.view.physicalSize = const Size(800, 1024);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'EditProfileScreen: kiểm tra Validation từng trường, báo lỗi Backend và Lưu thành công',
        (tester) async {
          var rejectDuplicateEmail = true;
          final client = MockClient((req) async {
            if (req.url.path.endsWith('/auth/refresh-token')) {
              return _utf8SessionResponse();
            }
            if (req.url.path.endsWith('/host/my-requests')) {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'items': <dynamic>[],
                  'totalItem': 0,
                  'totalPage': 1,
                  'page': 1,
                  'pageSize': 20,
                },
              }, 200);
            }
            if (req.url.path.endsWith('/users/me') && req.method == 'GET') {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'message': 'OK',
                  'user': _sampleUserJson(
                    phone: null,
                    gender: null,
                    avatar: null,
                  ),
                },
              }, 200);
            }
            if (req.url.path.endsWith('/users/me') && req.method == 'PATCH') {
              if (rejectDuplicateEmail) {
                return _utf8JsonResponse({'message': 'Email đã tồn tại'}, 400);
              }
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'message': 'Cập nhật profile thành công',
                  'user': _sampleUserJson(
                    name: body['name'] as String? ?? 'Nguyễn Văn An',
                    email: body['email'] as String? ?? 'an.nguyen@stayly.vn',
                    phone: body['phone'] as String?,
                    gender: body['gender'] as bool?,
                    avatar: null,
                  ),
                },
              }, 200);
            }
            return _utf8JsonResponse({'message': 'Not found'}, 404);
          });

          final providers = await createSyncedProviders(tester, client);
          await tester.pump(const Duration(milliseconds: 50));

          final router = GoRouter(
            initialLocation: '/home/profile',
            routes: [
              GoRoute(
                path: '/home/profile',
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (_, _) => const ProfileDetailScreen(),
                  ),
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                ],
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(
                  value: providers.auth,
                ),
                ChangeNotifierProvider<ProfileProvider>.value(
                  value: providers.profile,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          router.push('/home/profile/edit');
          await tester.pumpAndSettle();

          final saveBtnInitial = tester.widget<TextButton>(
            find.byKey(const Key('edit_profile_save_button')),
          );
          expect(saveBtnInitial.onPressed, isNull);

          await tester.enterText(
            find.byKey(const Key('edit_profile_name_field')),
            'A',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('edit_profile_save_button')));
          await tester.pumpAndSettle();
          expect(
            find.text('Họ và tên phải có ít nhất 2 ký tự.'),
            findsOneWidget,
          );

          await tester.enterText(
            find.byKey(const Key('edit_profile_name_field')),
            'Lê Hoàng Nam',
          );

          await tester.enterText(
            find.byKey(const Key('edit_profile_phone_field')),
            '01234',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('edit_profile_save_button')));
          await tester.pumpAndSettle();
          expect(
            find.text('Số điện thoại không hợp lệ (ví dụ: 0987654321).'),
            findsOneWidget,
          );

          await tester.enterText(
            find.byKey(const Key('edit_profile_phone_field')),
            '0977889900',
          );

          await tester.enterText(
            find.byKey(const Key('edit_profile_email_field')),
            'trung@stayly.vn',
          );
          await tester.ensureVisible(find.text('Nữ'));
          await tester.tap(find.text('Nữ'));
          await tester.pumpAndSettle();

          final saveBtnValid = tester.widget<TextButton>(
            find.byKey(const Key('edit_profile_save_button')),
          );
          expect(saveBtnValid.onPressed, isNotNull);

          await tester.tap(find.byKey(const Key('edit_profile_save_button')));
          await tester.pumpAndSettle();
          expect(find.text('Email đã tồn tại'), findsWidgets);

          rejectDuplicateEmail = false;
          await tester.enterText(
            find.byKey(const Key('edit_profile_email_field')),
            'nam.le@stayly.vn',
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('edit_profile_save_button')));
          await tester.pumpAndSettle();

          expect(providers.profile.profile?.name, 'Lê Hoàng Nam');
          expect(providers.profile.profile?.phone, '0977889900');
          expect(providers.profile.profile?.gender, isFalse);
          expect(providers.auth.user?.name, 'Lê Hoàng Nam');
          expect(providers.auth.user?.email, 'nam.le@stayly.vn');
          expect(find.textContaining('Lê Hoàng Nam'), findsWidgets);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'ProfileScreen: khách hàng mở form Đăng ký Chủ nhà và gửi POST /api/host thành công',
        (tester) async {
          var hostRequests = <Map<String, dynamic>>[];
          final client = MockClient((req) async {
            if (req.url.path.endsWith('/auth/refresh-token')) {
              return _utf8SessionResponse();
            }
            if (req.url.path.endsWith('/host/my-requests') &&
                req.method == 'GET') {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'items': hostRequests,
                  'totalItem': hostRequests.length,
                  'totalPage': 1,
                  'page': 1,
                  'pageSize': 20,
                },
              }, 200);
            }
            if (req.url.path.endsWith('/host') && req.method == 'POST') {
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              expect(body['cccd'], '079099001234');
              expect(body['so_dien_thoai'], '0912345678');
              final created = {
                'id': 42,
                'user_id': 2,
                'cccd': body['cccd'],
                'so_dien_thoai': body['so_dien_thoai'],
                'ly_do_dang_ky': body['ly_do_dang_ky'],
                'trang_thai': 'pending',
                'createdAt': '2026-11-17T10:00:00.000Z',
              };
              hostRequests = [created];
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 201,
                'data': {'item': created},
              }, 201);
            }
            if (req.url.path.endsWith('/users/me') && req.method == 'GET') {
              return _utf8JsonResponse({
                'status': 'success',
                'statusCode': 200,
                'data': {'user': _sampleUserJson(avatar: null)},
              }, 200);
            }
            return _utf8JsonResponse({'message': 'Unexpected request'}, 404);
          });

          final providers = await createSyncedProviders(tester, client);
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(
                  value: providers.auth,
                ),
                ChangeNotifierProvider<ProfileProvider>.value(
                  value: providers.profile,
                ),
              ],
              child: const MaterialApp(home: ProfileScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Đăng cơ sở lưu trú của bạn lên Stayly'),
            findsOneWidget,
          );
          await tester.ensureVisible(
            find.text('Đăng cơ sở lưu trú của bạn lên Stayly'),
          );
          await tester.tap(find.text('Đăng cơ sở lưu trú của bạn lên Stayly'));
          await tester.pumpAndSettle();

          expect(find.text('Đăng ký trở thành Chủ nhà'), findsOneWidget);
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Số CCCD / CMND *'),
            '079099001234',
          );
          await tester.enterText(
            find.widgetWithText(
              TextFormField,
              'Lý do đăng ký / Mô tả chỗ nghỉ *',
            ),
            'Cho thuê căn hộ trung tâm quận 1',
          );
          await tester.ensureVisible(find.text('Gửi yêu cầu đăng ký'));
          await tester.tap(find.text('Gửi yêu cầu đăng ký'));
          await tester.pumpAndSettle();

          expect(find.text('Đang chờ duyệt Chủ nhà'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}

class _ClientScopedProfileService extends ProfileService {
  _ClientScopedProfileService(this._client);

  final MockClient _client;

  @override
  Future<UserProfileModel> getMyProfile() {
    return http.runWithClient(() => super.getMyProfile(), () => _client);
  }

  @override
  Future<HostRequestPage> getMyHostRequests({
    int page = 1,
    int pageSize = 10,
    String? status,
  }) {
    return http.runWithClient(
      () => super.getMyHostRequests(
        page: page,
        pageSize: pageSize,
        status: status,
      ),
      () => _client,
    );
  }

  @override
  Future<HostRequestModel> createHostRequest({
    required String cccd,
    required String soDienThoai,
    required String lyDoDangKy,
  }) {
    return http.runWithClient(
      () => super.createHostRequest(
        cccd: cccd,
        soDienThoai: soDienThoai,
        lyDoDangKy: lyDoDangKy,
      ),
      () => _client,
    );
  }

  @override
  Future<UserProfileModel> updateMyProfile(UpdateProfileRequest request) {
    return http.runWithClient(
      () => super.updateMyProfile(request),
      () => _client,
    );
  }

  @override
  Future<AvatarUploadResult> uploadAvatar(XFile imageFile) {
    return http.runWithClient(
      () => super.uploadAvatar(imageFile),
      () => _client,
    );
  }
}
