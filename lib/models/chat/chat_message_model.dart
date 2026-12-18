import 'package:app_stayly/models/room/room_model.dart';

enum ChatRole { user, model }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.rooms = const [],
  });

  final ChatRole role;
  final String text;

  final List<RoomModel> rooms;

  bool get isUser => role == ChatRole.user;

  /// Chỉ gửi role và text lên backend, không gửi danh sách phòng.
  Map<String, dynamic> toJson() => {'role': role.name, 'text': text};
}

class ChatReply {
  const ChatReply({required this.reply, required this.rooms});

  final String reply;
  final List<RoomModel> rooms;

  factory ChatReply.fromJson(Map<String, dynamic> json) {
    final reply = json['reply'];
    if (reply is! String) {
      throw const FormatException('Invalid chat payload');
    }
    final rawRooms = json['rooms'];
    final rooms = rawRooms is List
        ? rawRooms
              .whereType<Map<String, dynamic>>()
              .map(RoomModel.fromJson)
              .toList()
        : <RoomModel>[];
    return ChatReply(reply: reply, rooms: rooms);
  }
}
