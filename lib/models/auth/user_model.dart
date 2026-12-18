class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.roleId,
    required this.avatar,
  });

  // Khớp với id trong bảng Roles của Backend (xác nhận: 1=Admin, 2=User, 3=Host).
  static const int adminRoleId = 1;
  static const int userRoleId = 2;
  static const int hostRoleId = 3;

  final int id;
  final String name;
  final String email;
  final int roleId;
  final String? avatar;

  // Chỉ phục vụ hiển thị và điều hướng. Quyền thật do Backend kiểm tra.
  bool get isAdmin => roleId == adminRoleId;
  bool get isHost => roleId == hostRoleId;
  bool get isUser => roleId == userRoleId;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      roleId: json['roleId'] as int,
      avatar: json['avatar'] as String?,
    );
  }
}
