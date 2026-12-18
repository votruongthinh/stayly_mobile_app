import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/services/comment/comment_service.dart';
import 'package:flutter/foundation.dart';

class CommentProvider extends ChangeNotifier {
  CommentProvider({CommentService? commentService})
    : _commentService = commentService ?? CommentService();

  final CommentService _commentService;

  List<CommentModel> _comments = const [];
  int? _currentRoomId;
  int _fetchRequestToken = 0;

  bool _isLoading = false;
  bool _isSubmitting = false;
  int? _mutatingCommentId;

  String? _errorMessage;
  String? _actionErrorMessage;

  List<CommentModel> get comments => _comments;
  int? get currentRoomId => _currentRoomId;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  int? get mutatingCommentId => _mutatingCommentId;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  int get totalComments => _comments.length;

  void clearActionError() {
    if (_actionErrorMessage != null) {
      _actionErrorMessage = null;
      notifyListeners();
    }
  }

  double get averageRating {
    if (_comments.isEmpty) return 0.0;
    int totalStars = 0;
    for (final item in _comments) {
      totalStars += item.saoBinhLuan;
    }
    return totalStars / _comments.length;
  }

  Future<void> fetchComments(int roomId, {bool forceRefresh = false}) async {
    if (_currentRoomId != roomId) {
      _currentRoomId = roomId;
      _comments = const [];
      _errorMessage = null;
      _actionErrorMessage = null;
    } else if (_isLoading && !forceRefresh) {
      return;
    }

    // Phòng mẫu UI (roomId <= 0) không tồn tại trên Backend.
    if (roomId <= 0) {
      _isLoading = false;
      _errorMessage = null;
      _comments = const [];
      notifyListeners();
      return;
    }

    final requestToken = ++_fetchRequestToken;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _commentService.getCommentsByRoom(roomId);
      if (requestToken != _fetchRequestToken || _currentRoomId != roomId) {
        return;
      }
      final sorted = List<CommentModel>.of(result)
        ..sort((a, b) => b.id.compareTo(a.id));
      _comments = List<CommentModel>.unmodifiable(sorted);
    } on CommentException catch (error) {
      if (requestToken != _fetchRequestToken) return;
      _errorMessage = error.message;
    } catch (_) {
      if (requestToken != _fetchRequestToken) return;
      _errorMessage = 'Đã xảy ra lỗi khi tải danh sách bình luận.';
    } finally {
      if (requestToken == _fetchRequestToken) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> createComment({
    required int roomId,
    int? bookingId,
    required String noiDung,
    required int saoBinhLuan,
    String? currentUserName,
    String? currentUserAvatar,
  }) async {
    if (_isSubmitting) return false;
    if (roomId <= 0) {
      _actionErrorMessage =
          'Phòng mẫu giao diện không hỗ trợ gửi bình luận lên máy chủ.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final created = await _commentService.createComment(
        maPhong: roomId,
        datPhongId: bookingId,
        noiDung: noiDung,
        saoBinhLuan: saoBinhLuan,
      );

      final enriched = created.copyWith(
        tenNguoiBinhLuan: created.tenNguoiBinhLuan ?? currentUserName,
        avatarNguoiBinhLuan: created.avatarNguoiBinhLuan ?? currentUserAvatar,
      );

      if (_currentRoomId == roomId) {
        _comments = List<CommentModel>.unmodifiable([enriched, ..._comments]);
      } else {
        _currentRoomId = roomId;
        _comments = List<CommentModel>.unmodifiable([enriched]);
        fetchComments(roomId, forceRefresh: true);
      }
      return true;
    } on CommentException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Đã xảy ra lỗi khi gửi đánh giá.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateComment({
    required int commentId,
    required String noiDung,
    required int saoBinhLuan,
  }) async {
    if (_mutatingCommentId != null || _isSubmitting) return false;

    _mutatingCommentId = commentId;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final updated = await _commentService.updateComment(
        commentId: commentId,
        noiDung: noiDung,
        saoBinhLuan: saoBinhLuan,
      );

      _comments = List<CommentModel>.unmodifiable(
        _comments.map((item) {
          if (item.id != commentId) return item;
          return updated.copyWith(
            tenNguoiBinhLuan: updated.tenNguoiBinhLuan ?? item.tenNguoiBinhLuan,
            avatarNguoiBinhLuan:
                updated.avatarNguoiBinhLuan ?? item.avatarNguoiBinhLuan,
          );
        }),
      );
      return true;
    } on CommentException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Đã xảy ra lỗi khi cập nhật bình luận.';
      return false;
    } finally {
      _mutatingCommentId = null;
      notifyListeners();
    }
  }

  Future<bool> deleteComment(int commentId) async {
    if (_mutatingCommentId != null || _isSubmitting) return false;

    _mutatingCommentId = commentId;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      await _commentService.deleteComment(commentId);
      _comments = List<CommentModel>.unmodifiable(
        _comments.where((item) => item.id != commentId),
      );
      return true;
    } on CommentException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Đã xảy ra lỗi khi xóa bình luận.';
      return false;
    } finally {
      _mutatingCommentId = null;
      notifyListeners();
    }
  }
}
