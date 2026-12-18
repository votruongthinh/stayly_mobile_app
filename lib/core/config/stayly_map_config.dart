import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

/// Định danh ứng dụng gửi kèm Header `User-Agent` (không dùng package mẫu `com.example.*`).
const staylyMapUserAgentPackageName = 'vn.stayly.app';

/// Màu nền dịu hiển thị trong lúc tile bản đồ đang tải (tránh nền xám chết `#E0E0E0`).
const staylyMapCanvasBackgroundColor = Color(0xFFEAF2F8);

/// Các lớp bản đồ nền đã được kiểm chứng thực tế tại Việt Nam
/// (không bị chặn DNS nhà mạng VN, hỗ trợ CORS `*` cho cả Mobile và Flutter Web, không cần API key).
enum StaylyMapLayerStyle {
  /// Esri World Street Map — CDN cực nhanh (10–43ms tại VN), tên đường tiếng Việt rõ nét.
  street(
    label: 'Đường phố',
    urlTemplate:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
    fallbackUrl: 'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
    subdomains: ['a', 'b', 'c'],
    maxNativeZoom: 17,
    attributionLabel: '© Esri, OpenStreetMap contributors',
    attributionUrl:
        'https://www.esri.com/en-us/legal/terms/full-master-agreement',
  ),

  /// OpenStreetMap France HOT — phong cách pastel hiện đại tương tự Airbnb, tiếng Việt rõ ràng.
  osmPastel(
    label: 'Bản đồ OSM',
    urlTemplate: 'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
    fallbackUrl:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
    subdomains: ['a', 'b', 'c'],
    maxNativeZoom: 18,
    attributionLabel: '© OpenStreetMap contributors, HOT',
    attributionUrl: 'https://www.openstreetmap.org/copyright',
  );

  const StaylyMapLayerStyle({
    required this.label,
    required this.urlTemplate,
    required this.fallbackUrl,
    required this.subdomains,
    required this.maxNativeZoom,
    required this.attributionLabel,
    required this.attributionUrl,
  });

  final String label;
  final String urlTemplate;
  final String fallbackUrl;
  final List<String> subdomains;
  final int maxNativeZoom;
  final String attributionLabel;
  final String attributionUrl;

  StaylyMapLayerStyle get alternate => this == StaylyMapLayerStyle.street
      ? StaylyMapLayerStyle.osmPastel
      : StaylyMapLayerStyle.street;
}

TileLayer buildStaylyTileLayer({
  Key? key,
  StaylyMapLayerStyle style = StaylyMapLayerStyle.street,
  ErrorTileCallBack? errorTileCallback,
}) => TileLayer(
  key: key,
  urlTemplate: style.urlTemplate,
  fallbackUrl: style.fallbackUrl,
  subdomains: style.subdomains,
  userAgentPackageName: staylyMapUserAgentPackageName,
  maxNativeZoom: style.maxNativeZoom,
  evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
  errorTileCallback: errorTileCallback,
);

Widget buildStaylyMapAttribution({
  StaylyMapLayerStyle style = StaylyMapLayerStyle.street,
}) => RichAttributionWidget(
  attributions: [
    TextSourceAttribution(
      style.attributionLabel,
      onTap: () => launchUrl(
        Uri.parse(style.attributionUrl),
        mode: LaunchMode.externalApplication,
      ),
    ),
  ],
);
