/// Địa chỉ API Backend, cấu hình lúc chạy/build thay vì gán cứng IP.
///
/// Cách dùng:
/// - Cắm cáp USB (khuyên dùng khi phát triển, không phụ thuộc IP Wi-Fi):
///   `adb reverse tcp:3069 tcp:3069`
///   `flutter run`
/// - Điện thoại và laptop cùng mạng Wi-Fi:
///   `flutter run --dart-define=API_BASE_URL=http://<ip-laptop>:3069/api`
/// - Qua domain ngrok (dùng được cả 4G):
///   `flutter run --dart-define=API_BASE_URL=https://<ten-mien>.ngrok-free.dev/api`
/// - Android Emulator:
///   `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3069/api`
const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:3069/api',
);
