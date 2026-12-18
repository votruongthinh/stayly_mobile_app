class RegisterModel {
  const RegisterModel({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.birthDay,
    required this.gender,
  });

  final String name;
  final String email;
  final String password;
  final String phone;
  final DateTime birthDay;
  final bool gender;

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'pass_word': password,
    'phone': phone,
    'birth_day': _toDateOnly(birthDay),
    'gender': gender,
  };

  static String _toDateOnly(DateTime value) {
    final localDate = value.toLocal();
    final year = localDate.year.toString().padLeft(4, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final day = localDate.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
