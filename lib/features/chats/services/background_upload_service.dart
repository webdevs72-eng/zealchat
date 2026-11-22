import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../../core/config/firebase_storage_config.dart';
import '../models/upload_task.dart';

/// Service to handle background media uploads
class BackgroundUploadService {
  static final BackgroundUploadService _instance = BackgroundUploadService._();
  factory BackgroundUploadService() => _instance;
  BackgroundUploadService._();

  final Map<String, UploadTask> _activeTasks = {};
  final StreamController<Map<String, UploadTask>> _tasksController = 
      StreamController<Map<String, UploadTask>>.broadcast();

  Stream<Map<String, UploadTask>> get tasksStream => _tasksController.stream;
  Map<String, UploadTask> get activeTasks => Map.unmodifiable(_activeTasks);

  /// Start an upload task
  Future<void> startUpload(UploadTask task) async {
    print('📤 [BackgroundUpload] ========== STARTING UPLOAD ==========');
    print('📤 [BackgroundUpload] Task ID: ${task.id}');
    print('📤 [BackgroundUpload] Message ID: ${task.messageId}');
    print('📤 [BackgroundUpload] File: ${task.fileName}');
    print('📤 [BackgroundUpload] Type: ${task.type}');
    print('📤 [BackgroundUpload] Conversation: ${task.conversationId}');

    _activeTasks[task.id] = task;
    _notifyListeners();

    try {
      // Update status to uploading
      _updateTask(task.id, status: UploadStatus.uploading, progress: 0.0);

      // Construct remote path
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final remoteFilePath = FirebaseStorageConfig.getChatPath(
        task.conversationId,
        '${timestamp}_${task.fileName}',
      );

      print('📤 [BackgroundUpload] Remote path: $remoteFilePath');
      print('📤 [BackgroundUpload] Starting upload...');

      // Upload file with progress tracking
      final url = await FirebaseStorageService.uploadFile(
        filePath: task.file.path,
        remoteFilePath: remoteFilePath,
        onProgress: (progress) {
          print('📤 [BackgroundUpload] Progress: ${(progress * 100).toStringAsFixed(1)}%');
          _updateTask(task.id, progress: progress);
        },
      );

      print('📤 [BackgroundUpload] ✅ Upload completed');
      print('📤 [BackgroundUpload] URL: $url');

      // Mark as completed
      _updateTask(
        task.id,
        status: UploadStatus.completed,
        progress: 1.0,
        uploadedUrl: url,
      );

      // Update message in Firestore with the uploaded URL
      await _updateMessageWithUrl(task.messageId, url);
      
      print('📤 [BackgroundUpload] ✅ Message updated in Firestore');
      print('📤 [BackgroundUpload] ==========================================');

      // Remove from active tasks after a delay
      Future.delayed(const Duration(seconds: 2), () {
        _activeTasks.remove(task.id);
        _notifyListeners();
      });

    } catch (e, stackTrace) {
      print('❌ [BackgroundUpload] ========== UPLOAD FAILED ==========');
      print('❌ [BackgroundUpload] Error: $e');
      print('❌ [BackgroundUpload] Stack trace: $stackTrace');

      _updateTask(
        task.id,
        status: UploadStatus.failed,
        error: e.toString(),
      );
    }
  }

  /// Retry a failed upload
  Future<void> retryUpload(String taskId) async {
    final task = _activeTasks[taskId];
    if (task == null) {
      print('⚠️ [BackgroundUpload] Task not found for retry: $taskId');
      return;
    }

    print('🔄 [BackgroundUpload] Retrying upload: $taskId');
    
    // Reset task state
    final resetTask = task.copyWith(
      status: UploadStatus.pending,
      progress: 0.0,
      error: null,
    );
    
    _activeTasks[taskId] = resetTask;
    _notifyListeners();

    // Restart upload
    await startUpload(resetTask);
  }

  /// Cancel an upload
  void cancelUpload(String taskId) {
    print('❌ [BackgroundUpload] Cancelling upload: $taskId');
    
    _updateTask(taskId, status: UploadStatus.cancelled);

    // Remove from active tasks
    Future.delayed(const Duration(milliseconds: 500), () {
      _activeTasks.remove(taskId);
      _notifyListeners();
    });
  }

  /// Update task state
  void _updateTask(
    String taskId, {
    UploadStatus? status,
    double? progress,
    String? uploadedUrl,
    String? error,
  }) {
    final task = _activeTasks[taskId];
    if (task == null) return;

    _activeTasks[taskId] = task.copyWith(
      status: status,
      progress: progress,
      uploadedUrl: uploadedUrl,
      error: error,
    );

    _notifyListeners();
  }

  /// Update message in Firestore with uploaded URL
  Future<void> _updateMessageWithUrl(String messageId, String url) async {
    try {
      // Messages are stored in conversations/{conversationId}/messages/{messageId}
      // We need the conversationId from the task
      final task = _activeTasks.values.firstWhere(
        (t) => t.messageId == messageId,
        orElse: () => throw Exception('Task not found for message: $messageId'),
      );
      
      print('📝 [BackgroundUpload] Updating message in Firestore...');
      print('   Conversation ID: ${task.conversationId}');
      print('   Message ID: $messageId');
      print('   URL: $url');
      
      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(task.conversationId)
          .collection('messages')
          .doc(messageId)
          .update({
        'media_urls': FieldValue.arrayUnion([url]),
        'upload_status': 'completed',
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      print('✅ [BackgroundUpload] Message updated successfully');
    } catch (e) {
      print('❌ [BackgroundUpload] Failed to update message: $e');
      rethrow;
    }
  }

  /// Notify listeners of task changes
  void _notifyListeners() {
    _tasksController.add(Map.from(_activeTasks));
  }

  /// Get task by message ID
  UploadTask? getTaskByMessageId(String messageId) {
    return _activeTasks.values
        .where((task) => task.messageId == messageId)
        .firstOrNull;
  }

  /// Check if message has active upload
  bool hasActiveUpload(String messageId) {
    return _activeTasks.values.any((task) => task.messageId == messageId);
  }

  /// Dispose service
  void dispose() {
    _tasksController.close();
  }
}

/// Provider for background upload service
final backgroundUploadServiceProvider = Provider<BackgroundUploadService>((ref) {
  return BackgroundUploadService();
});

/// Provider for upload tasks stream
final uploadTasksProvider = StreamProvider<Map<String, UploadTask>>((ref) {
  final service = ref.watch(backgroundUploadServiceProvider);
  return service.tasksStream;
});
