import 'package:app_stayly/models/auth/auth_response_model.dart';
import 'package:app_stayly/models/auth/login_model.dart';
import 'package:app_stayly/models/auth/register_model.dart';
import 'package:app_stayly/models/auth/register_response.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Auth & Profile models serialization', () {
    test('LoginModel.toJson uses Backend field pass_word', () {
      const request = LoginModel(
        email: 'guest@stayly.vn',
        password: 'Password123!',
      );

      expect(request.toJson(), {
        'email': 'guest@stayly.vn',
        'pass_word': 'Password123!',
      });
    });

    test('RegisterModel.toJson formats YYYY-MM-DD birth_day and gender', () {
      final request = RegisterModel(
        name: 'Nguyễn Minh',
        email: 'minh@stayly.vn',
        password: 'Secret123!',
        phone: '0987654321',
        birthDay: DateTime(1998, 5, 14),
        gender: true,
      );

      expect(request.toJson(), {
        'name': 'Nguyễn Minh',
        'email': 'minh@stayly.vn',
        'pass_word': 'Secret123!',
        'phone': '0987654321',
        'birth_day': '1998-05-14',
        'gender': true,
      });
    });

    test('RegisterResponseModel validates boolean data payload', () {
      final ok = RegisterResponseModel.fromJson({'data': true});
      expect(ok.isSuccessful, isTrue);

      expect(
        () => RegisterResponseModel.fromJson({'data': 'ok'}),
        throwsFormatException,
      );
    });

    test('AuthResponseModel parses accessToken, refreshToken and roles', () {
      final response = AuthResponseModel.fromJson({
        'accessToken': 'access-token-123',
        'refreshToken': 'refresh-token-456',
        'user': {
          'id': 7,
          'name': 'Trần Chủ Nhà',
          'email': 'host@stayly.vn',
          'roleId': UserModel.hostRoleId,
          'avatar': 'https://cdn.stayly.vn/host.png',
        },
      });

      expect(response.accessToken, 'access-token-123');
      expect(response.refreshToken, 'refresh-token-456');
      expect(response.user.isHost, isTrue);
      expect(response.user.isAdmin, isFalse);
      expect(response.user.isUser, isFalse);
      expect(response.user.avatar, 'https://cdn.stayly.vn/host.png');
    });

    test('UserProfileModel maps full profile fields to UserModel', () {
      final profile = UserProfileModel.fromJson({
        'id': 12,
        'name': 'Lê Thị Hoa',
        'email': 'hoa@stayly.vn',
        'phone': '0912345678',
        'gender': false,
        'birth_day': '1996-11-20T00:00:00.000Z',
        'avatar': 'https://cdn.stayly.vn/hoa.png',
        'roleId': UserModel.userRoleId,
      });

      expect(profile.isUser, isTrue);
      expect(profile.genderLabel, 'Nữ');
      expect(profile.birthDay?.year, 1996);

      final user = profile.toUserModel();
      expect(user.id, 12);
      expect(user.name, 'Lê Thị Hoa');
      expect(user.email, 'hoa@stayly.vn');
      expect(user.avatar, 'https://cdn.stayly.vn/hoa.png');
    });
  });
}
