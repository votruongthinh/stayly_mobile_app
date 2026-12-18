class LocationModel {
  final int id;
  final String tenViTri;
  final String tinhThanh;
  final String quocGia;
  final String? hinhAnh;
  final int soLuongPhong;
  final int? bookingCount;
  final double? viDoTrungTam;
  final double? kinhDoTrungTam;

  const LocationModel({
    required this.id,
    required this.tenViTri,
    required this.tinhThanh,
    required this.quocGia,
    this.hinhAnh,
    this.soLuongPhong = 0,
    this.bookingCount,
    this.viDoTrungTam,
    this.kinhDoTrungTam,
  });

  bool get hasCoordinates =>
      viDoTrungTam != null &&
      kinhDoTrungTam != null &&
      viDoTrungTam != 0 &&
      kinhDoTrungTam != 0 &&
      viDoTrungTam!.isFinite &&
      kinhDoTrungTam!.isFinite;

  String get tenHienThi {
    final parts = <String>[
      if (tenViTri.trim().isNotEmpty) tenViTri.trim(),
      if (tinhThanh.trim().isNotEmpty &&
          tinhThanh.trim().toLowerCase() != tenViTri.trim().toLowerCase())
        tinhThanh.trim(),
    ];
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    if (quocGia.trim().isNotEmpty) {
      return quocGia.trim();
    }
    return 'Vị trí #$id';
  }

  String get diaChiDayDu {
    final parts = <String>[
      if (tenViTri.trim().isNotEmpty) tenViTri.trim(),
      if (tinhThanh.trim().isNotEmpty) tinhThanh.trim(),
      if (quocGia.trim().isNotEmpty) quocGia.trim(),
    ];
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    return 'Vị trí #$id';
  }

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    int activeRoomCount = 0;
    if (json['Phong'] is List) {
      final rooms = json['Phong'] as List;
      for (final item in rooms) {
        if (item is Map<String, dynamic> && item['isDeleted'] != true) {
          activeRoomCount++;
        }
      }
    }

    return LocationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tenViTri: json['ten_vi_tri']?.toString() ?? '',
      tinhThanh: json['tinh_thanh']?.toString() ?? '',
      quocGia: json['quoc_gia']?.toString() ?? '',
      hinhAnh: json['hinh_anh']?.toString(),
      soLuongPhong: activeRoomCount,
      bookingCount: (json['bookingCount'] as num?)?.toInt(),
      viDoTrungTam: (json['vi_do_trung_tam'] ?? json['viDoTrungTam']) != null
          ? double.tryParse(
              json['vi_do_trung_tam']?.toString() ??
                  json['viDoTrungTam']?.toString() ??
                  '',
            )
          : null,
      kinhDoTrungTam:
          (json['kinh_do_trung_tam'] ?? json['kinhDoTrungTam']) != null
          ? double.tryParse(
              json['kinh_do_trung_tam']?.toString() ??
                  json['kinhDoTrungTam']?.toString() ??
                  '',
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ten_vi_tri': tenViTri,
      'tinh_thanh': tinhThanh,
      'quoc_gia': quocGia,
      'hinh_anh': hinhAnh,
    };
  }
}
