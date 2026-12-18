class CommentModel {
  final int id;
  final int maPhong;
  final int maNguoiBinhLuan;
  final int? datPhongId;
  final DateTime? ngayBinhLuan;
  final String noiDung;
  final int saoBinhLuan;
  final String? tenNguoiBinhLuan;
  final String? avatarNguoiBinhLuan;

  const CommentModel({
    required this.id,
    required this.maPhong,
    required this.maNguoiBinhLuan,
    this.datPhongId,
    this.ngayBinhLuan,
    required this.noiDung,
    required this.saoBinhLuan,
    this.tenNguoiBinhLuan,
    this.avatarNguoiBinhLuan,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['NguoiDung'] is Map<String, dynamic>
        ? json['NguoiDung'] as Map<String, dynamic>
        : null;
    final rawDate = json['ngay_binh_luan'] ?? json['createdAt'];
    final rawStars = (json['sao_binh_luan'] as num?)?.toInt() ?? 5;
    final rawBookingId = json['dat_phong_id'] ?? json['datPhongId'];

    return CommentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      maPhong: (json['ma_phong'] as num?)?.toInt() ?? 0,
      maNguoiBinhLuan: (json['ma_nguoi_binh_luan'] as num?)?.toInt() ?? 0,
      datPhongId: rawBookingId is num
          ? rawBookingId.toInt()
          : int.tryParse(rawBookingId?.toString() ?? ''),
      ngayBinhLuan: rawDate != null
          ? DateTime.tryParse(rawDate.toString())
          : null,
      noiDung: json['noi_dung']?.toString() ?? '',
      saoBinhLuan: rawStars.clamp(1, 5),
      tenNguoiBinhLuan: userMap?['name']?.toString(),
      avatarNguoiBinhLuan: userMap?['avatar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ma_phong': maPhong,
      'ma_nguoi_binh_luan': maNguoiBinhLuan,
      if (datPhongId != null && datPhongId! > 0) 'dat_phong_id': datPhongId,
      'ngay_binh_luan': (ngayBinhLuan ?? DateTime.now())
          .toUtc()
          .toIso8601String(),
      'noi_dung': noiDung,
      'sao_binh_luan': saoBinhLuan,
    };
  }

  CommentModel copyWith({
    int? id,
    int? maPhong,
    int? maNguoiBinhLuan,
    int? datPhongId,
    DateTime? ngayBinhLuan,
    String? noiDung,
    int? saoBinhLuan,
    String? tenNguoiBinhLuan,
    String? avatarNguoiBinhLuan,
  }) {
    return CommentModel(
      id: id ?? this.id,
      maPhong: maPhong ?? this.maPhong,
      maNguoiBinhLuan: maNguoiBinhLuan ?? this.maNguoiBinhLuan,
      datPhongId: datPhongId ?? this.datPhongId,
      ngayBinhLuan: ngayBinhLuan ?? this.ngayBinhLuan,
      noiDung: noiDung ?? this.noiDung,
      saoBinhLuan: saoBinhLuan ?? this.saoBinhLuan,
      tenNguoiBinhLuan: tenNguoiBinhLuan ?? this.tenNguoiBinhLuan,
      avatarNguoiBinhLuan: avatarNguoiBinhLuan ?? this.avatarNguoiBinhLuan,
    );
  }
}
