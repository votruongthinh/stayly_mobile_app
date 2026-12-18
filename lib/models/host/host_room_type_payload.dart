class HostRoomTypePayload {
  const HostRoomTypePayload({
    required this.tenLoaiPhong,
    this.moTa,
    this.dienTich,
    this.loaiGiuong,
    this.soGiuong = 1,
    this.soKhachToiDa = 2,
    required this.soLuongPhong,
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
    this.trangThai = 'ACTIVE',
    this.thuTu = 0,
  });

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

  /// Phòng tắm riêng trong phòng; false = dùng chung (Homestay).
  final bool phongTamRieng;
  final String trangThai;
  final int thuTu;

  Map<String, String> toMultipartFields() {
    final fields = <String, String>{
      'ten_loai_phong': tenLoaiPhong.trim(),
      'so_giuong': soGiuong.toString(),
      'so_khach_toi_da': soKhachToiDa.toString(),
      'so_luong_phong': soLuongPhong.toString(),
      'gia_tien': giaTien.round().toString(),
      'phu_thu_tre_em': phuThuTreEm.round().toString(),
      'phu_thu_thu_cung': choPhepThuCung
          ? phuThuThuCung.round().toString()
          : '0',
      'cho_phep_thu_cung': choPhepThuCung.toString(),
      'so_thu_cung_toi_da': choPhepThuCung ? soThuCungToiDa.toString() : '0',
      'co_bua_sang': coBuaSang.toString(),
      'co_ban_cong': coBanCong.toString(),
      'co_bon_tam': coBonTam.toString(),
      'phong_tam_rieng': phongTamRieng.toString(),
      'trang_thai': trangThai.trim().toUpperCase(),
      'thu_tu': thuTu.toString(),
    };
    if (moTa != null && moTa!.trim().isNotEmpty) {
      fields['mo_ta'] = moTa!.trim();
    }
    if (dienTich != null && dienTich! > 0) {
      fields['dien_tich'] = dienTich!.toStringAsFixed(
        dienTich! == dienTich!.roundToDouble() ? 0 : 1,
      );
    }
    if (loaiGiuong != null && loaiGiuong!.trim().isNotEmpty) {
      fields['loai_giuong'] = loaiGiuong!.trim();
    }
    if (huongNhin != null && huongNhin!.trim().isNotEmpty) {
      fields['huong_nhin'] = huongNhin!.trim();
    }
    return fields;
  }
}
