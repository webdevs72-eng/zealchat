import 'dart:io';

/// Represents an upload task for a media message
class UploadTask {
  final String id;
  final String messageId;
  final String conversationId;
  final File file;
  final String fileName;
  final String type; // 'image', 'video', 'file'
  final String localFilePath;
  
  UploadStatus status;
  double progress;
  String? uploadedUrl;
  String? error;
  
  UploadTask({
    required this.id,
    required this.messageId,
    required this.conversationId,
    required this.file,
    required this.fileName,
    required this.type,
    required this.localFilePath,
    this.status = UploadStatus.pending,
    this.progress = 0.0,
    this.uploadedUrl,
    this.error,
  });
  
  UploadTask copyWith({
    UploadStatus? status,
    double? progress,
    String? uploadedUrl,
    String? error,
  }) {
    return UploadTask(
      id: id,
      messageId: messageId,
      conversationId: conversationId,
      file: file,
      fileName: fileName,
      type: type,
      localFilePath: localFilePath,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      uploadedUrl: uploadedUrl ?? this.uploadedUrl,
      error: error ?? this.error,
    );
  }
}

enum UploadStatus {
  pending,    // Waiting to start
  uploading,  // Currently uploading
  completed,  // Successfully uploaded
  failed,     // Upload failed
  cancelled,  // User cancelled
}
