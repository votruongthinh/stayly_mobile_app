/// Backend dùng `@Transform(({ value }) => value === 'true')` trong `RoomDto`
/// cho các tiện ích boolean khi gửi `multipart/form-data`.
class HostRoomPayload {
  const HostRoomPayload({
    required this.tenPhong,
    required this.khach,
    required this.phongNgu,
    required this.giuong,
    required this.phongTam,
    required this.moTa,
    required this.giaTien,
    this.phuThuTreEm = 0,
    this.phuThuThuCung = 0,
    required this.mayGiat,
    required this.banLa,
    required this.tiVi,
    required this.dieuHoa,
    required this.wifi,
    required this.bep,
    required this.doXe,
    required this.hoBoi,
    this.choPhepThuCung = false,
    this.soThuCungToiDa = 0,
    required this.idViTri,
    required this.loaiHinhId,
    this.dienTich,
    this.soTang,
    this.viTriTang,
    this.hoBoiRieng = false,
    this.chuNhaOCung = false,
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

  final String tenPhong;
  final int khach;
  final int phongNgu;
  final int giuong;
  final int phongTam;
  final String moTa;
  final num giaTien;
  final num phuThuTreEm;
  final num phuThuThuCung;
  final bool mayGiat;
  final bool banLa;
  final bool tiVi;
  final bool dieuHoa;
  final bool wifi;
  final bool bep;
  final bool doXe;
  final bool hoBoi;
  final bool choPhepThuCung;
  final int soThuCungToiDa;
  final int idViTri;
  final int loaiHinhId;

  /// Các field theo loại hình; `null` được gửi là chuỗi rỗng để backend xóa giá trị cũ.
  final num? dienTich;
  final int? soTang;
  final int? viTriTang;
  final bool hoBoiRieng;
  final bool chuNhaOCung;
  final bool tuLanh;
  final bool dungCuNauAn;
  final bool bbq;
  final bool khuVuiChoiTreEm;
  final bool tienIchTreEm;
  final bool phongKhach;
  final bool phongAn;
  final bool banCong;
  final bool sanVuon;

  Map<String, String> toMultipartFields() {
    return {
      'ten_phong': tenPhong.trim(),
      'khach': khach.toString(),
      'phong_ngu': phongNgu.toString(),
      'giuong': giuong.toString(),
      'phong_tam': phongTam.toString(),
      'mo_ta': moTa.trim(),
      'gia_tien': giaTien.toString(),
      'phu_thu_tre_em': (phuThuTreEm < 0 ? 0 : phuThuTreEm).toString(),
      'phu_thu_thu_cung':
          (choPhepThuCung && phuThuThuCung > 0 ? phuThuThuCung : 0).toString(),
      'may_giat': mayGiat ? 'true' : 'false',
      'ban_la': banLa ? 'true' : 'false',
      'ti_vi': tiVi ? 'true' : 'false',
      'dieu_hoa': dieuHoa ? 'true' : 'false',
      'wifi': wifi ? 'true' : 'false',
      'bep': bep ? 'true' : 'false',
      'do_xe': doXe ? 'true' : 'false',
      'ho_boi': hoBoi ? 'true' : 'false',
      'cho_phep_thu_cung': choPhepThuCung ? 'true' : 'false',
      'so_thu_cung_toi_da': (choPhepThuCung ? soThuCungToiDa : 0).toString(),
      'id_vi_tri': idViTri.toString(),
      'loai_hinh_id': loaiHinhId.toString(),
      'dien_tich': dienTich?.toString() ?? '',
      'so_tang': soTang?.toString() ?? '',
      'vi_tri_tang': viTriTang?.toString() ?? '',
      'ho_boi_rieng': hoBoi && hoBoiRieng ? 'true' : 'false',
      'chu_nha_o_cung': chuNhaOCung ? 'true' : 'false',
      'tu_lanh': tuLanh ? 'true' : 'false',
      'dung_cu_nau_an': dungCuNauAn ? 'true' : 'false',
      'bbq': bbq ? 'true' : 'false',
      'khu_vui_choi_tre_em': khuVuiChoiTreEm ? 'true' : 'false',
      'tien_ich_tre_em': tienIchTreEm ? 'true' : 'false',
      'phong_khach': phongKhach ? 'true' : 'false',
      'phong_an': phongAn ? 'true' : 'false',
      'ban_cong': banCong ? 'true' : 'false',
      'san_vuon': sanVuon ? 'true' : 'false',
    };
  }
}

class RoomImageOrderInput {
  const RoomImageOrderInput({required this.maHinhAnh, required this.thuTu});

  final int maHinhAnh;
  final int thuTu;

  Map<String, dynamic> toJson() => {'ma_hinh_anh': maHinhAnh, 'thu_tu': thuTu};
}
