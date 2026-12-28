import '../utils/logger.dart';

/// Service to track the currently active (visible) conversation
/// 
/// Used to suppress FCM notifications when user is already viewing that conversation.
/// WhatsApp behavior: Don't show notification if you're already in the chat.
class ActiveConversationTracker {
  static final ActiveConversationTracker _instance = ActiveConversationTracker._internal();
  factory ActiveConversationTracker() => _instance;
  static ActiveConversationTracker get instance => _instance;
  
  ActiveConversationTracker._internal();

  String? _activeConversationId;

  /// Set the currently active conversation ID
  /// Call this when user enters a chat screen
  void setActiveConversation(String? conversationId) {
    if (_activeConversationId != conversationId) {
      appLogger.d('📱 [ActiveConversation] Changed: $_activeConversationId → $conversationId');
      _activeConversationId = conversationId;
    }
  }

  /// Get the currently active conversation ID
  /// Returns null if no conversation is currently open
  String? getActiveConversation() {
    return _activeConversationId;
  }

  /// Check if a specific conversation is currently active
  bool isConversationActive(String conversationId) {
    return _activeConversationId == conversationId;
  }

  /// Clear active conversation (call when leaving chat screen)
  void clear() {
    appLogger.d('📱 [ActiveConversation] Cleared: $_activeConversationId → null');
    _activeConversationId = null;
  }
}
