import '../models/status.dart';
import '../services/status_service.dart';
import '../services/status_view_service.dart';
import '../../../core/utils/logger.dart';

class StatusRepository {
  final StatusService _service;
  final StatusViewService _viewService;

  StatusRepository(this._service, this._viewService);

  Future<List<Status>> getStatusUpdates(String userId) async {
    try {
      return await _service.fetchStatusUpdates(userId);
    } catch (e) {
      return [];
    }
  }

  Future<List<Status>> getMyStatusUpdates(String userId) async {
    try {
      return await _service.fetchMyStatusUpdates(userId);
    } catch (e) {
      return [];
    }
  }

  Future<void> postTextStatus({
    required String userId,
    required String content,
    String? backgroundColor,
  }) async {
    return _service.postTextStatus(
      userId: userId,
      content: content,
      backgroundColor: backgroundColor,
    );
  }

  Future<String> uploadImage({
    required String userId,
    required String fileName,
    required List<int> bytes,
    String? localPath,
  }) async {
    return _service.uploadImage(
      userId: userId,
      fileName: fileName,
      bytes: bytes,
      localPath: localPath,
    );
  }

  Future<void> postImageStatus({
    required String userId,
    required String mediaUrl,
    String? content,
  }) async {
    return _service.postImageStatus(
      userId: userId,
      mediaUrl: mediaUrl,
      content: content,
    );
  }

  Future<String> uploadVideo({
    required String userId,
    required String fileName,
    required List<int> bytes,
    String? localPath,
  }) async {
    return _service.uploadVideo(
      userId: userId,
      fileName: fileName,
      bytes: bytes,
      localPath: localPath,
    );
  }

  Future<void> postVideoStatus({
    required String userId,
    required String mediaUrl,
    String? content,
  }) async {
    return _service.postVideoStatus(
      userId: userId,
      mediaUrl: mediaUrl,
      content: content,
    );
  }

  Future<void> deleteStatus(String statusId, String userId) async {
    return _service.deleteStatus(statusId, userId);
  }

  Future<void> recordView(String statusId, String userId, String userName, String? userAvatar) async {
    try {
      await _viewService.recordView(
        statusId: statusId,
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
      );
    } catch (e) {
      // Gracefully handle errors
      appLogger.e('Error recording view', error: e);
    }
  }

  Future<List<StatusViewer>> getStatusViews(String statusId) async {
    try {
      return await _viewService.getViewers(statusId);
    } catch (e) {
      appLogger.e('Error getting status views', error: e);
      return [];
    }
  }

  Future<int> getStatusViewCount(String statusId) async {
    try {
      return await _viewService.getViewCount(statusId);
    } catch (e) {
      appLogger.e('Error getting view count', error: e);
      return 0;
    }
  }
}
