class RegisterResponseModel {
  const RegisterResponseModel({required this.isSuccessful});

  final bool isSuccessful;

  factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! bool) {
      throw const FormatException('Phản hồi đăng ký không hợp lệ.');
    }
    return RegisterResponseModel(isSuccessful: data);
  }
}
