import 'package:app_stayly/core/utils/json_parse.dart';

class BusinessTypeModel {
  final int id;
  final String tenLoai;
  final bool hoTroLoaiPhong;

  const BusinessTypeModel({
    required this.id,
    required this.tenLoai,
    this.hoTroLoaiPhong = false,
  });

  factory BusinessTypeModel.fromJson(Map<String, dynamic> json) {
    final id = parseJsonInt(json['id']) ?? 0;
    final rawName = (json['ten_loai'] ?? json['tenLoai'] ?? '')
        .toString()
        .trim();
    final supportsTypes =
        RoomModel._toBool(
          json['ho_tro_loai_phong'] ?? json['hoTroLoaiPhong'],
        ) ??
        (id == 4);
    return BusinessTypeModel(
      id: id,
      tenLoai: rawName.isNotEmpty ? rawName : 'Loại hình #$id',
      hoTroLoaiPhong: supportsTypes,
    );
  }
}

class RoomTypeImageModel {
  final int maLoaiPhong;
  final int maHinhAnh;
  final bool laAnhDaiDien;
  final int thuTu;
  final String urlAnh;

  const RoomTypeImageModel({
    required this.maLoaiPhong,
    required this.maHinhAnh,
    required this.laAnhDaiDien,
    required this.thuTu,
    required this.urlAnh,
  });

  factory RoomTypeImageModel.fromJson(Map<String, dynamic> json) {
    final nestedImage = json['HinhAnh'] is Map<String, dynamic>
        ? json['HinhAnh'] as Map<String, dynamic>
        : null;
    final rawUrl =
        nestedImage?['url_anh'] ??
        nestedImage?['urlAnh'] ??
        json['url_anh'] ??
        json['urlAnh'] ??
        '';
    return RoomTypeImageModel(
      maLoaiPhong:
          parseJsonInt(json['ma_loai_phong'] ?? json['maLoaiPhong']) ?? 0,
      maHinhAnh:
          parseJsonInt(
            json['ma_hinh_anh'] ?? json['maHinhAnh'] ?? nestedImage?['id'],
          ) ??
          0,
      laAnhDaiDien:
          RoomModel._toBool(json['la_anh_dai_dien'] ?? json['laAnhDaiDien']) ??
          false,
      thuTu: parseJsonInt(json['thu_tu'] ?? json['thuTu']) ?? 0,
      urlAnh: rawUrl.toString().trim(),
    );
  }
}

class RoomTypeModel {
  final int id;
  final int maPhong;
  final String tenLoaiPhong;
  final String? moTa;
  final double? dienTich;
  final String? loaiGiuong;
  final int soGiuong;
  final int soKhachToiDa;
  final int soLuongPhong;
  final double giaTien;
  final double phuThuTreEm;
  final double phuThuThuCung;
  final bool choPhepThuCung;
  final int soThuCungToiDa;
  final String? huongNhin;
  final bool coBuaSang;
  final bool coBanCong;
  final bool coBonTam;

  /// Phòng tắm riêng trong phòng; `false` = dùng chung (thường gặp ở Homestay).
  final bool phongTamRieng;
  final String? hinhAnh;
  final String trangThai;
  final int thuTu;
  final List<RoomTypeImageModel> danhSachAnh;

  const RoomTypeModel({
    required this.id,
    required this.maPhong,
    required this.tenLoaiPhong,
    this.moTa,
    this.dienTich,
    this.loaiGiuong,
    this.soGiuong = 1,
    this.soKhachToiDa = 2,
    this.soLuongPhong = 1,
    required this.giaTien,
    this.phuThuTreEm = 0,
    this.phuThuThuCung = 0,
    this.choPhepThuCung = false,
    this.soThuCungToiDa = 0,
    this.huongNhin,
    this.coBuaSang = false,
    this.coBanCong = false,
    this.coBonTam = false,
    this.phongTamRieng = true,
    this.hinhAnh,
    this.trangThai = 'ACTIVE',
    this.thuTu = 0,
    this.danhSachAnh = const [],
  });

  bool get isActive => trangThai.trim().toUpperCase() == 'ACTIVE';

  String? get anhDaiDien {
    for (final img in danhSachAnh) {
      if (img.laAnhDaiDien && img.urlAnh.isNotEmpty) return img.urlAnh;
    }
    if (hinhAnh != null && hinhAnh!.trim().isNotEmpty) return hinhAnh!.trim();
    if (danhSachAnh.isNotEmpty && danhSachAnh.first.urlAnh.isNotEmpty) {
      return danhSachAnh.first.urlAnh;
    }
    return null;
  }

  List<String> get danhSachHinhAnh => _coverFirstUrls(
    danhSachAnh.map((item) => (item.urlAnh, item.laAnhDaiDien)),
    hinhAnh,
  );

  factory RoomTypeModel.fromJson(Map<String, dynamic> json) {
    final parsedImages = _parseRoomTypeImages(json['HinhAnhLoaiPhong']);
    final rawCover = (json['hinh_anh'] ?? json['hinhAnh']) as String?;
    String? primaryCover = rawCover;
    for (final img in parsedImages) {
      if (img.laAnhDaiDien && img.urlAnh.isNotEmpty) {
        primaryCover = img.urlAnh;
        break;
      }
    }
    if ((primaryCover == null || primaryCover.trim().isEmpty) &&
        parsedImages.isNotEmpty) {
      primaryCover = parsedImages.first.urlAnh;
    }
    final rawMaxPets =
        parseJsonInt(json['so_thu_cung_toi_da'] ?? json['soThuCungToiDa']) ?? 0;
    final parsedMaxPets = rawMaxPets > 0 ? rawMaxPets : 0;
    final rawPetFlag = RoomModel._toBool(
      json['cho_phep_thu_cung'] ?? json['choPhepThuCung'],
    );
    final petsAllowed =
        (rawPetFlag ?? (parsedMaxPets > 0)) && parsedMaxPets > 0;

    return RoomTypeModel(
      id: parseJsonInt(json['id']) ?? 0,
      maPhong: parseJsonInt(json['ma_phong'] ?? json['maPhong']) ?? 0,
      tenLoaiPhong:
          (json['ten_loai_phong'] ?? json['tenLoaiPhong'] ?? 'Hạng phòng')
              .toString()
              .trim(),
      moTa: (json['mo_ta'] ?? json['moTa']) as String?,
      dienTich: parseJsonDouble(json['dien_tich'] ?? json['dienTich']),
      loaiGiuong: (json['loai_giuong'] ?? json['loaiGiuong']) as String?,
      soGiuong: (parseJsonInt(json['so_giuong'] ?? json['soGiuong']) ?? 1)
          .clamp(1, 255),
      soKhachToiDa:
          (parseJsonInt(json['so_khach_toi_da'] ?? json['soKhachToiDa']) ?? 2)
              .clamp(1, 255),
      soLuongPhong:
          (parseJsonInt(json['so_luong_phong'] ?? json['soLuongPhong']) ?? 1)
              .clamp(1, 9999),
      giaTien: parseJsonDouble(json['gia_tien'] ?? json['giaTien']) ?? 0,
      phuThuTreEm:
          parseJsonDouble(json['phu_thu_tre_em'] ?? json['phuThuTreEm']) ?? 0,
      phuThuThuCung:
          parseJsonDouble(json['phu_thu_thu_cung'] ?? json['phuThuThuCung']) ??
          0,
      choPhepThuCung: petsAllowed,
      soThuCungToiDa: petsAllowed ? parsedMaxPets : 0,
      huongNhin: (json['huong_nhin'] ?? json['huongNhin']) as String?,
      coBuaSang:
          RoomModel._toBool(json['co_bua_sang'] ?? json['coBuaSang']) ?? false,
      coBanCong:
          RoomModel._toBool(json['co_ban_cong'] ?? json['coBanCong']) ?? false,
      coBonTam:
          RoomModel._toBool(json['co_bon_tam'] ?? json['coBonTam']) ?? false,
      phongTamRieng:
          RoomModel._toBool(json['phong_tam_rieng'] ?? json['phongTamRieng']) ??
          true,
      hinhAnh: primaryCover,
      trangThai: (json['trang_thai'] ?? json['trangThai'] ?? 'ACTIVE')
          .toString()
          .trim()
          .toUpperCase(),
      thuTu: parseJsonInt(json['thu_tu'] ?? json['thuTu']) ?? 0,
      danhSachAnh: parsedImages,
    );
  }

  static List<RoomTypeImageModel> _parseRoomTypeImages(dynamic rawList) {
    if (rawList is! List) return const [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(RoomTypeImageModel.fromJson)
        .where((item) => item.urlAnh.isNotEmpty)
        .toList();
    items.sort((a, b) {
      final orderCompare = a.thuTu.compareTo(b.thuTu);
      if (orderCompare != 0) return orderCompare;
      if (a.laAnhDaiDien != b.laAnhDaiDien) {
        return a.laAnhDaiDien ? -1 : 1;
      }
      return a.maHinhAnh.compareTo(b.maHinhAnh);
    });
    return List<RoomTypeImageModel>.unmodifiable(items);
  }
}

class RoomImageModel {
  final int maPhong;
  final int maHinhAnh;
  final bool laAnhDaiDien;
  final int thuTu;
  final String urlAnh;

  const RoomImageModel({
    required this.maPhong,
    required this.maHinhAnh,
    required this.laAnhDaiDien,
    required this.thuTu,
    required this.urlAnh,
  });

  factory RoomImageModel.fromJson(Map<String, dynamic> json) {
    final nestedImage = json['HinhAnh'] is Map<String, dynamic>
        ? json['HinhAnh'] as Map<String, dynamic>
        : null;
    final rawUrl =
        nestedImage?['url_anh'] ??
        nestedImage?['urlAnh'] ??
        json['url_anh'] ??
        json['urlAnh'] ??
        '';

    return RoomImageModel(
      maPhong: parseJsonInt(json['ma_phong'] ?? json['maPhong']) ?? 0,
      maHinhAnh:
          parseJsonInt(
            json['ma_hinh_anh'] ?? json['maHinhAnh'] ?? nestedImage?['id'],
          ) ??
          0,
      laAnhDaiDien:
          RoomModel._toBool(json['la_anh_dai_dien'] ?? json['laAnhDaiDien']) ??
          false,
      thuTu: parseJsonInt(json['thu_tu'] ?? json['thuTu']) ?? 0,
      urlAnh: rawUrl.toString().trim(),
    );
  }
}

class SleepingBedModel {
  const SleepingBedModel({required this.loaiGiuong, required this.soLuong});

  static const List<String> bedTypes = [
    'SINGLE',
    'DOUBLE',
    'QUEEN',
    'KING',
    'SUPER_KING',
    'SOFA_BED',
    'BUNK_BED',
    'EXTRA_BED',
  ];

  static const Map<String, String> _names = {
    'SINGLE': 'giường đơn',
    'DOUBLE': 'giường đôi',
    'QUEEN': 'giường Queen',
    'KING': 'giường King',
    'SUPER_KING': 'giường Super King',
    'SOFA_BED': 'sofa giường',
    'BUNK_BED': 'giường tầng',
    'EXTRA_BED': 'giường phụ',
  };

  // Sofa giường và giường phụ không có kích thước chuẩn nên không hiển thị.
  static const Map<String, String> _sizes = {
    'SINGLE': '90×200 cm',
    'DOUBLE': '140×200 cm',
    'QUEEN': '160×200 cm',
    'KING': '180×200 cm',
    'SUPER_KING': '200×200 cm',
    'BUNK_BED': '90×200 cm mỗi tầng',
  };

  /// Số người ngủ được trên một giường – chỉ dùng để gợi ý, sức chứa thật do chủ nhà xác nhận.
  static const Map<String, int> _sleeps = {
    'SINGLE': 1,
    'DOUBLE': 2,
    'QUEEN': 2,
    'KING': 2,
    'SUPER_KING': 2,
    'SOFA_BED': 1,
    'BUNK_BED': 2,
    'EXTRA_BED': 1,
  };

  final String loaiGiuong;
  final int soLuong;

  static String typeNoun(String loaiGiuong) => _names[loaiGiuong] ?? 'giường';

  static String typeName(String loaiGiuong) {
    final name = typeNoun(loaiGiuong);
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }

  static String? typeSize(String loaiGiuong) => _sizes[loaiGiuong];

  String get label => '$soLuong ${_names[loaiGiuong] ?? 'giường'}';

  String? get sizeLabel => _sizes[loaiGiuong];

  int get sleeps => (_sleeps[loaiGiuong] ?? 1) * soLuong;

  Map<String, dynamic> toJson() => {
    'loai_giuong': loaiGiuong,
    'so_luong': soLuong,
  };

  factory SleepingBedModel.fromJson(Map<String, dynamic> json) {
    return SleepingBedModel(
      loaiGiuong: (json['loai_giuong'] ?? json['loaiGiuong'] ?? '')
          .toString()
          .toUpperCase(),
      soLuong: (parseJsonInt(json['so_luong'] ?? json['soLuong']) ?? 1).clamp(
        1,
        20,
      ),
    );
  }
}

class SleepingAreaModel {
  const SleepingAreaModel({
    this.id = 0,
    required this.tenKhuVuc,
    this.loaiKhuVuc = 'PHONG_NGU',
    this.coPhongTamRieng = false,
    this.giuong = const [],
  });

  static const String bedroom = 'PHONG_NGU';
  static const String livingRoom = 'PHONG_KHACH';
  static const String other = 'KHAC';

  final int id;
  final String tenKhuVuc;
  final String loaiKhuVuc;
  final bool coPhongTamRieng;
  final List<SleepingBedModel> giuong;

  bool get isBedroom => loaiKhuVuc == bedroom;

  int get sleeps => giuong.fold(0, (sum, bed) => sum + bed.sleeps);

  Map<String, dynamic> toJson() => {
    'ten_khu_vuc': tenKhuVuc.trim(),
    'loai_khu_vuc': loaiKhuVuc,
    'co_phong_tam_rieng': coPhongTamRieng,
    'giuong': giuong.map((bed) => bed.toJson()).toList(),
  };

  factory SleepingAreaModel.fromJson(Map<String, dynamic> json) {
    final rawBeds = json['GiuongKhuVuc'] ?? json['giuong'];
    return SleepingAreaModel(
      id: parseJsonInt(json['id']) ?? 0,
      tenKhuVuc: (json['ten_khu_vuc'] ?? json['tenKhuVuc'] ?? '').toString(),
      loaiKhuVuc: (json['loai_khu_vuc'] ?? json['loaiKhuVuc'] ?? bedroom)
          .toString()
          .toUpperCase(),
      coPhongTamRieng:
          RoomModel._toBool(
            json['co_phong_tam_rieng'] ?? json['coPhongTamRieng'],
          ) ??
          false,
      giuong: rawBeds is List
          ? List<SleepingBedModel>.unmodifiable(
              rawBeds.whereType<Map<String, dynamic>>().map(
                SleepingBedModel.fromJson,
              ),
            )
          : const [],
    );
  }

  static List<SleepingAreaModel> listFromJson(dynamic rawList) {
    if (rawList is! List) return const [];
    return List<SleepingAreaModel>.unmodifiable(
      rawList.whereType<Map<String, dynamic>>().map(SleepingAreaModel.fromJson),
    );
  }
}

class RoomModel {
  final int id;
  final String tenPhong;
  final int? khach;
  final int? phongNgu;
  final int? giuong;
  final int? phongTam;
  final String? moTa;
  final double giaTien;
  final double phuThuTreEm;
  final double phuThuThuCung;

  final bool? mayGiat;
  final bool? banLa;
  final bool? tiVi;
  final bool? dieuHoa;
  final bool? wifi;
  final bool? bep;
  final bool? doXe;
  final bool? hoBoi;
  final bool choPhepThuCung;
  final int soThuCungToiDa;

  final String? hinhAnh;
  final int viTriId;
  final int hostId;
  final int loaiHinhId;

  final int deletedBy;
  final bool isDeleted;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  final String? trangThai;

  final String? tenViTri;
  final String? tinhThanh;
  final String? quocGia;
  final String? hinhAnhViTri;
  final String? tenLoaiHinh;
  final bool hoTroLoaiPhong;
  final List<RoomTypeModel> loaiPhongs;

  final String? tenChuNha;
  final String? avatarChuNha;
  final DateTime? ngayThamGiaChuNha;
  final List<RoomImageModel> danhSachAnhPhong;
  final double? diemDanhGia;
  final int soLuongDanhGia;
  final int soLuotDat;

  final double? viDo;
  final double? kinhDo;
  final bool isApproximateLocation;
  final String? diaChiChiTiet;

  final double? dienTich;

  final int? soTang;

  final int? viTriTang;

  /// Hồ bơi riêng; `false` khi có hồ bơi nghĩa là dùng chung (tòa nhà/khu).
  final bool hoBoiRieng;

  final bool chuNhaOCung;

  final List<SleepingAreaModel> khuVucNgu;

  final bool tuLanh;

  final bool dungCuNauAn;

  final bool bbq;

  final bool khuVuiChoiTreEm;

  final bool tienIchTreEm;

  final bool phongKhach;

  final bool phongAn;

  final bool banCong;

  final bool sanVuon;

  const RoomModel({
    required this.id,
    required this.tenPhong,
    this.khach,
    this.phongNgu,
    this.giuong,
    this.phongTam,
    this.moTa,
    required this.giaTien,
    this.phuThuTreEm = 0,
    this.phuThuThuCung = 0,
    this.mayGiat,
    this.banLa,
    this.tiVi,
    this.dieuHoa,
    this.wifi,
    this.bep,
    this.doXe,
    this.hoBoi,
    this.choPhepThuCung = false,
    this.soThuCungToiDa = 0,
    this.hinhAnh,
    required this.viTriId,
    required this.hostId,
    required this.loaiHinhId,
    this.deletedBy = 0,
    this.isDeleted = false,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.trangThai,
    this.tenViTri,
    this.tinhThanh,
    this.quocGia,
    this.hinhAnhViTri,
    this.tenLoaiHinh,
    this.hoTroLoaiPhong = false,
    this.loaiPhongs = const [],
    this.tenChuNha,
    this.avatarChuNha,
    this.ngayThamGiaChuNha,
    this.danhSachAnhPhong = const [],
    this.diemDanhGia,
    this.soLuongDanhGia = 0,
    this.soLuotDat = 0,
    this.viDo,
    this.kinhDo,
    this.isApproximateLocation = false,
    this.diaChiChiTiet,
    this.dienTich,
    this.soTang,
    this.viTriTang,
    this.hoBoiRieng = false,
    this.chuNhaOCung = false,
    this.khuVucNgu = const [],
    this.tuLanh = false,
    this.dungCuNauAn = false,
    this.bbq = false,
    this.khuVuiChoiTreEm = false,
    this.tienIchTreEm = false,
    this.phongKhach = false,
    this.phongAn = false,
    this.banCong = false,
    this.sanVuon = false,
  });

  bool get isHotel => hoTroLoaiPhong;

  /// Sức chứa gợi ý từ bố trí giường (0 nếu chưa khai báo). Chỉ để gợi ý, không thay `khach`.
  int get suggestedCapacity =>
      khuVucNgu.fold(0, (sum, area) => sum + area.sleeps);

  List<RoomTypeModel> get activeLoaiPhongs =>
      loaiPhongs.where((item) => item.isActive).toList(growable: false);

  bool get hasActiveRoomTypes => activeLoaiPhongs.isNotEmpty;

  /// Giá mỗi đêm thực tế để hiển thị (với Khách sạn có hạng phòng `ACTIVE`, lấy giá hạng thấp nhất).
  double get effectiveNightlyPrice {
    if (isHotel && hasActiveRoomTypes) {
      double? lowest;
      for (final type in activeLoaiPhongs) {
        if (type.giaTien > 0 && (lowest == null || type.giaTien < lowest)) {
          lowest = type.giaTien;
        }
      }
      if (lowest != null) return lowest;
    }
    return giaTien;
  }

  bool get hasCoordinates =>
      viDo != null &&
      kinhDo != null &&
      viDo != 0 &&
      kinhDo != 0 &&
      viDo!.isFinite &&
      kinhDo!.isFinite;

  /// `true` khi phòng có tọa độ riêng chính xác (`Phong.vi_do`, `Phong.kinh_do`), không phải tọa độ trung tâm khu vực.
  bool get hasExactCoordinates => hasCoordinates && !isApproximateLocation;

  String get diaDiemHienThi {
    final parts = <String>[
      if (tenViTri != null && tenViTri!.trim().isNotEmpty) tenViTri!.trim(),
      if (tinhThanh != null && tinhThanh!.trim().isNotEmpty) tinhThanh!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    if (quocGia != null && quocGia!.trim().isNotEmpty) quocGia!.trim();
    return 'Việt Nam';
  }

  String get diaChiDayDu {
    final parts = <String>[
      if (diaChiChiTiet != null && diaChiChiTiet!.trim().isNotEmpty)
        diaChiChiTiet!.trim(),
      if (tenViTri != null && tenViTri!.trim().isNotEmpty) tenViTri!.trim(),
      if (tinhThanh != null && tinhThanh!.trim().isNotEmpty) tinhThanh!.trim(),
      if (quocGia != null && quocGia!.trim().isNotEmpty) quocGia!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    return 'Việt Nam';
  }

  String? get anhDaiDien {
    for (final img in danhSachAnhPhong) {
      if (img.laAnhDaiDien && img.urlAnh.isNotEmpty) {
        return img.urlAnh;
      }
    }
    if (hinhAnh != null && hinhAnh!.trim().isNotEmpty) {
      return hinhAnh!.trim();
    }
    if (danhSachAnhPhong.isNotEmpty &&
        danhSachAnhPhong.first.urlAnh.isNotEmpty) {
      return danhSachAnhPhong.first.urlAnh;
    }
    return null;
  }

  List<String> get danhSachHinhAnh => _coverFirstUrls(
    danhSachAnhPhong.map((item) => (item.urlAnh, item.laAnhDaiDien)),
    hinhAnh,
  );

  /// Toàn bộ ảnh thật dùng để trình bày trên thẻ & thư viện ảnh:
  /// ưu tiên ảnh bìa + ảnh chung của phòng trước, sau đó nối thêm ảnh không trùng lặp
  /// từ các hạng phòng đang mở bán (nếu là loại hình Khách sạn).
  List<String> get danhSachHinhAnhTrinhBay {
    final seen = <String>{};
    final result = <String>[];

    void addUrl(String raw) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || !seen.add(trimmed)) return;
      result.add(trimmed);
    }

    for (final url in danhSachHinhAnh) {
      addUrl(url);
    }
    if (isHotel) {
      for (final roomType in activeLoaiPhongs) {
        for (final url in roomType.danhSachHinhAnh) {
          addUrl(url);
        }
      }
    }
    return List<String>.unmodifiable(result);
  }

  RoomModel enrichFrom({
    RoomModel? fullRoom,
    String? fallbackTenViTri,
    String? fallbackTinhThanh,
    String? fallbackQuocGia,
    String? fallbackHinhAnhViTri,
  }) {
    final resolvedMaxPets = soThuCungToiDa > 0
        ? soThuCungToiDa
        : (fullRoom?.soThuCungToiDa ?? 0);
    final resolvedPetsAllowed =
        (choPhepThuCung || (fullRoom?.choPhepThuCung ?? false)) &&
        resolvedMaxPets > 0;

    return RoomModel(
      id: id,
      tenPhong: tenPhong,
      khach: khach ?? fullRoom?.khach,
      phongNgu: phongNgu ?? fullRoom?.phongNgu,
      giuong: giuong ?? fullRoom?.giuong,
      phongTam: phongTam ?? fullRoom?.phongTam,
      moTa: moTa ?? fullRoom?.moTa,
      giaTien: giaTien > 0 ? giaTien : (fullRoom?.giaTien ?? 0),
      phuThuTreEm: phuThuTreEm > 0 ? phuThuTreEm : (fullRoom?.phuThuTreEm ?? 0),
      phuThuThuCung: phuThuThuCung > 0
          ? phuThuThuCung
          : (fullRoom?.phuThuThuCung ?? 0),
      mayGiat: mayGiat ?? fullRoom?.mayGiat,
      banLa: banLa ?? fullRoom?.banLa,
      tiVi: tiVi ?? fullRoom?.tiVi,
      dieuHoa: dieuHoa ?? fullRoom?.dieuHoa,
      wifi: wifi ?? fullRoom?.wifi,
      bep: bep ?? fullRoom?.bep,
      doXe: doXe ?? fullRoom?.doXe,
      hoBoi: hoBoi ?? fullRoom?.hoBoi,
      choPhepThuCung: resolvedPetsAllowed,
      soThuCungToiDa: resolvedPetsAllowed ? resolvedMaxPets : 0,
      hinhAnh: (hinhAnh != null && hinhAnh!.trim().isNotEmpty)
          ? hinhAnh
          : fullRoom?.anhDaiDien,
      viTriId: viTriId > 0 ? viTriId : (fullRoom?.viTriId ?? 0),
      hostId: hostId > 0 ? hostId : (fullRoom?.hostId ?? 0),
      loaiHinhId: loaiHinhId > 0 ? loaiHinhId : (fullRoom?.loaiHinhId ?? 0),
      deletedBy: deletedBy,
      isDeleted: isDeleted,
      deletedAt: deletedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      trangThai: trangThai ?? fullRoom?.trangThai,
      tenViTri: tenViTri ?? fullRoom?.tenViTri ?? fallbackTenViTri,
      tinhThanh: tinhThanh ?? fullRoom?.tinhThanh ?? fallbackTinhThanh,
      quocGia: quocGia ?? fullRoom?.quocGia ?? fallbackQuocGia,
      hinhAnhViTri:
          hinhAnhViTri ?? fullRoom?.hinhAnhViTri ?? fallbackHinhAnhViTri,
      tenLoaiHinh: tenLoaiHinh ?? fullRoom?.tenLoaiHinh,
      hoTroLoaiPhong: hoTroLoaiPhong || (fullRoom?.hoTroLoaiPhong ?? false),
      loaiPhongs: loaiPhongs.isNotEmpty
          ? loaiPhongs
          : (fullRoom?.loaiPhongs ?? const []),
      tenChuNha: tenChuNha ?? fullRoom?.tenChuNha,
      avatarChuNha: avatarChuNha ?? fullRoom?.avatarChuNha,
      ngayThamGiaChuNha: ngayThamGiaChuNha ?? fullRoom?.ngayThamGiaChuNha,
      danhSachAnhPhong: danhSachAnhPhong.isNotEmpty
          ? danhSachAnhPhong
          : (fullRoom?.danhSachAnhPhong ?? const []),
      diemDanhGia: diemDanhGia ?? fullRoom?.diemDanhGia,
      soLuongDanhGia: soLuongDanhGia > 0
          ? soLuongDanhGia
          : (fullRoom?.soLuongDanhGia ?? 0),
      soLuotDat: soLuotDat > 0 ? soLuotDat : (fullRoom?.soLuotDat ?? 0),
      viDo: hasExactCoordinates
          ? viDo
          : (fullRoom?.hasExactCoordinates == true
                ? fullRoom!.viDo
                : (viDo ?? fullRoom?.viDo)),
      kinhDo: hasExactCoordinates
          ? kinhDo
          : (fullRoom?.hasExactCoordinates == true
                ? fullRoom!.kinhDo
                : (kinhDo ?? fullRoom?.kinhDo)),
      isApproximateLocation:
          !(hasExactCoordinates || (fullRoom?.hasExactCoordinates ?? false)),
      diaChiChiTiet: diaChiChiTiet ?? fullRoom?.diaChiChiTiet,
      dienTich: dienTich ?? fullRoom?.dienTich,
      soTang: soTang ?? fullRoom?.soTang,
      viTriTang: viTriTang ?? fullRoom?.viTriTang,
      hoBoiRieng: hoBoiRieng || (fullRoom?.hoBoiRieng ?? false),
      chuNhaOCung: chuNhaOCung || (fullRoom?.chuNhaOCung ?? false),
      khuVucNgu: khuVucNgu.isNotEmpty
          ? khuVucNgu
          : (fullRoom?.khuVucNgu ?? const []),
      tuLanh: tuLanh || (fullRoom?.tuLanh ?? false),
      dungCuNauAn: dungCuNauAn || (fullRoom?.dungCuNauAn ?? false),
      bbq: bbq || (fullRoom?.bbq ?? false),
      khuVuiChoiTreEm: khuVuiChoiTreEm || (fullRoom?.khuVuiChoiTreEm ?? false),
      tienIchTreEm: tienIchTreEm || (fullRoom?.tienIchTreEm ?? false),
      phongKhach: phongKhach || (fullRoom?.phongKhach ?? false),
      phongAn: phongAn || (fullRoom?.phongAn ?? false),
      banCong: banCong || (fullRoom?.banCong ?? false),
      sanVuon: sanVuon || (fullRoom?.sanVuon ?? false),
    );
  }

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    final viTri = json['ViTri'] is Map<String, dynamic>
        ? json['ViTri'] as Map<String, dynamic>
        : null;
    final loaiHinh = json['LoaiHinhKinhDoanh'] is Map<String, dynamic>
        ? json['LoaiHinhKinhDoanh'] as Map<String, dynamic>
        : (json['LoaiHinh'] is Map<String, dynamic>
              ? json['LoaiHinh'] as Map<String, dynamic>
              : null);
    final host = json['NguoiDung'] is Map<String, dynamic>
        ? json['NguoiDung'] as Map<String, dynamic>
        : (json['Host'] is Map<String, dynamic>
              ? json['Host'] as Map<String, dynamic>
              : null);

    final parsedImages = _parseRoomImages(json['HinhAnhPhong']);
    final fallbackUrls = parsedImages.map((item) => item.urlAnh).toList();
    final rawCover = (json['hinh_anh'] ?? json['hinhAnh']) as String?;
    String? primaryCover = rawCover;
    for (final img in parsedImages) {
      if (img.laAnhDaiDien && img.urlAnh.isNotEmpty) {
        primaryCover = img.urlAnh;
        break;
      }
    }
    if ((primaryCover == null || primaryCover.trim().isEmpty) &&
        fallbackUrls.isNotEmpty) {
      primaryCover = fallbackUrls.first;
    }

    final ratingStats = _parseRatingStats(json['BinhLuan']);
    final rawMaxPets =
        parseJsonInt(json['so_thu_cung_toi_da'] ?? json['soThuCungToiDa']) ?? 0;
    final parsedMaxPets = rawMaxPets > 0 ? rawMaxPets : 0;
    final rawPetFlag = _toBool(
      json['cho_phep_thu_cung'] ?? json['choPhepThuCung'],
    );
    final resolvedPetsAllowed =
        (rawPetFlag ?? (parsedMaxPets > 0)) && parsedMaxPets > 0;
    final ownLat = parseJsonDouble(json['vi_do'] ?? json['viDo']);
    final ownLng = parseJsonDouble(json['kinh_do'] ?? json['kinhDo']);
    final hasOwnCoords =
        ownLat != null &&
        ownLng != null &&
        ownLat != 0 &&
        ownLng != 0 &&
        ownLat.isFinite &&
        ownLng.isFinite;
    final resolvedLat = hasOwnCoords
        ? ownLat
        : parseJsonDouble(viTri?['vi_do_trung_tam'] ?? viTri?['viDoTrungTam']);
    final resolvedLng = hasOwnCoords
        ? ownLng
        : parseJsonDouble(
            viTri?['kinh_do_trung_tam'] ?? viTri?['kinhDoTrungTam'],
          );

    return RoomModel(
      id: parseJsonInt(json['id']) ?? 0,
      tenPhong: (json['ten_phong'] ?? json['tenPhong'] ?? 'Phòng lưu trú')
          .toString(),
      khach: parseJsonInt(json['khach']),
      phongNgu: parseJsonInt(json['phong_ngu'] ?? json['phongNgu']),
      giuong: parseJsonInt(json['giuong']),
      phongTam: parseJsonInt(json['phong_tam'] ?? json['phongTam']),
      moTa: (json['mo_ta'] ?? json['moTa']) as String?,
      giaTien: parseJsonDouble(json['gia_tien'] ?? json['giaTien']) ?? 0,
      phuThuTreEm:
          parseJsonDouble(json['phu_thu_tre_em'] ?? json['phuThuTreEm']) ?? 0,
      phuThuThuCung:
          parseJsonDouble(json['phu_thu_thu_cung'] ?? json['phuThuThuCung']) ??
          0,
      mayGiat: _toBool(json['may_giat'] ?? json['mayGiat']),
      banLa: _toBool(json['ban_la'] ?? json['banLa']),
      tiVi: _toBool(json['ti_vi'] ?? json['tiVi']),
      dieuHoa: _toBool(json['dieu_hoa'] ?? json['dieuHoa']),
      wifi: _toBool(json['wifi']),
      bep: _toBool(json['bep']),
      doXe: _toBool(json['do_xe'] ?? json['doXe']),
      hoBoi: _toBool(json['ho_boi'] ?? json['hoBoi']),
      choPhepThuCung: resolvedPetsAllowed,
      soThuCungToiDa: resolvedPetsAllowed ? parsedMaxPets : 0,
      hinhAnh: primaryCover,
      viTriId:
          parseJsonInt(
            json['vi_tri_Id'] ??
                json['vi_tri_id'] ??
                json['viTriId'] ??
                viTri?['id'],
          ) ??
          0,
      hostId:
          parseJsonInt(json['host_id'] ?? json['hostId'] ?? host?['id']) ?? 0,
      loaiHinhId:
          parseJsonInt(
            json['loai_hinh_id'] ?? json['loaiHinhId'] ?? loaiHinh?['id'],
          ) ??
          0,
      deletedBy: parseJsonInt(json['deletedBy']) ?? 0,
      isDeleted: _toBool(json['isDeleted']) ?? false,
      deletedAt: _toDateTime(json['deletedAt']),
      createdAt:
          _toDateTime(json['createdAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          _toDateTime(json['updatedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      trangThai: (json['trang_thai'] ?? json['trangThai']) as String?,
      tenViTri:
          (viTri?['ten_vi_tri'] ?? json['ten_vi_tri'] ?? json['tenViTri'])
              as String?,
      tinhThanh:
          (viTri?['tinh_thanh'] ?? json['tinh_thanh'] ?? json['tinhThanh'])
              as String?,
      quocGia:
          (viTri?['quoc_gia'] ?? json['quoc_gia'] ?? json['quocGia'])
              as String?,
      hinhAnhViTri:
          (viTri?['hinh_anh'] ??
                  json['hinh_anh_vi_tri'] ??
                  json['hinhAnhViTri'])
              as String?,
      tenLoaiHinh:
          (loaiHinh?['ten_loai'] ??
                  json['ten_loai_hinh'] ??
                  json['tenLoaiHinh'])
              as String?,
      hoTroLoaiPhong:
          _toBool(
            loaiHinh?['ho_tro_loai_phong'] ??
                loaiHinh?['hoTroLoaiPhong'] ??
                json['ho_tro_loai_phong'] ??
                json['hoTroLoaiPhong'],
          ) ??
          ((parseJsonInt(
                    json['loai_hinh_id'] ??
                        json['loaiHinhId'] ??
                        loaiHinh?['id'],
                  ) ??
                  0) ==
              4),
      loaiPhongs: _parseRoomTypes(json['LoaiPhong'] ?? json['loaiPhong']),
      tenChuNha:
          (host?['name'] ?? json['ten_chu_nha'] ?? json['tenChuNha'])
              as String?,
      avatarChuNha:
          (host?['avatar'] ?? json['avatar_chu_nha'] ?? json['avatarChuNha'])
              as String?,
      ngayThamGiaChuNha: _toDateTime(
        host?['createdAt'] ??
            json['ngay_tham_gia_chu_nha'] ??
            json['ngayThamGiaChuNha'],
      ),
      danhSachAnhPhong: parsedImages,
      diemDanhGia: ratingStats.average,
      soLuongDanhGia: ratingStats.count,
      soLuotDat:
          (parseJsonInt(
                    json['so_luot_dat'] ??
                        json['bookingCount'] ??
                        json['soLuotDat'],
                  ) ??
                  0)
              .clamp(0, 9999999),
      viDo: resolvedLat,
      kinhDo: resolvedLng,
      isApproximateLocation: !hasOwnCoords,
      diaChiChiTiet:
          (json['dia_chi_chi_tiet'] ?? json['diaChiChiTiet']) as String?,
      dienTich: parseJsonDouble(json['dien_tich'] ?? json['dienTich']),
      soTang: parseJsonInt(json['so_tang'] ?? json['soTang']),
      viTriTang: parseJsonInt(json['vi_tri_tang'] ?? json['viTriTang']),
      hoBoiRieng: _toBool(json['ho_boi_rieng'] ?? json['hoBoiRieng']) ?? false,
      chuNhaOCung:
          _toBool(json['chu_nha_o_cung'] ?? json['chuNhaOCung']) ?? false,
      khuVucNgu: SleepingAreaModel.listFromJson(
        json['KhuVucNgu'] ?? json['khuVucNgu'],
      ),
      tuLanh: _toBool(json['tu_lanh'] ?? json['tuLanh']) ?? false,
      dungCuNauAn:
          _toBool(json['dung_cu_nau_an'] ?? json['dungCuNauAn']) ?? false,
      bbq: _toBool(json['bbq'] ?? json['bbq']) ?? false,
      khuVuiChoiTreEm:
          _toBool(json['khu_vui_choi_tre_em'] ?? json['khuVuiChoiTreEm']) ??
          false,
      tienIchTreEm:
          _toBool(json['tien_ich_tre_em'] ?? json['tienIchTreEm']) ?? false,
      phongKhach: _toBool(json['phong_khach'] ?? json['phongKhach']) ?? false,
      phongAn: _toBool(json['phong_an'] ?? json['phongAn']) ?? false,
      banCong: _toBool(json['ban_cong'] ?? json['banCong']) ?? false,
      sanVuon: _toBool(json['san_vuon'] ?? json['sanVuon']) ?? false,
    );
  }

  static ({double? average, int count}) _parseRatingStats(dynamic rawComments) {
    if (rawComments is! List || rawComments.isEmpty) {
      return (average: null, count: 0);
    }
    int totalStars = 0;
    int validCount = 0;
    for (final item in rawComments) {
      if (item is Map<String, dynamic>) {
        if (_toBool(item['isDeleted']) == true) continue;
        final stars = parseJsonInt(item['sao_binh_luan']);
        if (stars != null && stars > 0) {
          totalStars += stars.clamp(1, 5);
          validCount++;
        }
      }
    }
    if (validCount == 0) return (average: null, count: 0);
    return (average: totalStars / validCount, count: validCount);
  }

  static List<RoomTypeModel> _parseRoomTypes(dynamic rawList) {
    if (rawList is! List) return const [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .where((item) => _toBool(item['isDeleted']) != true)
        .map(RoomTypeModel.fromJson)
        .where((item) => item.id > 0)
        .toList();
    items.sort((a, b) {
      final orderCmp = a.thuTu.compareTo(b.thuTu);
      if (orderCmp != 0) return orderCmp;
      final priceCmp = a.giaTien.compareTo(b.giaTien);
      if (priceCmp != 0) return priceCmp;
      return a.id.compareTo(b.id);
    });
    return List<RoomTypeModel>.unmodifiable(items);
  }

  static List<RoomImageModel> _parseRoomImages(dynamic rawList) {
    if (rawList is! List) return const [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(RoomImageModel.fromJson)
        .where((item) => item.urlAnh.isNotEmpty)
        .toList();
    items.sort((a, b) {
      final orderCompare = a.thuTu.compareTo(b.thuTu);
      if (orderCompare != 0) return orderCompare;
      if (a.laAnhDaiDien != b.laAnhDaiDien) {
        return a.laAnhDaiDien ? -1 : 1;
      }
      return a.maHinhAnh.compareTo(b.maHinhAnh);
    });
    return List<RoomImageModel>.unmodifiable(items);
  }

  static bool? _toBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return null;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

List<String> _coverFirstUrls(
  Iterable<(String url, bool isCover)> images,
  String? coverColumn,
) {
  final valid = images.where((item) => item.$1.isNotEmpty).toList();
  if (valid.isEmpty) {
    final cover = coverColumn?.trim() ?? '';
    return cover.isEmpty ? const [] : [cover];
  }
  return [
    ...valid.where((item) => item.$2).take(1).map((item) => item.$1),
    ...valid.where((item) => !item.$2).map((item) => item.$1),
    // Dữ liệu lỗi có nhiều ảnh cùng là đại diện: giữ lại các ảnh thừa ở cuối, không làm mất ảnh.
    ...valid.where((item) => item.$2).skip(1).map((item) => item.$1),
  ];
}
