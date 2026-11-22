import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/authentication/providers/auth_providers.dart';
import '../../../features/authentication/services/presence_service.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../repositories/chat_repository.dart';
import '../services/chat_service.dart';

// ── Infrastructure ────────────────────────────────────────────────────────

final chatServiceProvider = Provider<ChatService>((ref) => ChatService());

final chatRepositoryProvider = Provider<ChatRepository>(
    (ref) => ChatRepository(ref.read(chatServiceProvider)));

// ── Conversations list ────────────────────────────────────────────────────

/// Real-time stream of all conversations for the current user.
/// Each Conversation is fully populated with otherUserName / otherUserAvatar.
final conversationsProvider = StreamProvider<List<Conversation>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  print('🔍 conversationsProvider: uid = $uid');
  if (uid == null) {
    print('❌ conversationsProvider: No user logged in');
    return Stream.value([]);
  }
  return ref.read(chatRepositoryProvider).watchConversations(uid);
});

// ── Single conversation ───────────────────────────────────────────────────

/// Fetch one conversation (for the chat header / appbar) - real-time stream with enrichment.
final conversationByIdProvider =
    StreamProvider.family<Conversation?, String>((ref, convId) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(null);
  
  return ref.watch(chatRepositoryProvider).watchConversation(convId, uid);
});

// ── Messages ──────────────────────────────────────────────────────────────

/// [NEW] Real-time stream of RECENT messages with pagination (newest 50).
/// This provider now uses pagination for better performance.
/// Use loadOlderMessagesProvider to load more messages when scrolling up.
final recentMessagesProvider =
    StreamProvider.autoDispose.family<List<Message>, String>((ref, convId) {
  final uid = ref.watch(currentUserProvider)?.uid;
  print('🔍 recentMessagesProvider: convId = $convId, uid = $uid');
  if (uid == null) {
    print('❌ recentMessagesProvider: No user logged in');
    return Stream.value([]);
  }

  // NOTE: Do NOT mark as read here - let the ChatScreen handle it
  // Marking here causes messages to be read even when just navigating away quickly

  print('✅ recentMessagesProvider: Watching recent messages for $convId');
  
  return ref.read(chatRepositoryProvider).watchRecentMessages(convId);
});

/// [NEW] Provider to load older messages for pagination.
/// Call this when user scrolls to top of chat.
final loadOlderMessagesProvider = 
    FutureProvider.autoDispose.family<List<Message>, ({String convId, Message lastMessage})>((ref, params) async {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) {
    print('❌ loadOlderMessagesProvider: No user logged in');
    return [];
  }

  print('📜 loadOlderMessagesProvider: Loading older messages for ${params.convId}');
  
  return ref.read(chatRepositoryProvider).loadOlderMessages(
    convId: params.convId,
    lastMessage: params.lastMessage,
  );
});

/// [DEPRECATED] Real-time stream of messages for a conversation.
/// This now uses pagination automatically (loads recent 50 messages).
/// For new code, use recentMessagesProvider + loadOlderMessagesProvider explicitly.
@Deprecated('Use recentMessagesProvider + loadOlderMessagesProvider instead')
final messagesProvider =
    StreamProvider.autoDispose.family<List<Message>, String>((ref, convId) {
  final uid = ref.watch(currentUserProvider)?.uid;
  print('🔍 messagesProvider (deprecated): convId = $convId, uid = $uid');
  if (uid == null) {
    print('❌ messagesProvider: No user logged in');
    return Stream.value([]);
  }

  // NOTE: Do NOT mark as read here - let the ChatScreen handle it
  // Marking here causes messages to be read even when just navigating away quickly

  print('✅ messagesProvider: Watching messages for $convId (redirects to paginated)');
  
  // This now automatically uses pagination via watchMessages() → watchRecentMessages()
  return ref.read(chatRepositoryProvider).watchMessages(convId);
});

// ── Typing ────────────────────────────────────────────────────────────────

/// Real-time list of user IDs currently typing in a conversation.
final typingUsersProvider =
    StreamProvider.family<List<String>, String>((ref, convId) {
  return ref.read(chatRepositoryProvider).watchTyping(convId);
});

// ── Send message notifier ─────────────────────────────────────────────────

class SendMessageNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> send({
    required String convId,
    required String type,
    String? content,
    String? mediaUrl,
    String? replyToId,
  }) async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref
        .read(chatRepositoryProvider)
        .sendMessage(
          convId: convId,
          senderId: uid,
          type: type,
          content: content,
          mediaUrl: mediaUrl,
          replyToId: replyToId,
        ));
  }
}

final sendMessageProvider =
    AsyncNotifierProvider<SendMessageNotifier, void>(SendMessageNotifier.new);

// ── All profiles (for new chat picker) ───────────────────────────────────

final allProfilesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final uid = ref.watch(currentUserProvider)?.uid ?? '';
  return ref.read(chatRepositoryProvider).getAllProfiles(uid);
});


// ── Online Status (RTDB-based) ────────────────────────────────────────────

/// Stream a user's online status (true/false)
final userOnlineStatusProvider = StreamProvider.family<bool, String>((ref, userId) {
  final presenceService = PresenceService();
  return presenceService.streamUserOnlineStatus(userId);
});

/// Stream a user's last seen timestamp
final userLastSeenProvider = StreamProvider.family<DateTime?, String>((ref, userId) {
  final presenceService = PresenceService();
  return presenceService.streamUserLastSeen(userId);
});
