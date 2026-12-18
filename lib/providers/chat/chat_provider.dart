import 'package:app_stayly/models/chat/chat_message_model.dart';
import 'package:app_stayly/services/chat_service.dart';
import 'package:flutter/foundation.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({ChatService? chatService})
    : _chatService = chatService ?? ChatService();

  final ChatService _chatService;

  List<ChatMessage> _messages = const [];
  bool _isSending = false;
  String? _errorMessage;
  int? _activeUserId;
  // Tăng mỗi lần clear() để bỏ các trả lời đến muộn của phiên cũ.
  int _session = 0;

  List<ChatMessage> get messages => _messages;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null || _messages.isNotEmpty || _isSending) {
        clear();
      }
      return;
    }
    if (_activeUserId != userId) {
      clear();
      _activeUserId = userId;
    }
  }

  void clear() {
    _session++;
    _activeUserId = null;
    _messages = const [];
    _isSending = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> send(String text) async {
    final trimmed = text.trim();
    if (_isSending || trimmed.isEmpty) return false;
    _messages = [..._messages, ChatMessage(role: ChatRole.user, text: trimmed)];
    return _requestReply();
  }

  Future<bool> retry() async {
    if (_isSending || _messages.isEmpty || !_messages.last.isUser) {
      return false;
    }
    return _requestReply();
  }

  Future<bool> _requestReply() async {
    final session = _session;
    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final reply = await _chatService.sendMessage(_recentHistory());
      if (session != _session) return false;
      _messages = [
        ..._messages,
        ChatMessage(
          role: ChatRole.model,
          text: reply.reply,
          rooms: reply.rooms,
        ),
      ];
      return true;
    } on ChatException catch (error) {
      if (session == _session) _errorMessage = error.message;
      return false;
    } catch (_) {
      if (session == _session) {
        _errorMessage = 'Không thể gửi tin nhắn. Vui lòng thử lại.';
      }
      return false;
    } finally {
      if (session == _session) {
        _isSending = false;
        notifyListeners();
      }
    }
  }

  /// Tối đa [chatHistoryLimit] tin gần nhất, luôn bắt đầu bằng tin của người dùng.
  List<ChatMessage> _recentHistory() {
    var start = _messages.length > chatHistoryLimit
        ? _messages.length - chatHistoryLimit
        : 0;
    while (start < _messages.length && !_messages[start].isUser) {
      start++;
    }
    return _messages.sublist(start);
  }
}
