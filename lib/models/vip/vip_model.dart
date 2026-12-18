import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:flutter/material.dart';

Color parseHexColor(String? hex, {Color fallback = const Color(0xFFCD7F32)}) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  }
  if (cleaned.length == 8) {
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}

class VipTierModel {
  const VipTierModel({
    required this.id,
    required this.maHang,
    required this.tenHang,
    this.moTa,
    this.quyenLoiMoTa,
    this.quyenLoiList = const [],
    required this.thuTuCap,
    required this.chiTieuToiThieu,
    required this.soDonToiThieu,
    required this.chiTieuDuyTri,
    required this.soDonDuyTri,
    required this.tyLeGiamGia,
    this.giamToiDaMoiDon,
    this.thoiHanThang,
    this.mauHuyHieu,
    required this.trangThai,
    this.soThanhVien = 0,
  });

  final int id;
  final String maHang;
  final String tenHang;
  final String? moTa;
  final String? quyenLoiMoTa;
  final List<String> quyenLoiList;
  final int thuTuCap;
  final double chiTieuToiThieu;
  final int soDonToiThieu;
  final double chiTieuDuyTri;
  final int soDonDuyTri;
  final double tyLeGiamGia;
  final double? giamToiDaMoiDon;
  final int? thoiHanThang;
  final String? mauHuyHieu;
  final String trangThai;
  final int soThanhVien;

  bool get isActive => trangThai.toUpperCase() == 'ACTIVE';

  Color get badgeColor {
    if (mauHuyHieu != null && mauHuyHieu!.isNotEmpty) {
      return parseHexColor(mauHuyHieu);
    }
    switch (maHang.toUpperCase()) {
      case 'DIAMOND':
        return const Color(0xFF2563EB);
      case 'PLATINUM':
        return const Color(0xFF0EA5E9);
      case 'GOLD':
        return const Color(0xFFD4AF37);
      case 'SILVER':
        return const Color(0xFF64748B);
      case 'BRONZE':
      default:
        return const Color(0xFFCD7F32);
    }
  }

  factory VipTierModel.fromJson(Map<String, dynamic> json) {
    final rawBenefits = json['quyen_loi_list'];
    final benefits = rawBenefits is List
        ? rawBenefits
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList()
        : (json['quyen_loi_mo_ta']?.toString() ?? '')
              .split(RegExp(r'\r?\n'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();

    return VipTierModel(
      id: parseJsonInt(json['id']) ?? 0,
      maHang: (json['ma_hang'] ?? '').toString(),
      tenHang: (json['ten_hang'] ?? '').toString(),
      moTa: _nonEmpty(json['mo_ta']),
      quyenLoiMoTa: _nonEmpty(json['quyen_loi_mo_ta']),
      quyenLoiList: benefits,
      thuTuCap: parseJsonInt(json['thu_tu_cap']) ?? 0,
      chiTieuToiThieu: parseJsonDouble(json['chi_tieu_toi_thieu']) ?? 0,
      soDonToiThieu: parseJsonInt(json['so_don_toi_thieu']) ?? 0,
      chiTieuDuyTri: parseJsonDouble(json['chi_tieu_duy_tri']) ?? 0,
      soDonDuyTri: parseJsonInt(json['so_don_duy_tri']) ?? 0,
      tyLeGiamGia: parseJsonDouble(json['ty_le_giam_gia']) ?? 0,
      giamToiDaMoiDon: parseJsonDouble(json['giam_toi_da_moi_don']),
      thoiHanThang: parseJsonInt(json['thoi_han_thang']),
      mauHuyHieu: _nonEmpty(json['mau_huy_hieu']),
      trangThai: (json['trang_thai'] ?? 'ACTIVE').toString(),
      soThanhVien: parseJsonInt(json['so_thanh_vien']) ?? 0,
    );
  }
}

class VipMemberModel {
  const VipMemberModel({
    required this.id,
    required this.maNguoiDung,
    required this.hangVipId,
    required this.tongChiTieuXetHang,
    required this.tongChiTieuTichLuy,
    required this.tongDonHoanThanh,
    required this.ngayDatHang,
    this.ngayHetHan,
    required this.trangThai,
    this.ghiChu,
    this.hangVip,
    this.userName,
    this.userEmail,
    this.userPhone,
  });

  final int id;
  final int maNguoiDung;
  final int hangVipId;
  final double tongChiTieuXetHang;
  final double tongChiTieuTichLuy;
  final int tongDonHoanThanh;
  final DateTime ngayDatHang;
  final DateTime? ngayHetHan;
  final String trangThai;
  final String? ghiChu;
  final VipTierModel? hangVip;
  final String? userName;
  final String? userEmail;
  final String? userPhone;

  bool get isSuspended => trangThai.toUpperCase() == 'SUSPENDED';

  String get statusLabel {
    switch (trangThai.toUpperCase()) {
      case 'ACTIVE':
        return 'Đang hoạt động';
      case 'SUSPENDED':
        return 'Tạm khóa VIP';
      case 'EXPIRED':
        return 'Hết chu kỳ';
      default:
        return trangThai;
    }
  }

  factory VipMemberModel.fromJson(Map<String, dynamic> json) {
    final rawTier = json['HangVip'];
    final rawUser = json['NguoiDung'];
    return VipMemberModel(
      id: parseJsonInt(json['id']) ?? 0,
      maNguoiDung: parseJsonInt(json['ma_nguoi_dung']) ?? 0,
      hangVipId: parseJsonInt(json['hang_vip_id']) ?? 0,
      tongChiTieuXetHang: parseJsonDouble(json['tong_chi_tieu_xet_hang']) ?? 0,
      tongChiTieuTichLuy: parseJsonDouble(json['tong_chi_tieu_tich_luy']) ?? 0,
      tongDonHoanThanh: parseJsonInt(json['tong_don_hoan_thanh']) ?? 0,
      ngayDatHang: _toDate(json['ngay_dat_hang']) ?? DateTime.now(),
      ngayHetHan: _toDate(json['ngay_het_han']),
      trangThai: (json['trang_thai'] ?? 'ACTIVE').toString(),
      ghiChu: _nonEmpty(json['ghi_chu']),
      hangVip: rawTier is Map<String, dynamic>
          ? VipTierModel.fromJson(rawTier)
          : null,
      userName: rawUser is Map<String, dynamic>
          ? _nonEmpty(rawUser['name'])
          : null,
      userEmail: rawUser is Map<String, dynamic>
          ? _nonEmpty(rawUser['email'])
          : null,
      userPhone: rawUser is Map<String, dynamic>
          ? _nonEmpty(rawUser['phone'])
          : null,
    );
  }
}

class VipProgressModel {
  const VipProgressModel({
    required this.currentSpend,
    required this.targetSpend,
    required this.missingSpend,
    required this.spendPercent,
    required this.currentOrders,
    required this.targetOrders,
    required this.missingOrders,
    required this.ordersPercent,
  });

  final double currentSpend;
  final double targetSpend;
  final double missingSpend;
  final int spendPercent;
  final int currentOrders;
  final int targetOrders;
  final int missingOrders;
  final int ordersPercent;

  factory VipProgressModel.fromJson(Map<String, dynamic> json) {
    return VipProgressModel(
      currentSpend: parseJsonDouble(json['current_spend']) ?? 0,
      targetSpend: parseJsonDouble(json['target_spend']) ?? 0,
      missingSpend: parseJsonDouble(json['missing_spend']) ?? 0,
      spendPercent: (parseJsonInt(json['spend_percent']) ?? 0).clamp(0, 100),
      currentOrders: parseJsonInt(json['current_orders']) ?? 0,
      targetOrders: parseJsonInt(json['target_orders']) ?? 0,
      missingOrders: parseJsonInt(json['missing_orders']) ?? 0,
      ordersPercent: (parseJsonInt(json['orders_percent']) ?? 0).clamp(0, 100),
    );
  }
}

class VipHistoryModel {
  const VipHistoryModel({
    required this.id,
    required this.loaiThayDoi,
    required this.trangThaiMoi,
    required this.chiTieuTaiThoiDiem,
    required this.soDonTaiThoiDiem,
    this.datPhongId,
    this.lyDo,
    this.oldTierName,
    this.newTierName,
    required this.createdAt,
  });

  final int id;
  final String loaiThayDoi;
  final String trangThaiMoi;
  final double chiTieuTaiThoiDiem;
  final int soDonTaiThoiDiem;
  final int? datPhongId;
  final String? lyDo;
  final String? oldTierName;
  final String? newTierName;
  final DateTime createdAt;

  String get changeTypeLabel {
    switch (loaiThayDoi.toUpperCase()) {
      case 'INIT':
        return 'Khởi tạo hạng';
      case 'UPGRADE':
        return 'Thăng hạng';
      case 'DOWNGRADE':
        return 'Hạ hạng';
      case 'RENEW':
        return 'Gia hạn hạng';
      case 'SUSPEND':
        return 'Tạm khóa VIP';
      case 'RESTORE':
        return 'Khôi phục VIP';
      case 'MANUAL_ADJUST':
        return 'Điều chỉnh bởi Admin';
      default:
        return loaiThayDoi;
    }
  }

  factory VipHistoryModel.fromJson(Map<String, dynamic> json) {
    final oldTier = json['HangVip_LichSuHangVip_hang_vip_cu_idToHangVip'];
    final newTier = json['HangVip_LichSuHangVip_hang_vip_moi_idToHangVip'];
    return VipHistoryModel(
      id: parseJsonInt(json['id']) ?? 0,
      loaiThayDoi: (json['loai_thay_doi'] ?? '').toString(),
      trangThaiMoi: (json['trang_thai_moi'] ?? 'ACTIVE').toString(),
      chiTieuTaiThoiDiem: parseJsonDouble(json['chi_tieu_tai_thoi_diem']) ?? 0,
      soDonTaiThoiDiem: parseJsonInt(json['so_don_tai_thoi_diem']) ?? 0,
      datPhongId: parseJsonInt(json['dat_phong_id']),
      lyDo: _nonEmpty(json['ly_do']),
      oldTierName: oldTier is Map<String, dynamic>
          ? _nonEmpty(oldTier['ten_hang'])
          : null,
      newTierName: newTier is Map<String, dynamic>
          ? _nonEmpty(newTier['ten_hang'])
          : null,
      createdAt: _toDate(json['createdAt']) ?? DateTime.now(),
    );
  }
}

class MyVipOverviewModel {
  const MyVipOverviewModel({
    this.member,
    this.nextTier,
    this.progress,
    this.allTiers = const [],
    this.recentHistory = const [],
  });

  final VipMemberModel? member;
  final VipTierModel? nextTier;
  final VipProgressModel? progress;
  final List<VipTierModel> allTiers;
  final List<VipHistoryModel> recentHistory;

  factory MyVipOverviewModel.fromJson(Map<String, dynamic> json) {
    final rawMember = json['member'];
    final rawNext = json['next_tier'];
    final rawProgress = json['progress'];
    final rawTiers = json['all_tiers'];
    final rawHistory = json['recent_history'];

    return MyVipOverviewModel(
      member: rawMember is Map<String, dynamic>
          ? VipMemberModel.fromJson(rawMember)
          : null,
      nextTier: rawNext is Map<String, dynamic>
          ? VipTierModel.fromJson(rawNext)
          : null,
      progress: rawProgress is Map<String, dynamic>
          ? VipProgressModel.fromJson(rawProgress)
          : null,
      allTiers: rawTiers is List
          ? rawTiers
                .whereType<Map<String, dynamic>>()
                .map(VipTierModel.fromJson)
                .toList(growable: false)
          : const [],
      recentHistory: rawHistory is List
          ? rawHistory
                .whereType<Map<String, dynamic>>()
                .map(VipHistoryModel.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v.toLocal();
  return DateTime.tryParse(v.toString())?.toLocal();
}

String? _nonEmpty(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}
