import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/vip/vip_model.dart';

class VoucherModel {
  const VoucherModel({
    required this.id,
    required this.maVoucher,
    required this.tenVoucher,
    this.moTa,
    required this.loaiGiamGia,
    required this.giaTriGiam,
    this.giamToiDa,
    required this.donToiThieu,
    this.soLuongPhatHanh,
    required this.soLuongDaDung,
    required this.gioiHanMoiKhach,
    required this.kieuPhanPhoi,
    required this.doiTuongApDung,
    this.hangVipToiThieuId,
    this.hangVipToiThieuTen,
    required this.phamViApDung,
    this.maPhong,
    this.loaiHinhId,
    this.viTriId,
    this.choPhepDungChungVip = true,
    required this.ngayBatDau,
    required this.ngayKetThuc,
    this.soNgayHieuLucSauNhan,
    required this.trangThai,
    this.daLuu = false,
    this.voucherKhachHangId,
    this.duDieuKienVip = true,
    this.coTheLuu = false,
    this.soLuotTrongVi = 0,
  });

  final int id;
  final String maVoucher;
  final String tenVoucher;
  final String? moTa;
  final String loaiGiamGia;
  final double giaTriGiam;
  final double? giamToiDa;
  final double donToiThieu;
  final int? soLuongPhatHanh;
  final int soLuongDaDung;
  final int gioiHanMoiKhach;
  final String kieuPhanPhoi;
  final String doiTuongApDung;
  final int? hangVipToiThieuId;
  final String? hangVipToiThieuTen;
  final String phamViApDung;
  final int? maPhong;
  final int? loaiHinhId;
  final int? viTriId;
  final bool choPhepDungChungVip;
  final DateTime ngayBatDau;
  final DateTime ngayKetThuc;
  final int? soNgayHieuLucSauNhan;
  final String trangThai;
  final bool daLuu;
  final int? voucherKhachHangId;
  final bool duDieuKienVip;
  final bool coTheLuu;
  final int soLuotTrongVi;

  bool get isPercent => loaiGiamGia.toUpperCase() == 'PERCENT';
  bool get isActive => trangThai.toUpperCase() == 'ACTIVE';

  String get discountHeadline {
    if (isPercent) {
      final rateStr = giaTriGiam == giaTriGiam.roundToDouble()
          ? '${giaTriGiam.round()}%'
          : '$giaTriGiam%';
      if (giamToiDa != null && giamToiDa! > 0) {
        return 'Giảm $rateStr (tối đa ${formatVnd(giamToiDa!)})';
      }
      return 'Giảm $rateStr';
    }
    return 'Giảm ${formatVnd(giaTriGiam)}';
  }

  String get statusLabel {
    switch (trangThai.toUpperCase()) {
      case 'ACTIVE':
        return 'Đang hoạt động';
      case 'DRAFT':
        return 'Nháp';
      case 'PAUSED':
        return 'Tạm ngưng';
      case 'EXPIRED':
        return 'Hết hạn';
      default:
        return trangThai;
    }
  }

  factory VoucherModel.fromJson(Map<String, dynamic> json) {
    final rawVip = json['HangVip'];
    return VoucherModel(
      id: parseJsonInt(json['id']) ?? 0,
      maVoucher: (json['ma_voucher'] ?? '').toString(),
      tenVoucher: (json['ten_voucher'] ?? '').toString(),
      moTa: _nonEmpty(json['mo_ta']),
      loaiGiamGia: (json['loai_giam_gia'] ?? 'FIXED_AMOUNT').toString(),
      giaTriGiam: parseJsonDouble(json['gia_tri_giam']) ?? 0,
      giamToiDa: parseJsonDouble(json['giam_toi_da']),
      donToiThieu: parseJsonDouble(json['don_toi_thieu']) ?? 0,
      soLuongPhatHanh: parseJsonInt(json['so_luong_phat_hanh']),
      soLuongDaDung: parseJsonInt(json['so_luong_da_dung']) ?? 0,
      gioiHanMoiKhach: parseJsonInt(json['gioi_han_moi_khach']) ?? 1,
      kieuPhanPhoi: (json['kieu_phan_phoi'] ?? 'PUBLIC').toString(),
      doiTuongApDung: (json['doi_tuong_ap_dung'] ?? 'ALL_USERS').toString(),
      hangVipToiThieuId: parseJsonInt(json['hang_vip_toi_thieu_id']),
      hangVipToiThieuTen: rawVip is Map<String, dynamic>
          ? _nonEmpty(rawVip['ten_hang'])
          : null,
      phamViApDung: (json['pham_vi_ap_dung'] ?? 'ALL').toString(),
      maPhong: parseJsonInt(json['ma_phong']),
      loaiHinhId: parseJsonInt(json['loai_hinh_id']),
      viTriId: parseJsonInt(json['vi_tri_id']),
      choPhepDungChungVip: json['cho_phep_dung_chung_vip'] != false,
      ngayBatDau: _toDate(json['ngay_bat_dau']) ?? DateTime.now(),
      ngayKetThuc: _toDate(json['ngay_ket_thuc']) ?? DateTime.now(),
      soNgayHieuLucSauNhan: parseJsonInt(json['so_ngay_hieu_luc_sau_nhan']),
      trangThai: (json['trang_thai'] ?? 'ACTIVE').toString(),
      daLuu: json['da_luu'] == true,
      voucherKhachHangId: parseJsonInt(json['voucher_khach_hang_id']),
      duDieuKienVip: json['du_dieu_kien_vip'] != false,
      coTheLuu: json['co_the_luu'] == true,
      soLuotTrongVi: parseJsonInt(json['so_luot_trong_vi']) ?? 0,
    );
  }
}

class UserVoucherModel {
  const UserVoucherModel({
    required this.id,
    required this.voucherId,
    required this.maNguoiDung,
    required this.nguonNhan,
    required this.trangThai,
    required this.ngayNhan,
    required this.ngayHetHan,
    this.ngaySuDung,
    this.datPhongId,
    this.soTienGiamThucTe = 0,
    this.lyDoHoanHuy,
    this.voucher,
    this.userName,
    this.userEmail,
  });

  final int id;
  final int voucherId;
  final int maNguoiDung;
  final String nguonNhan;
  final String trangThai;
  final DateTime ngayNhan;
  final DateTime ngayHetHan;
  final DateTime? ngaySuDung;
  final int? datPhongId;
  final double soTienGiamThucTe;
  final String? lyDoHoanHuy;
  final VoucherModel? voucher;
  final String? userName;
  final String? userEmail;

  bool get isAvailable =>
      trangThai.toUpperCase() == 'AVAILABLE' &&
      ngayHetHan.isAfter(DateTime.now());
  bool get isUsed => trangThai.toUpperCase() == 'USED';
  bool get isReserved => trangThai.toUpperCase() == 'RESERVED';

  String get statusLabel {
    switch (trangThai.toUpperCase()) {
      case 'AVAILABLE':
        return ngayHetHan.isAfter(DateTime.now()) ? 'Khả dụng' : 'Hết hạn';
      case 'RESERVED':
        return 'Đang giữ chỗ';
      case 'USED':
        return 'Đã sử dụng';
      case 'EXPIRED':
        return 'Hết hạn';
      case 'REVOKED':
        return 'Đã thu hồi';
      default:
        return trangThai;
    }
  }

  String get sourceLabel {
    switch (nguonNhan.toUpperCase()) {
      case 'VIP_UPGRADE':
        return 'Quà lên hạng VIP';
      case 'ADMIN_GRANT':
        return 'Quà tặng từ Stayly';
      case 'BIRTHDAY':
        return 'Quà sinh nhật';
      case 'CAMPAIGN':
        return 'Chiến dịch ưu đãi';
      case 'CLAIM':
      default:
        return 'Đã lưu từ kho ưu đãi';
    }
  }

  factory UserVoucherModel.fromJson(Map<String, dynamic> json) {
    final rawVoucher = json['Voucher'];
    final rawUser = json['NguoiDung'];
    return UserVoucherModel(
      id: parseJsonInt(json['id']) ?? 0,
      voucherId: parseJsonInt(json['voucher_id']) ?? 0,
      maNguoiDung: parseJsonInt(json['ma_nguoi_dung']) ?? 0,
      nguonNhan: (json['nguon_nhan'] ?? 'CLAIM').toString(),
      trangThai: (json['trang_thai'] ?? 'AVAILABLE').toString(),
      ngayNhan: _toDate(json['ngay_nhan']) ?? DateTime.now(),
      ngayHetHan: _toDate(json['ngay_het_han']) ?? DateTime.now(),
      ngaySuDung: _toDate(json['ngay_su_dung']),
      datPhongId: parseJsonInt(json['dat_phong_id']),
      soTienGiamThucTe: parseJsonDouble(json['so_tien_giam_thuc_te']) ?? 0,
      lyDoHoanHuy: _nonEmpty(json['ly_do_hoan_huy']),
      voucher: rawVoucher is Map<String, dynamic>
          ? VoucherModel.fromJson(rawVoucher)
          : null,
      userName: rawUser is Map<String, dynamic>
          ? _nonEmpty(rawUser['name'])
          : null,
      userEmail: rawUser is Map<String, dynamic>
          ? _nonEmpty(rawUser['email'])
          : null,
    );
  }
}

class DiscountPreviewModel {
  const DiscountPreviewModel({
    required this.soDem,
    required this.giaDonVi,
    required this.tienPhong,
    required this.phuThuTreEm,
    required this.phuThuThuCung,
    required this.tamTinh,
    this.hangVipId,
    this.tenHangVipSnapshot,
    required this.tyLeGiamVip,
    required this.tienGiamVip,
    this.voucherId,
    this.maVoucherSnapshot,
    required this.tienGiamVoucher,
    required this.tongGiamGia,
    required this.tongTien,
    required this.appliedMode,
    this.voucherKhachHangId,
    required this.voucherApplied,
    this.voucherError,
    this.vipTier,
  });

  final int soDem;
  final double giaDonVi;
  final double tienPhong;
  final double phuThuTreEm;
  final double phuThuThuCung;
  final double tamTinh;
  final int? hangVipId;
  final String? tenHangVipSnapshot;
  final double tyLeGiamVip;
  final double tienGiamVip;
  final int? voucherId;
  final String? maVoucherSnapshot;
  final double tienGiamVoucher;
  final double tongGiamGia;
  final double tongTien;
  final String appliedMode;
  final int? voucherKhachHangId;
  final bool voucherApplied;
  final String? voucherError;
  final VipTierModel? vipTier;

  factory DiscountPreviewModel.fromJson(Map<String, dynamic> json) {
    final rawVip = json['vip_tier'];
    return DiscountPreviewModel(
      soDem: parseJsonInt(json['so_dem']) ?? 1,
      giaDonVi: parseJsonDouble(json['gia_don_vi']) ?? 0,
      tienPhong: parseJsonDouble(json['tien_phong']) ?? 0,
      phuThuTreEm: parseJsonDouble(json['phu_thu_tre_em']) ?? 0,
      phuThuThuCung: parseJsonDouble(json['phu_thu_thu_cung']) ?? 0,
      tamTinh: parseJsonDouble(json['tam_tinh']) ?? 0,
      hangVipId: parseJsonInt(json['hang_vip_id']),
      tenHangVipSnapshot: _nonEmpty(json['ten_hang_vip_snapshot']),
      tyLeGiamVip: parseJsonDouble(json['ty_le_giam_vip']) ?? 0,
      tienGiamVip: parseJsonDouble(json['tien_giam_vip']) ?? 0,
      voucherId: parseJsonInt(json['voucher_id']),
      maVoucherSnapshot: _nonEmpty(json['ma_voucher_snapshot']),
      tienGiamVoucher: parseJsonDouble(json['tien_giam_voucher']) ?? 0,
      tongGiamGia: parseJsonDouble(json['tong_giam_gia']) ?? 0,
      tongTien: parseJsonDouble(json['tong_tien']) ?? 0,
      appliedMode: (json['applied_mode'] ?? 'NONE').toString(),
      voucherKhachHangId: parseJsonInt(json['voucher_khach_hang_id']),
      voucherApplied: json['voucher_applied'] == true,
      voucherError: _nonEmpty(json['voucher_error']),
      vipTier: rawVip is Map<String, dynamic>
          ? VipTierModel.fromJson(rawVip)
          : null,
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
