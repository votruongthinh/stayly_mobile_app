import 'package:app_stayly/models/room/room_model.dart';

const _geohashBase32 = '0123456789bcdefghjkmnpqrstuvwxyz';

/// Mã hóa tọa độ thành geohash: chia đôi xen kẽ kinh độ/vĩ độ, mỗi 5 bit thành một ký tự base32.
/// Hai điểm có chung tiền tố geohash thì nằm trong cùng một ô lưới.
String encodeGeohash(double latitude, double longitude, int precision) {
  var latMin = -90.0, latMax = 90.0;
  var lngMin = -180.0, lngMax = 180.0;
  final buffer = StringBuffer();
  var isLongitude = true;
  var bitCount = 0;
  var charIndex = 0;

  while (buffer.length < precision) {
    if (isLongitude) {
      final mid = (lngMin + lngMax) / 2;
      if (longitude >= mid) {
        charIndex = (charIndex << 1) | 1;
        lngMin = mid;
      } else {
        charIndex <<= 1;
        lngMax = mid;
      }
    } else {
      final mid = (latMin + latMax) / 2;
      if (latitude >= mid) {
        charIndex = (charIndex << 1) | 1;
        latMin = mid;
      } else {
        charIndex <<= 1;
        latMax = mid;
      }
    }
    isLongitude = !isLongitude;
    if (++bitCount == 5) {
      buffer.write(_geohashBase32[charIndex]);
      bitCount = 0;
      charIndex = 0;
    }
  }
  return buffer.toString();
}

/// Độ dài tiền tố geohash dùng để gom cụm theo mức zoom bản đồ.
/// 3 ≈ 156 km (miền), 4 ≈ 39 km (thành phố), 5 ≈ 4,9 km, 6 ≈ 1,2 km, 7 ≈ 153 m.
int geohashPrecisionForZoom(double zoom) {
  if (zoom < 7) return 3;
  if (zoom < 10) return 4;
  if (zoom < 13) return 5;
  if (zoom < 15) return 6;
  return 7;
}

class RoomCluster {
  const RoomCluster({
    required this.geohash,
    required this.rooms,
    required this.latitude,
    required this.longitude,
  });

  final String geohash;
  final List<RoomModel> rooms;
  final double latitude;
  final double longitude;

  bool get isSingle => rooms.length == 1;
}

List<RoomCluster> clusterRoomsByGeohash(
  Iterable<RoomModel> rooms,
  int precision,
) {
  final groups = <String, List<RoomModel>>{};
  for (final room in rooms) {
    if (!room.hasCoordinates) continue;
    groups
        .putIfAbsent(
          encodeGeohash(room.viDo!, room.kinhDo!, precision),
          () => <RoomModel>[],
        )
        .add(room);
  }

  return [
    for (final entry in groups.entries)
      RoomCluster(
        geohash: entry.key,
        rooms: List<RoomModel>.unmodifiable(entry.value),
        latitude:
            entry.value.fold<double>(0, (sum, r) => sum + r.viDo!) /
            entry.value.length,
        longitude:
            entry.value.fold<double>(0, (sum, r) => sum + r.kinhDo!) /
            entry.value.length,
      ),
  ];
}
