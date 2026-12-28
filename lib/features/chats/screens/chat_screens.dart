import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/widgets/full_screen_image_viewer.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../../core/services/conversation_tags_service.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/services/active_conversation_tracker.dart';
import '../../../core/config/firebase_storage_config.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/time_format_utils.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../authentication/services/presence_service.dart';
import '../../profile/providers/profile_providers.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../providers/chat_providers.dart';
import '../../calls/services/call_service.dart';
import '../../calls/services/livekit_call_service.dart';
import '../../calls/screens/outgoing_call_screen.dart';
import '../../calls/screens/livekit_call_screen.dart';
import '../../calls/screens/ringing_screen.dart';
import '../../calls/providers/active_call_provider.dart';
import '../widgets/voice_recorder_widget.dart';
import '../widgets/voice_note_player.dart';
import '../widgets/video_player_widget.dart';
import '../models/upload_task.dart';
import '../services/background_upload_service.dart';
import '../services/file_handler_service.dart';
import '../widgets/upload_progress_overlay.dart';
import '../widgets/chat_transfer_modal.dart';

// ════════════════════════════════════════════════════════════════════════════
// CHAT DETAIL SCREEN
// ════════════════════════════════════════════════════════════════════════════

class ChatDetailScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const ChatDetailScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Message? _replyTo;
  bool _sending = false;
  Timer? _typingTimer;
  Timer? _readReceiptTimer; // Periodic timer to update last_read_at
  bool _isRecordingVoice = false;
  bool _isInitiatingCall = false; // Prevent double-clicking call buttons
  bool _initialScrollDone = false;
  
  // Staged files (WhatsApp-style)
  final List<StagedFile> _stagedFiles = [];
  
  // [NEW] Pagination state
  final List<Message> _allMessages = [];  // Combined list of all loaded messages
  bool _hasMoreMessages = true;           // Whether there are older messages to load
  bool _isLoadingMore = false;            // Loading indicator for pagination
  bool _initialLoadDone = false;          // Track if initial load completed

  String get _convId => widget.conversationId;

  @override
  void initState() {
    super.initState();
    
    // Track this conversation as active (suppress FCM notifications)
    ActiveConversationTracker.instance.setActiveConversation(_convId);
    
    // [NEW] Setup scroll listener for pagination
    _scrollCtrl.addListener(_onScroll);
    
    // Mark messages as read when entering the chat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markAsRead();
      _markMessagesAsDelivered();
    });
    
    // Update last_read_at periodically (every 3 seconds) while chat is open
    // This ensures sender sees read receipts update in real-time
    _readReceiptTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        _markAsRead();
      }
    });
  }
  
  /// [NEW] Scroll listener to detect when user reaches top (load more messages)
  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    
    // Check if user scrolled to within 200 pixels of the top
    final position = _scrollCtrl.position;
    if (position.pixels <= 200 && !_isLoadingMore && _hasMoreMessages) {
      _loadOlderMessages();
    }
  }
  
  /// [NEW] Load older messages when scrolling up
  Future<void> _loadOlderMessages() async {
    if (_isLoadingMore || !_hasMoreMessages || _allMessages.isEmpty) return;
    
    setState(() => _isLoadingMore = true);
    
    try {
      final oldestMessage = _allMessages.first;  // Oldest message in our list
      
      print('📜 [ChatScreen] Loading older messages before ${oldestMessage.id}');
      
      // Load older messages using the provider
      final olderMessages = await ref.read(
        loadOlderMessagesProvider((
          convId: _convId,
          lastMessage: oldestMessage,
        )).future,
      );
      
      if (olderMessages.isEmpty) {
        // No more messages to load
        setState(() {
          _hasMoreMessages = false;
          _isLoadingMore = false;
        });
        print('✅ [ChatScreen] No more older messages');
      } else {
        // Save current scroll position
        final currentScrollPos = _scrollCtrl.position.pixels;
        final currentMaxExtent = _scrollCtrl.position.maxScrollExtent;
        
        setState(() {
          // Add older messages at the beginning
          _allMessages.insertAll(0, olderMessages);
          _isLoadingMore = false;
        });
        
        // Restore scroll position (prevent jump)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            final newMaxExtent = _scrollCtrl.position.maxScrollExtent;
            final scrollDiff = newMaxExtent - currentMaxExtent;
            _scrollCtrl.jumpTo(currentScrollPos + scrollDiff);
          }
        });
        
        print('✅ [ChatScreen] Loaded ${olderMessages.length} older messages. Total: ${_allMessages.length}');
      }
    } catch (e) {
      print('❌ [ChatScreen] Error loading older messages: $e');
      setState(() => _isLoadingMore = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load older messages: $e')),
        );
      }
    }
  }

  /// Initiate a voice or video call using LiveKit
  Future<void> _initiateCall(String callType) async {
    // Prevent double-clicking
    if (_isInitiatingCall) {
      print('⚠️ Call already in progress, ignoring duplicate request');
      return;
    }

    setState(() => _isInitiatingCall = true);

    try {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        appLogger.w('⚠️ Cannot initiate call: user not logged in');
        return;
      }

      // Get conversation details
      final convAsync = ref.read(conversationByIdProvider(_convId));
      final conv = convAsync.valueOrNull;
      
      if (conv == null) {
        appLogger.w('⚠️ Cannot initiate call: conversation not found');
        _showSnackBar('Unable to start call');
        return;
      }

      // Get recipient IDs (exclude current user)
      final recipientIds = conv.participantIds
          .where((id) => id != currentUser.uid)
          .toList();

      if (recipientIds.isEmpty) {
        appLogger.w('⚠️ Cannot initiate call: no recipients');
        _showSnackBar('No recipients available for call');
        return;
      }

      appLogger.i('📞 Initiating $callType call via LiveKit to ${recipientIds.length} recipient(s)');
      print('📞 Initiating $callType call via LiveKit to ${recipientIds.length} recipient(s)');

      // Get recipient's display name from conversation
      String recipientName = conv.displayName;
      String? recipientAvatar = conv.displayAvatar;

      // Get caller's info
      String callerName = currentUser.displayName ?? 'Unknown';
      String? callerAvatar = currentUser.photoURL;
      
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();
        
        if (userDoc.exists) {
          final data = userDoc.data()!;
          callerName = data['full_name'] as String? ?? 
                      data['displayName'] as String? ?? 
                      currentUser.displayName ?? 
                      'Unknown';
          callerAvatar = data['avatar_url'] as String? ?? data['photoURL'] as String?;
        }
      } catch (e) {
        appLogger.w('⚠️ Failed to fetch caller info: $e');
      }

      // Create call via LiveKit service - do NOT show dialog, navigate immediately
      print('🔧 DEBUG: About to create LiveKitCallService instance');
      appLogger.i('🔧 About to create LiveKitCallService instance');
      
      // Navigate to Ringing screen FIRST (don't wait for call creation)
      if (!mounted) return;
      
      print('🔧 DEBUG: Navigating to RingingScreen immediately');
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) {
            print('🔧 DEBUG: Building RingingScreen widget');
            return RingingScreen(
              callId: '', // Will be set after call creation
              calleeName: recipientName,
              calleeAvatar: recipientAvatar,
              callType: callType,
              // Pass the creation function so RingingScreen can create the call
              onCreateCall: () async {
                print('🔧 DEBUG: RingingScreen calling createCall...');
                final liveKitService = LiveKitCallService();
                
                print('🔧 DEBUG: Calling createCall with:');
                appLogger.i('   conversationId: $_convId');
                appLogger.i('   recipientIds: $recipientIds');
                appLogger.i('   type: $callType');
                appLogger.i('   initiatorName: $callerName');
                
                final result = await liveKitService.createCall(
                  conversationId: _convId,
                  recipientIds: recipientIds,
                  type: callType,
                  initiatorName: callerName,
                  initiatorAvatar: callerAvatar,
                );

                print('🔧 DEBUG: createCall completed, result: $result');
                appLogger.i('✅ LiveKit call created: ${result['callId']}');
                
                return result;
              },
            );
          },
        ),
      );
      print('🔧 DEBUG: Navigation completed (user left ringing screen)');

    } catch (e, stackTrace) {
      appLogger.e('❌ Error initiating LiveKit call', error: e, stackTrace: stackTrace);
      
      // Close loading dialog if open
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      
      if (mounted) {
        _showSnackBar('Failed to start call: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isInitiatingCall = false);
      }
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _markAsRead() {
    print('🔔 [ChatScreen] _markAsRead() called');
    final uid = ref.read(currentUserProvider)?.uid;
    print('🔔 [ChatScreen] Current UID: $uid');
    if (uid != null) {
      // Update last read timestamp in RTDB to NOW
      // This marks ALL messages created before NOW as read
      print('🔔 [ChatScreen] Calling markRead($_convId, $uid)');
      ref.read(chatRepositoryProvider).markRead(_convId, uid);
    }
  }

  void _markMessagesAsDelivered() {
    // Mark all messages from others as delivered (RTDB)
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    // Get messages asynchronously
    final messagesAsync = ref.read(messagesProvider(_convId));
    messagesAsync.whenData((messages) {
      for (final msg in messages) {
        if (msg.senderId != uid) {
          ref.read(chatRepositoryProvider).markMessageDelivered(_convId, msg.id, uid);
        }
      }
    });
  }

  @override
  void dispose() {
    // Clear active conversation tracker
    ActiveConversationTracker.instance.clear();
    
    // Cancel typing timer first
    _typingTimer?.cancel();
    _readReceiptTimer?.cancel(); // Cancel read receipt timer
    
    // Clear typing indicator on exit (but don't use ref if already disposed)
    if (mounted) {
      try {
        final uid = ref.read(currentUserProvider)?.uid;
        if (uid != null) {
          ref.read(chatRepositoryProvider).setTyping(_convId, uid, false);
        }
      } catch (e) {
        // Widget already disposed, ignore
      }
    }
    
    // Dispose controllers
    _textCtrl.dispose();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    
    super.dispose();
  }

  void _scrollToBottom({bool animate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      
      // Add a small delay to ensure the ListView has been built with the new message
      Future.delayed(const Duration(milliseconds: 50), () {
        if (!mounted || !_scrollCtrl.hasClients) return;
        
        // REVERSED ListView: bottom = position 0
        if (animate) {
          _scrollCtrl.animateTo(
            0.0,  // Changed from maxScrollExtent to 0
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollCtrl.jumpTo(0.0);  // Changed from maxScrollExtent to 0
        }
      });
    });
  }

  void _onTyping() {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    ref.read(chatRepositoryProvider).setTyping(_convId, uid, true);
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 3), () {
      ref.read(chatRepositoryProvider).setTyping(_convId, uid, false);
    });
  }

  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    final hasText = text.isNotEmpty;
    final hasFiles = _stagedFiles.isNotEmpty;
    
    if (!hasText && !hasFiles) return;
    if (_sending) return;
    
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    
    // Check if user is allowed to send in this conversation
    final convAsync = ref.read(conversationByIdProvider(_convId));
    final conversation = convAsync.value;
    
    if (conversation != null && conversation.type == 'group') {
      // Check if user is muted
      if (conversation.mutedMembers.contains(uid)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have been muted by an admin.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      
      // Check send-only mode
      if (conversation.sendOnlyMode == true) {
        // Check if user is admin or owner by querying members subcollection
        final memberDoc = await FirebaseFirestore.instance
            .collection('conversations')
            .doc(_convId)
            .collection('members')
            .doc(uid)
            .get();
        
        final role = memberDoc.data()?['role'] as String?;
        if (role != 'owner' && role != 'admin') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Only admins can send messages in this group.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
    }

    setState(() {
      _sending = true;
      _textCtrl.clear();
    });

    // Stop typing indicator immediately
    _typingTimer?.cancel();
    ref.read(chatRepositoryProvider).setTyping(_convId, uid, false);

    try {
      // Send text message first (if any)
      if (hasText) {
        await ref.read(chatRepositoryProvider).sendMessage(
              convId: _convId,
              senderId: uid,
              type: 'text',
              content: text,
              replyToId: _replyTo?.id,
            );
      }
      
      // Send staged files (if any)
      if (hasFiles) {
        await _sendStagedFiles(uid);
      }
      
      setState(() => _replyTo = null);
      // The message listener will handle scrolling after the message appears
    } catch (e) {
      print('❌ Failed to send message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(
              content: Text('Failed to send: ${e.toString().replaceAll('Exception: ', '')}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ));
        // Restore text so the user doesn't lose their message
        if (hasText) {
          _textCtrl.text = text;
        }
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _onAttach() async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Show attachment options in GridView
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Share',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Grid of options
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _AttachmentOption(
                    icon: Icons.photo_library_rounded,
                    label: 'Photo',
                    color: Colors.purple,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(uid);
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.videocam_rounded,
                    label: 'Video',
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      _pickVideo(uid);
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.insert_drive_file_rounded,
                    label: 'Document',
                    color: Colors.blue,
                    onTap: () {
                      Navigator.pop(context);
                      _pickFile(uid);
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.mic_rounded,
                    label: 'Voice',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context);
                      _startVoiceRecording();
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'Transfer',
                    color: Colors.green,
                    onTap: () async {
                      Navigator.pop(context);
                      await _showTransferModal();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTransferModal() async {
    final conversationAsync = ref.read(conversationByIdProvider(widget.conversationId));
    final conversation = conversationAsync.value;
    
    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load conversation details')),
      );
      return;
    }

    // Get recipient info
    final currentUserId = ref.read(currentUserProvider)?.uid;
    if (currentUserId == null) return;

    // For 1-on-1 chats only
    if (conversation.type != 'direct') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfers are only available in direct chats')),
      );
      return;
    }

    final recipientId = conversation.participantIds.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );

    if (recipientId.isEmpty) return;

    // Get recipient profile
    final recipientProfile = await ref.read(userProfileByIdProvider(recipientId).future);
    
    if (!mounted) return;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ChatTransferModal(
        recipientId: recipientId,
        recipientName: recipientProfile?.fullName ?? 'User',
      ),
    );

    // If transfer was successful, optionally send a message
    if (result == true && mounted) {
      // Transfer successful - notification already sent
      // Could optionally send a chat message here
    }
  }

  Future<void> _pickImage(String uid) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final file = File(image.path);
      final fileName = image.path.split('/').last;
      
      // Stage the image instead of sending immediately
      setState(() {
        _stagedFiles.add(StagedFile(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          file: file,
          fileName: fileName,
          type: 'image',
        ));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to select image: $e')));
      }
    }
  }

  Future<void> _pickVideo(String uid) async {
    try {
      final picker = ImagePicker();
      final video = await picker.pickVideo(source: ImageSource.gallery);
      if (video == null) return;

      final file = File(video.path);
      final fileName = video.path.split('/').last;
      
      // Stage the video instead of sending immediately
      setState(() {
        _stagedFiles.add(StagedFile(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          file: file,
          fileName: fileName,
          type: 'video',
        ));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to select video: $e')));
      }
    }
  }

  Future<void> _pickFile(String uid) async {
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null || result.files.isEmpty) return;

      final file = File(result.files.first.path!);
      final fileName = result.files.first.name;
      
      // Stage the file instead of sending immediately
      setState(() {
        _stagedFiles.add(StagedFile(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          file: file,
          fileName: fileName,
          type: 'file',
        ));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to select file: $e')));
      }
    }
  }
  
  void _removeStagedFile(String id) {
    setState(() {
      _stagedFiles.removeWhere((f) => f.id == id);
    });
  }
  
  Future<void> _sendStagedFiles(String uid) async {
    if (_stagedFiles.isEmpty) return;
    
    try {
      print('📤 [ChatScreen] ========== SENDING STAGED FILES ==========');
      print('📤 [ChatScreen] Number of files: ${_stagedFiles.length}');
      
      // Small delay to ensure proper ordering after text message
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Create and send messages immediately for all staged files
      for (int i = 0; i < _stagedFiles.length; i++) {
        final staged = _stagedFiles[i];
        print('📤 [ChatScreen] Processing file ${i + 1}/${_stagedFiles.length}: ${staged.fileName}');
        print('   Type: ${staged.type}');
        
        // Small delay between each file to ensure ordering
        if (i > 0) {
          await Future.delayed(const Duration(milliseconds: 50));
        }
        
        // Create message ID upfront
        final messageId = FirebaseFirestore.instance.collection('messages').doc().id;
        print('   Message ID: $messageId');
        
        // Send message immediately with empty media_urls (to be filled after upload)
        await ref.read(chatRepositoryProvider).sendMessage(
          convId: _convId,
          senderId: uid,
          type: staged.type,
          content: staged.type == 'file' ? staged.fileName : null,
          mediaUrl: null, // Will be updated after upload
          replyToId: _replyTo?.id,
          messageId: messageId, // Use predefined ID
        );
        
        print('✅ [ChatScreen] Message sent with ID: $messageId');
        
        // Create upload task
        final uploadTask = UploadTask(
          id: '${messageId}_upload',
          messageId: messageId,
          conversationId: _convId,
          file: staged.file,
          fileName: staged.fileName,
          type: staged.type,
          localFilePath: staged.file.path,
        );
        
        print('📤 [ChatScreen] Starting background upload...');
        
        // Start background upload
        BackgroundUploadService().startUpload(uploadTask);
      }
      
      print('✅ [ChatScreen] All messages sent, uploads running in background');
      print('📤 [ChatScreen] ==========================================');
      
      // Clear staged files after sending
      setState(() {
        _stagedFiles.clear();
        _replyTo = null;
      });
    } catch (e, stackTrace) {
      print('❌ [ChatScreen] Failed to send files: $e');
      print('❌ [ChatScreen] Stack trace: $stackTrace');
      
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to send files: $e')));
      }
    }
  }

  /// Start voice recording
  void _startVoiceRecording() {
    setState(() => _isRecordingVoice = true);
  }

  /// Cancel voice recording
  void _cancelVoiceRecording() {
    setState(() => _isRecordingVoice = false);
  }

  /// Send voice note
  Future<void> _sendVoiceNote(String audioPath) async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    setState(() {
      _isRecordingVoice = false;
      _sending = true;
    });

    try {
      // Get audio duration
      final file = File(audioPath);
      final fileSize = await file.length();
      
      // Upload to Firebase Storage
      final fileName = audioPath.split('/').last;
      final remoteFilePath = FirebaseStorageConfig.getChatPath(
        uid, 
        '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      
      final url = await FirebaseStorageService.uploadFile(
        filePath: audioPath,
        remoteFilePath: remoteFilePath,
      );

      // Estimate duration from file size (rough estimate: 128kbps = 16KB/s)
      // More accurate would be to parse the audio file, but this is simpler
      final estimatedDuration = (fileSize / (16 * 1024)).round();

      // Send voice message
      await ref.read(chatRepositoryProvider).sendVoiceMessage(
            convId: _convId,
            senderId: uid,
            audioUrl: url,
            durationSeconds: estimatedDuration,
            replyToId: _replyTo?.id,
          );

      setState(() => _replyTo = null);
      _scrollToBottom(animate: true);

      // Delete local file
      try {
        await file.delete();
      } catch (_) {
        // Ignore deletion errors
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to send voice note: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteMessage(Message msg) async {
    try {
      await ref.read(chatRepositoryProvider).deleteMessage(_convId, msg.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      }
    }
  }

  Future<void> _forwardMessage(Message msg) async {
    if (!mounted) return;
    
    // Get list of conversations to forward to
    final conversationsAsync = ref.read(conversationsProvider);
    final conversations = conversationsAsync.value ?? [];
    
    if (conversations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No conversations available')),
      );
      return;
    }

    // Show conversation picker dialog
    final selectedConvId = await showDialog<String>(
      context: context,
      builder: (context) => _ForwardMessageDialog(conversations: conversations),
    );

    if (selectedConvId == null || !mounted) return;

    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    try {
      // Forward the message
      await ref.read(chatRepositoryProvider).sendMessage(
        convId: selectedConvId,
        senderId: uid,
        type: msg.type,
        content: msg.content,
        mediaUrl: msg.mediaUrls.isNotEmpty ? msg.mediaUrls.first as String? : null,
        audioUrl: msg.audioUrl,
        durationSeconds: msg.durationSeconds,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message forwarded successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to forward message: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.bgDark : const Color(0xFFF0F4FF);
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final convAsync = ref.watch(conversationByIdProvider(_convId));
    final messagesAsync = ref.watch(recentMessagesProvider(_convId));  // [NEW] Use paginated provider
    final typingAsync = ref.watch(typingUsersProvider(_convId));
    final currentUid = ref.watch(currentUserProvider)?.uid ?? '';

    // [NEW] Listen for new messages from stream and merge with loaded messages
    ref.listen(recentMessagesProvider(_convId), (previous, next) {
      // Critical: Check mounted first before any operations
      if (!mounted) {
        print('⚠️ [ChatScreen] Ignoring message update - widget disposed');
        return;
      }
      
      if (next.hasValue) {
        final currentUid = ref.read(currentUserProvider)?.uid;
        if (currentUid == null || !mounted) return;
        
        final streamMessages = next.value!;
        
        // [NEW] On initial load, set up the message list
        if (!_initialLoadDone && streamMessages.isNotEmpty) {
          setState(() {
            _allMessages.clear();
            _allMessages.addAll(streamMessages);
            _initialLoadDone = true;
          });
          print('✅ [ChatScreen] Initial load: ${streamMessages.length} messages');
        } else if (_initialLoadDone) {
          // [FIX] Update existing messages AND add new ones
          // This ensures read receipts update in real-time!
          setState(() {
            // Update existing messages with new read status
            for (var i = 0; i < _allMessages.length; i++) {
              final streamMsg = streamMessages.firstWhere(
                (m) => m.id == _allMessages[i].id,
                orElse: () => _allMessages[i],
              );
              _allMessages[i] = streamMsg;
            }
            
            // Add genuinely new messages
            final newMessages = streamMessages.where((streamMsg) =>
              !_allMessages.any((m) => m.id == streamMsg.id)
            ).toList();
            
            if (newMessages.isNotEmpty) {
              _allMessages.addAll(newMessages);
              // Sort to maintain chronological order
              _allMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
              print('✅ [ChatScreen] Added ${newMessages.length} new messages. Total: ${_allMessages.length}');
              
              // Update last_read_at whenever new messages arrive while chat is open
              // This ensures real-time read receipt updates
              _markAsRead();
            }
          });
        }
        
        if (!mounted) return; // Final check before UI operations
        
        // Handle initial scroll when messages first load - ONLY ONCE
        if (!_initialScrollDone && _allMessages.isNotEmpty) {
          _initialScrollDone = true;
          // Scroll to bottom on initial load only - NO DELAY for instant feel
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _scrollToBottom(animate: false);
          });
        }
        // ONLY scroll to bottom when USER sends a new message (not for incoming messages)
        else if (_sending && _allMessages.isNotEmpty && 
                 _allMessages.last.senderId == currentUid) {
          _scrollToBottom(animate: true);
        }
        // For incoming messages while at bottom, scroll smoothly
        else if (_allMessages.isNotEmpty && 
                 _allMessages.last.senderId != currentUid &&
                 _scrollCtrl.hasClients) {
          // REVERSED ListView: bottom = near position 0
          final isAtBottom = _scrollCtrl.position.pixels < 100;  // Changed logic
          if (isAtBottom) {
            _scrollToBottom(animate: true);
          }
        }
      }
    });

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: textPrimary),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: convAsync.when(
          loading: () => _AppBarTitle(
            name: '…',
            subtitle: null,
            avatar: null,
            isDark: isDark,
          ),
          error: (_, __) => _AppBarTitle(
            name: 'Chat',
            subtitle: null,
            avatar: null,
            isDark: isDark,
          ),
          data: (conv) {
            if (conv == null) {
              return _AppBarTitle(
                  name: 'Chat', subtitle: null, avatar: null, isDark: isDark);
            }
            final typing = typingAsync.valueOrNull ?? [];
            final othersTyping =
                typing.where((uid) => uid != currentUid).toList();
            return _AppBarTitle(
              name: conv.displayName,
              subtitle: othersTyping.isNotEmpty ? 'typing…' : null,
              avatar: conv.displayAvatar,
              userId: conv.otherUserId,
              isGroup: conv.isGroup,
              conversationId: conv.id, // Pass conversationId for groups
              isDark: isDark,
            );
          },
        ),
        actions: [
          const SizedBox(width: 8),
          // Audio call button
          IconButton(
            icon: const Icon(Icons.call),
            tooltip: 'Voice Call',
            onPressed: () => _initiateCall('audio'),
          ),
          // Video call button
          IconButton(
            icon: const Icon(Icons.videocam),
            tooltip: 'Video Call',
            onPressed: () => _initiateCall('video'),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              isDark
                  ? 'assets/images/chat_bg_dark.jpg'
                  : 'assets/images/chat_bg_light.jpg',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          children: [
            // ── Messages list ────────────────────────────────────────────
            Expanded(
              child: messagesAsync.when(
              loading: () {
                // Show cached messages if available, otherwise show loader
                if (_allMessages.isNotEmpty) {
                  // We have cached messages from previous session - show them!
                  return _buildMessagesList(
                    displayMessages: _allMessages,
                    currentUid: currentUid,
                    isDark: isDark,
                    textSecondary: textSecondary,
                    conversation: convAsync.value,
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
              error: (e, stack) {
                print('❌ Messages error: $e');
                print('Stack: $stack');
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          size: 48, color: textSecondary),
                      const SizedBox(height: 8),
                      Text('Failed to load messages',
                          style: TextStyle(color: textSecondary)),
                      const SizedBox(height: 4),
                      Text(e.toString(),
                          style: TextStyle(color: textSecondary, fontSize: 11),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(messagesProvider(_convId)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              },
              data: (messages) {
                // [NEW] Use _allMessages for display (combines stream + pagination)
                // On initial load, show stream messages immediately
                final displayMessages = _initialLoadDone ? _allMessages : messages;
                
                if (displayMessages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 56,
                            color:
                                textSecondary.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text('No messages yet',
                            style: TextStyle(color: textSecondary)),
                        const SizedBox(height: 4),
                        Text('Say hello!',
                            style: TextStyle(
                                color: textSecondary, fontSize: 13)),
                      ],
                    ),
                  );
                }
                
                // Use the extracted reversed ListView method - NO MORE YANK!
                return _buildMessagesList(
                  displayMessages: displayMessages,
                  currentUid: currentUid,
                  isDark: isDark,
                  textSecondary: textSecondary,
                  conversation: convAsync.value,
                );
              },
            ),
          ),
          // ── Reply preview ────────────────────────────────────────────
          if (_replyTo != null)
            _ReplyPreview(
              msg: _replyTo!,
              isDark: isDark,
              onDismiss: () => setState(() => _replyTo = null),
            ),
          // ── Voice Recorder ───────────────────────────────────────────
          if (_isRecordingVoice)
            VoiceRecorderWidget(
              onSend: _sendVoiceNote,
              onCancel: _cancelVoiceRecording,
            ),
          // ── Composer ─────────────────────────────────────────────────
          if (!_isRecordingVoice)
            _Composer(
              controller: _textCtrl,
              isDark: isDark,
              sending: _sending,
              onTyping: _onTyping,
              onSend: _sendText,
              onAttach: _onAttach,
              onVoiceRecord: _startVoiceRecording,
              stagedFiles: _stagedFiles,
              onRemoveFile: _removeStagedFile,
            ),
          ],
        ),
      ),
    );
  }

  /// Build messages list widget (extracted for reuse in loading state)
  Widget _buildMessagesList({
    required List<Message> displayMessages,
    required String currentUid,
    required bool isDark,
    required Color textSecondary,
    Conversation? conversation,
  }) {
    // Use REVERSED ListView to build from bottom-up (eliminates yank)
    return ListView.builder(
      controller: _scrollCtrl,
      reverse: true,  // BUILD FROM BOTTOM - NO MORE YANK!
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: displayMessages.length + (_hasMoreMessages ? 1 : 0),
      itemBuilder: (context, i) {
        // Show loading indicator at BOTTOM when reversed (index == length)
        if (i == displayMessages.length && _hasMoreMessages) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: _isLoadingMore
                  ? const CircularProgressIndicator()
                  : Text(
                      'Scroll up to load older messages',
                      style: TextStyle(
                        color: textSecondary.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
            ),
          );
        }
        
        // REVERSED: Last message is at index 0
        final messageIndex = displayMessages.length - 1 - i;
        final msg = displayMessages[messageIndex];
        final isMine = msg.senderId == currentUid;
        
        // Show date divider if this is the first message OR if the PREVIOUS message is from a different day
        // Since list is reversed (newest at bottom), we check messageIndex - 1 (the message above)
        final showDate = messageIndex == 0 ||
            !_sameDay(
                displayMessages[messageIndex - 1].createdAt, msg.createdAt);
        
        // Check if this is a group chat (based on conversation type)
        final isGroup = conversation?.type == 'group';
        
        return Column(
          children: [
            // Date divider goes first when reversed (before the message)
            if (showDate)
              _DateDivider(date: msg.createdAt, isDark: isDark),
            GestureDetector(
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity! > 300) {
                  setState(() => _replyTo = msg);
                }
              },
              child: isGroup && !isMine
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Sender avatar for group chats
                          GestureDetector(
                            onTap: () => context.push('/chats/user/${msg.senderId}'),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.primarySurface,
                              backgroundImage: msg.senderAvatar != null
                                  ? CachedNetworkImageProvider(msg.senderAvatar!)
                                  : null,
                              child: msg.senderAvatar == null
                                  ? Text(
                                      msg.senderName?.isNotEmpty == true
                                          ? msg.senderName![0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Message bubble
                          Expanded(
                            child: _MessageBubble(
                              msg: msg,
                              isMine: isMine,
                              isDark: isDark,
                              replyTo: msg.replyToId != null
                                  ? displayMessages.where((m) => m.id == msg.replyToId).firstOrNull
                                  : null,
                              onReply: () => setState(() => _replyTo = msg),
                              onDelete: isMine ? () => _deleteMessage(msg) : null,
                              onForward: () => _forwardMessage(msg),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _MessageBubble(
                      msg: msg,
                      isMine: isMine,
                      isDark: isDark,
                      replyTo: msg.replyToId != null
                          ? displayMessages.where((m) => m.id == msg.replyToId).firstOrNull
                          : null,
                      onReply: () => setState(() => _replyTo = msg),
                      onDelete: isMine ? () => _deleteMessage(msg) : null,
                      onForward: () => _forwardMessage(msg),
                    ),
            ),
          ],
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── AppBar title ──────────────────────────────────────────────────────────

class _AppBarTitle extends ConsumerWidget {
  final String name;
  final String? subtitle;
  final String? avatar;
  final String? userId;
  final bool isDark;
  final bool isGroup;
  final String? conversationId; // Add conversationId for groups

  const _AppBarTitle({
    required this.name,
    required this.subtitle,
    required this.avatar,
    this.userId,
    required this.isDark,
    this.isGroup = false,
    this.conversationId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;

    // Stream online status for direct chats (RTDB-based)
    String? displaySubtitle = subtitle;
    if (!isGroup && userId != null && subtitle == null) {
      // Watch online status from RTDB
      final onlineStatusAsync = ref.watch(userOnlineStatusProvider(userId!));
      
      displaySubtitle = onlineStatusAsync.when(
        data: (isOnline) {
          if (isOnline) {
            return 'Online';
          } else {
            final lastSeenAsync = ref.watch(userLastSeenProvider(userId!));
            return lastSeenAsync.when(
              data: (lastSeen) {
                final presenceService = PresenceService();
                return presenceService.formatLastSeen(lastSeen, false);
              },
              loading: () => 'Last seen recently',
              error: (_, __) => null,
            );
          }
        },
        loading: () => null,
        error: (_, __) => null,
      );
    }

    final content = Row(
      children: [
        GestureDetector(
          onTap: avatar != null
              ? () {
                  showFullScreenImage(
                    context,
                    imageUrl: avatar!,
                    heroTag: isGroup ? 'group_avatar_$conversationId' : 'user_avatar_$userId',
                    title: name,
                  );
                }
              : null,
          child: Hero(
            tag: isGroup ? 'group_avatar_$conversationId' : 'user_avatar_$userId',
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primarySurface,
              backgroundImage:
                  avatar != null ? CachedNetworkImageProvider(avatar!) : null,
              child: avatar == null
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              if (displaySubtitle != null)
                Text(
                  displaySubtitle,
                  style: TextStyle(
                    color: displaySubtitle == 'online'
                        ? AppColors.primary  // Green for online
                        : textPrimary.withValues(alpha: 0.6),  // Gray for last seen/typing
                    fontSize: 11,
                    fontWeight: displaySubtitle == 'online'
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
            ],
          ),
        ),
        if (!isGroup && userId != null)
          Icon(Icons.info_outline, size: 18, color: textPrimary.withValues(alpha: 0.6)),
      ],
    );

    // Make tappable for both direct chats and groups
    if (!isGroup && userId != null) {
      return GestureDetector(
        onTap: () => context.push('/chats/user/$userId'),
        child: content,
      );
    } else if (isGroup && conversationId != null) {
      return GestureDetector(
        onTap: () {
          print('🔍 [AppBarTitle] Navigating to group info: /chats/group/$conversationId');
          context.push('/chats/group/$conversationId');
        },
        child: content,
      );
    }

    return content;
  }
}

// ── Message bubble ────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final Message msg;
  final bool isMine;
  final bool isDark;
  final Message? replyTo;
  final VoidCallback onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onForward;

  const _MessageBubble({
    required this.msg,
    required this.isMine,
    required this.isDark,
    this.replyTo,
    required this.onReply,
    this.onDelete,
    this.onForward,
  });

  @override
  Widget build(BuildContext context) {
    if (msg.isDeleted) return _DeletedBubble(isMine: isMine, isDark: isDark);

    // System messages (group changes, etc.) - special styling
    if (msg.type == 'system') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark 
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            msg.content ?? '',
            style: TextStyle(
              color: isDark 
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final bubbleBg = isMine
        ? AppColors.primary
        : (isDark ? AppColors.cardDark : Colors.white);
    final textColor = isMine ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary);
    final timeColor = isMine
        ? Colors.white.withValues(alpha: 0.7)
        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary);

    return GestureDetector(
      onLongPress: () => _showOptions(context),
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          decoration: BoxDecoration(
            color: bubbleBg,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMine ? 18 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sender name (group chats)
                if (!isMine && msg.senderName != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(msg.senderName!,
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12)),
                  ),
                // Reply preview
                if (replyTo != null)
                  _InlineReplyPreview(
                      replyTo: replyTo!, isMine: isMine),
                // Content
                if (msg.type == 'system' && msg.content != null)
                  // System messages (group changes, etc.)
                  Text(
                    msg.content!,
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.8),
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  )
                else if (msg.type == 'text' && msg.content != null)
                  Text(msg.content!,
                      style: TextStyle(color: textColor, fontSize: 15))
                else if (msg.type == 'voice' && msg.audioUrl != null)
                  VoiceNotePlayer(
                    audioUrl: msg.audioUrl!,
                    durationSeconds: msg.durationSeconds,
                    primaryColor: isMine ? Colors.white : AppColors.primary,
                    backgroundColor: isMine 
                        ? Colors.white.withValues(alpha: 0.2)
                        : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
                  )
                else if (msg.type == 'image')
                  _buildMediaWithUploadProgress(
                    context: context,
                    msg: msg,
                    child: GestureDetector(
                      onTap: () {
                        if (msg.mediaUrls.isNotEmpty && msg.mediaUrls.first.toString().isNotEmpty) {
                          showFullScreenImage(
                            context,
                            imageUrl: msg.mediaUrls.first as String,
                            title: msg.senderName,
                          );
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: msg.mediaUrls.isNotEmpty && msg.mediaUrls.first.toString().isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: msg.mediaUrls.first as String,
                                width: 200,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 200,
                                height: 150,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.image, size: 48, color: Colors.grey[600]),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Image',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  )
                else if (msg.type == 'video')
                  _buildMediaWithUploadProgress(
                    context: context,
                    msg: msg,
                    child: GestureDetector(
                      onTap: () {
                        if (msg.mediaUrls.isNotEmpty && msg.mediaUrls.first.toString().isNotEmpty) {
                          showFullScreenVideo(
                            context,
                            videoUrl: msg.mediaUrls.first as String,
                            title: msg.senderName ?? 'Video',
                          );
                        }
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 200,
                            height: 150,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.videocam,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          if (msg.mediaUrls.isNotEmpty && msg.mediaUrls.first.toString().isNotEmpty)
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(12),
                              child: const Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 40,
                              ),
                            ),
                          Positioned(
                            bottom: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.videocam, size: 14, color: Colors.white),
                                  SizedBox(width: 4),
                                  Text('Video', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (msg.type == 'file' && msg.mediaUrls.isNotEmpty)
                  _FileMessageBubble(
                    fileName: msg.content ?? 'File',
                    fileUrl: msg.mediaUrls.first as String,
                    isMine: isMine,
                    isDark: isDark,
                  )
                else if (msg.type == 'transfer')
                  _TransferMessageBubble(
                    amount: msg.amount ?? 0.0,
                    // Determine transfer type based on current user's perspective
                    transferType: isMine ? 'sent' : 'received',
                    recipientName: msg.recipientName,
                    senderName: msg.senderNameTransfer,
                    note: msg.note,
                    reference: msg.reference,
                    transactionId: msg.transactionId,
                    isMine: isMine,
                    isDark: isDark,
                    onTap: () {
                      if (msg.transactionId != null) {
                        context.push('/wallet/transaction/${msg.transactionId}');
                      }
                    },
                  )
                else if (msg.type == 'call')
                  _CallMessageBubble(
                    callType: msg.callType ?? 'audio',
                    content: msg.content ?? 'Call',
                    isMine: isMine,
                    isDark: isDark,
                  ),
                // Timestamp with read receipts
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          TimeFormatUtils.formatTime(msg.createdAt.toLocal()),
                          style: TextStyle(color: timeColor, fontSize: 10),
                        ),
                        // Read receipt checkmarks (only for sent messages)
                        if (isMine) ...[
                          const SizedBox(width: 4),
                          _ReadReceiptIcon(
                            message: msg,
                            color: timeColor,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Wrap media with upload progress overlay
  Widget _buildMediaWithUploadProgress({
    required BuildContext context,
    required Message msg,
    required Widget child,
  }) {
    return Consumer(
      builder: (context, ref, _) {
        final uploadService = BackgroundUploadService();
        final uploadTask = uploadService.getTaskByMessageId(msg.id);
        
        // Check if message has cancelled or failed status in Firestore
        final firestoreStatus = msg.uploadStatus;
        
        // If message is cancelled in Firestore, show cancelled overlay
        if (firestoreStatus == 'cancelled') {
          return Stack(
            children: [
              child,
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cancel_outlined,
                          color: Colors.white70,
                          size: 40,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Cancelled',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        
        // If message is failed in Firestore, show failed overlay
        if (firestoreStatus == 'failed') {
          return Stack(
            children: [
              child,
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.white,
                          size: 40,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Upload failed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            // Retry by creating a new upload task
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please resend the file'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Tap to retry', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        
        // If no upload task or upload completed, show media normally
        if (uploadTask == null || uploadTask.status == UploadStatus.completed) {
          return child;
        }
        
        // Show media with upload progress overlay
        return Stack(
          children: [
            child,
            Positioned.fill(
              child: UploadProgressOverlay(
                task: uploadTask,
                onRetry: () {
                  uploadService.retryUpload(uploadTask.id);
                },
                onCancel: () {
                  uploadService.cancelUpload(uploadTask.id);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply_rounded, color: AppColors.primary),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(context);
                onReply();
              },
            ),
            ListTile(
              leading: const Icon(Icons.forward_rounded, color: AppColors.primary),
              title: const Text('Forward'),
              onTap: () {
                Navigator.pop(context);
                if (onForward != null) onForward!();
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded, color: AppColors.primary),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(context);
                if (msg.content != null) {
                  Clipboard.setData(ClipboardData(text: msg.content!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Copied to clipboard'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
            ),
            if (onDelete != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger),
                title: const Text('Delete for everyone',
                    style: TextStyle(color: AppColors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  onDelete!();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _DeletedBubble extends StatelessWidget {
  final bool isMine;
  final bool isDark;
  const _DeletedBubble({required this.isMine, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.cardDark.withValues(alpha: 0.5)
              : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block_rounded,
                size: 14,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Message deleted',
              style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                  fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Read Receipt Icon ─────────────────────────────────────────────────────

class _ReadReceiptIcon extends StatelessWidget {
  final Message message;
  final Color color;

  const _ReadReceiptIcon({
    required this.message,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Determine receipt status
    final bool isRead = message.readAt != null;
    final bool isDelivered = message.deliveredAt != null;
    
    if (isRead) {
      // Double blue checkmarks (read)
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.done_all_rounded,
            size: 14,
            color: Colors.blue[400],
          ),
        ],
      );
    } else if (isDelivered) {
      // Double gray checkmarks (delivered)
      return Icon(
        Icons.done_all_rounded,
        size: 14,
        color: color,
      );
    } else {
      // Single gray checkmark (sent)
      return Icon(
        Icons.done_rounded,
        size: 14,
        color: color,
      );
    }
  }
}

class _InlineReplyPreview extends StatelessWidget {
  final Message replyTo;
  final bool isMine;
  const _InlineReplyPreview({required this.replyTo, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isMine
            ? Colors.white.withValues(alpha: 0.2)
            : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
              color: isMine ? Colors.white : AppColors.primary, width: 3),
        ),
      ),
      child: Text(
        replyTo.content ?? '📷 Media',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontSize: 12,
            color: isMine ? Colors.white70 : AppColors.primary),
      ),
    );
  }
}

// ── Date divider ──────────────────────────────────────────────────────────

class _DateDivider extends StatelessWidget {
  final DateTime date;
  final bool isDark;
  const _DateDivider({required this.date, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String label;
    if (_sameDay(date, now)) {
      label = 'Today';
    } else if (_sameDay(date, now.subtract(const Duration(days: 1)))) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMMM d, y').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(label,
                style: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    fontSize: 11)),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── Reply preview bar ─────────────────────────────────────────────────────

class _ReplyPreview extends StatelessWidget {
  final Message msg;
  final bool isDark;
  final VoidCallback onDismiss;
  const _ReplyPreview(
      {required this.msg, required this.isDark, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.cardDark : AppColors.surfaceLight;

    return Container(
      color: surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Container(
              width: 3, height: 36, color: AppColors.primary, margin: const EdgeInsets.only(right: 8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  msg.senderName ?? 'You',
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12),
                ),
                Text(
                  msg.content ?? '📷 Media',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                      fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

// ── Composer ──────────────────────────────────────────────────────────────

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool isDark;
  final bool sending;
  final VoidCallback onTyping;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onVoiceRecord;
  final List<StagedFile> stagedFiles;
  final Function(String) onRemoveFile;

  const _Composer({
    required this.controller,
    required this.isDark,
    required this.sending,
    required this.onTyping,
    required this.onSend,
    required this.onAttach,
    required this.onVoiceRecord,
    required this.stagedFiles,
    required this.onRemoveFile,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final inputBg = isDark ? AppColors.cardDark : Colors.grey[200]!;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return SafeArea(
      top: false,
      child: Container(
        color: surface,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // File previews (WhatsApp-style)
            if (stagedFiles.isNotEmpty)
              Container(
                height: 80,
                padding: const EdgeInsets.only(bottom: 8),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: stagedFiles.length,
                  itemBuilder: (context, index) {
                    final file = stagedFiles[index];
                    return _FilePreviewChip(
                      file: file,
                      isDark: isDark,
                      onRemove: () => onRemoveFile(file.id),
                    );
                  },
                ),
              ),
            // Input row
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Attachment button
                IconButton(
                  icon: Icon(Icons.attach_file_rounded, color: textSecondary),
                  onPressed: onAttach,
                ),
                // Text input
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      color: inputBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: controller,
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(color: textPrimary),
                      onChanged: (_) => onTyping(),
                      decoration: InputDecoration(
                        hintText: stagedFiles.isNotEmpty 
                            ? 'Add a caption...' 
                            : 'Type a message…',
                        hintStyle:
                            TextStyle(color: textSecondary, fontSize: 15),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Send button or Microphone button
                AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final hasText = controller.text.trim().isNotEmpty;
                    final hasFiles = stagedFiles.isNotEmpty;
                    final canSend = hasText || hasFiles;
                    
                    return GestureDetector(
                      onTap: canSend 
                          ? ((canSend && !sending) ? onSend : null)
                          : onVoiceRecord,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: canSend
                              ? AppColors.primary
                              : (isDark ? AppColors.cardDark : Colors.grey[200]),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : Icon(
                                  canSend ? Icons.send_rounded : Icons.mic_rounded,
                                  size: 20,
                                  color: canSend ? Colors.white : textSecondary,
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── File Preview Chip ─────────────────────────────────────────────────────────
class _FilePreviewChip extends StatelessWidget {
  final StagedFile file;
  final bool isDark;
  final VoidCallback onRemove;

  const _FilePreviewChip({
    required this.file,
    required this.isDark,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isImage = file.type == 'image';
    
    return Container(
      width: 70,
      margin: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          // File preview
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isDark ? AppColors.cardDark : Colors.grey[200],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: isImage
                  ? Image.file(
                      file.file,
                      fit: BoxFit.cover,
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          file.type == 'video' 
                              ? Icons.videocam_rounded 
                              : Icons.insert_drive_file_rounded,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                          size: 24,
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            file.fileName.length > 8
                                ? '${file.fileName.substring(0, 8)}...'
                                : file.fileName,
                            style: TextStyle(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          // Remove button
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// CONVERSATION LIST WIDGETS (used by main_screen.dart _ChatsTabWrapper)
// ════════════════════════════════════════════════════════════════════════════

class ConversationTile extends ConsumerStatefulWidget {
  final Conversation conversation;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelected;
  final bool isSelectionMode;

  const ConversationTile({
    super.key,
    required this.conversation,
    required this.isDark,
    required this.onTap,
    this.onLongPress,
    this.isSelected = false,
    this.isSelectionMode = false,
  });

  @override
  ConsumerState<ConversationTile> createState() => _ConversationTileState();
}

class _ConversationTileState extends ConsumerState<ConversationTile> {
  List<String> _tags = [];
  StreamSubscription<String>? _tagChangeSubscription;

  @override
  void initState() {
    super.initState();
    _loadTags();
    
    // Listen for tag changes
    _tagChangeSubscription = ConversationTagsService.tagChanges.listen((changedConvId) {
      if (changedConvId == widget.conversation.id && mounted) {
        _loadTags(); // Reload tags only for this conversation
      }
    });
  }

  @override
  void dispose() {
    _tagChangeSubscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(ConversationTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversation.id != widget.conversation.id) {
      _loadTags();
    }
  }

  Future<void> _loadTags() async {
    final tags = await ConversationTagsService.getConversationTags(widget.conversation.id);
    if (mounted) {
      setState(() => _tags = tags);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary =
        widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final surface = widget.isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = widget.isDark ? AppColors.borderDark : AppColors.borderLight;
    final avatar = widget.conversation.displayAvatar;
    final name = widget.conversation.displayName;
    
    // Watch typing users
    final typingAsync = ref.watch(typingUsersProvider(widget.conversation.id));
    final currentUid = ref.watch(currentUserProvider)?.uid ?? '';
    final typing = typingAsync.valueOrNull ?? [];
    final othersTyping = typing.where((uid) => uid != currentUid).toList();
    final isTyping = othersTyping.isNotEmpty;

    return InkWell(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: widget.isSelected
              ? AppColors.primary.withOpacity(0.15)
              : widget.conversation.unreadCount > 0
                  ? (widget.isDark ? AppColors.primary.withOpacity(0.08) : AppColors.primary.withOpacity(0.05))
                  : surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.isSelected
                ? AppColors.primary
                : widget.conversation.isPinned 
                    ? AppColors.primary.withOpacity(0.5) 
                    : widget.conversation.unreadCount > 0
                        ? AppColors.primary.withOpacity(0.3)
                        : border,
            width: widget.isSelected || widget.conversation.unreadCount > 0 ? 1.5 : 1,
          ),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: widget.isSelectionMode
              ? Checkbox(
                  value: widget.isSelected,
                  onChanged: (_) => widget.onTap(),
                  activeColor: AppColors.primary,
                )
              : GestureDetector(
                  onTap: () {
                    // For direct chats, navigate to user profile
                    if (!widget.conversation.isGroup && widget.conversation.otherUserId != null) {
                      context.push('/chats/user/${widget.conversation.otherUserId}');
                    }
                    // For group chats, navigate to group info
                    else if (widget.conversation.isGroup) {
                      context.push('/chats/group/${widget.conversation.id}');
                    }
                  },
                  child: Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primarySurface,
                backgroundImage: avatar != null
                    ? CachedNetworkImageProvider(avatar)
                    : null,
                child: avatar == null
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18),
                      )
                    : null,
              ),
              // Online status indicator for direct chats
              if (!widget.conversation.isGroup && widget.conversation.otherUserId != null)
                Consumer(
                  builder: (context, ref, child) {
                    final onlineStatusAsync = ref.watch(
                      userOnlineStatusProvider(widget.conversation.otherUserId!)
                    );
                    final isOnline = onlineStatusAsync.valueOrNull ?? false;
                    
                    return isOnline
                        ? Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: surface, width: 2),
                              ),
                            ),
                          )
                        : const SizedBox.shrink();
                  },
                ),
              if (widget.conversation.isGroup)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: surface, width: 1.5)),
                    child: const Icon(Icons.group,
                        size: 10, color: Colors.white),
                  ),
                ),
              if (widget.conversation.isPinned)
                Positioned(
                  left: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: surface, width: 1.5)),
                    child: const Icon(Icons.push_pin,
                        size: 10, color: Colors.white),
                  ),
                ),
            ],
          ),
                ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                      color: textPrimary,
                      fontWeight: widget.conversation.unreadCount > 0 
                          ? FontWeight.bold  // Bold if unread (WhatsApp style)
                          : FontWeight.w600,
                      fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.conversation.unreadCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.conversation.unreadCount > 99
                        ? '99+'
                        : widget.conversation.unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isTyping)
                // Show typing indicator
                const _TypingIndicator()
              else if (widget.conversation.lastMessageContent != null)
                Text(
                  widget.conversation.lastMessageContent!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.conversation.unreadCount > 0
                        ? textPrimary  // Darker color if unread
                        : textSecondary,
                    fontSize: 13,
                    fontWeight: widget.conversation.unreadCount > 0
                        ? FontWeight.w600  // Bold if unread (WhatsApp style)
                        : FontWeight.normal,
                  ),
                )
              else
                Text('No messages yet',
                    style: TextStyle(
                        color: textSecondary.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontStyle: FontStyle.italic)),
              // Tags row
              if (_tags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: _tags.map((tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.4),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.label_rounded,
                            size: 10,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            tag,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )).toList(),
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Muted icon - check ConversationMember for current user
              Consumer(
                builder: (context, ref, child) {
                  final currentUser = ref.watch(currentUserProvider);
                  if (currentUser == null) return const SizedBox.shrink();

                  // Watch the ConversationMember document for current user
                  final memberStream = FirebaseFirestore.instance
                      .collection('conversations')
                      .doc(widget.conversation.id)
                      .collection('members')
                      .doc(currentUser.uid)
                      .snapshots();

                  return StreamBuilder<DocumentSnapshot>(
                    stream: memberStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();

                      final memberData = snapshot.data?.data() as Map<String, dynamic>?;
                      final isMuted = memberData?['is_muted'] ?? false;
                      final mutedUntil = memberData?['muted_until'] as Timestamp?;

                      // Check if mute has expired
                      if (isMuted && mutedUntil != null) {
                        final now = DateTime.now();
                        final mutedUntilDate = mutedUntil.toDate();
                        if (now.isAfter(mutedUntilDate)) {
                          // Mute has expired, don't show icon
                          return const SizedBox.shrink();
                        }
                      }

                      if (!isMuted) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.notifications_off,
                          size: 16,
                          color: textSecondary,
                        ),
                      );
                    },
                  );
                },
              ),
              // Timestamp
              if (widget.conversation.lastMessageAt != null)
                Text(
                  _formatTime(widget.conversation.lastMessageAt!),
                  style: TextStyle(
                      color: widget.conversation.unreadCount > 0
                          ? AppColors.primary
                          : textSecondary,
                      fontSize: 11,
                      fontWeight: widget.conversation.unreadCount > 0
                          ? FontWeight.bold
                          : FontWeight.normal),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final local = dt.toLocal();
    if (now.year == local.year &&
        now.month == local.month &&
        now.day == local.day) {
      return TimeFormatUtils.formatTime(local);
    }
    if (now.difference(local).inDays < 7) {
      return DateFormat('EEE').format(local);
    }
    return DateFormat('dd/MM').format(local);
  }
}

class ConversationsSkeleton extends StatelessWidget {
  final bool isDark;
  const ConversationsSkeleton({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 8,
      padding: const EdgeInsets.all(12),
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.grey[200],
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class EmptyChats extends StatelessWidget {
  final bool isDark;
  const EmptyChats({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.chat_bubble_outline_rounded,
              size: 72, color: textSecondary.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text('No conversations yet',
              style: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 17)),
          const SizedBox(height: 8),
          Text('Tap ✏ to start a new chat',
              style: TextStyle(color: textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}

class ChatsErrorView extends StatelessWidget {
  final bool isDark;
  final String message;
  final VoidCallback onRetry;

  const ChatsErrorView({
    super.key,
    required this.isDark,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline,
              size: 48, color: textSecondary.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: textSecondary)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }
}

// ── Typing Indicator Widget ───────────────────────────────────────────────────
class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'typing',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 4),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final delay = index * 0.2;
                final value = (_controller.value - delay).clamp(0.0, 1.0);
                final opacity = (value < 0.5 ? value * 2 : (1 - value) * 2).clamp(0.3, 1.0);
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(opacity),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}

// ── Staged File Model ─────────────────────────────────────────────────────────
class StagedFile {
  final String id;
  final File file;
  final String fileName;
  final String type; // 'image', 'video', 'file'
  
  StagedFile({
    required this.id,
    required this.file,
    required this.fileName,
    required this.type,
  });
}

// ── File Message Bubble ───────────────────────────────────────────────────────
class _FileMessageBubble extends StatefulWidget {
  final String fileName;
  final String fileUrl;
  final bool isMine;
  final bool isDark;

  const _FileMessageBubble({
    required this.fileName,
    required this.fileUrl,
    required this.isMine,
    required this.isDark,
  });

  @override
  State<_FileMessageBubble> createState() => _FileMessageBubbleState();
}

class _FileMessageBubbleState extends State<_FileMessageBubble> {
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _localFilePath;
  final _fileHandler = FileHandlerService.instance;

  @override
  Widget build(BuildContext context) {
    final fileIcon = _fileHandler.getFileIcon(widget.fileName);
    final fileColor = _fileHandler.getFileColor(widget.fileName);
    final textColor = widget.isMine ? Colors.white : Colors.black87;

    return GestureDetector(
      onTap: _isDownloading ? null : _handleFileTap,
      onLongPress: _showFileOptions,
      child: Container(
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: widget.isMine 
              ? Colors.white.withValues(alpha: 0.15)
              : (widget.isDark ? Colors.grey[800] : Colors.grey[200]),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // File icon with color
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: fileColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    fileIcon,
                    color: fileColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                // File name and status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.fileName,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      if (_isDownloading)
                        Text(
                          '${(_downloadProgress * 100).toInt()}%',
                          style: TextStyle(
                            color: textColor.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        )
                      else
                        Text(
                          _localFilePath != null ? 'Tap to open' : 'Tap to download',
                          style: TextStyle(
                            color: textColor.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Download/Open icon
                if (_isDownloading)
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      value: _downloadProgress,
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(textColor),
                    ),
                  )
                else
                  Icon(
                    _localFilePath != null ? Icons.open_in_new : Icons.download,
                    color: textColor,
                    size: 22,
                  ),
              ],
            ),
            // Progress bar
            if (_isDownloading) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _downloadProgress,
                  minHeight: 4,
                  backgroundColor: textColor.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(fileColor),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleFileTap() async {
    if (_localFilePath != null) {
      // File already downloaded, just open it
      try {
        await _fileHandler.downloadAndOpenFile(
          url: widget.fileUrl,
          fileName: widget.fileName,
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to open file: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
      return;
    }

    // Download and open file
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      final filePath = await _fileHandler.downloadAndOpenFile(
        url: widget.fileUrl,
        fileName: widget.fileName,
        onProgress: (progress) {
          if (mounted) {
            setState(() => _downloadProgress = progress);
          }
        },
      );

      if (mounted) {
        setState(() {
          _localFilePath = filePath;
          _isDownloading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDownloading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showFileOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.isDark ? AppColors.cardDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.open_in_new, color: AppColors.primary),
              title: const Text('Open with...'),
              onTap: () {
                Navigator.pop(context);
                _handleFileTap();
              },
            ),
            ListTile(
              leading: Icon(Icons.share, color: AppColors.primary),
              title: const Text('Share'),
              onTap: () async {
                Navigator.pop(context);
                if (_localFilePath != null) {
                  try {
                    await _fileHandler.shareFile(_localFilePath!, widget.fileName);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to share: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                } else {
                  // Download first, then share
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Downloading file...')),
                  );
                  await _handleFileTap();
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.download, color: AppColors.primary),
              title: const Text('Download'),
              onTap: () {
                Navigator.pop(context);
                _handleFileTap();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Attachment Option (GridView Item) ─────────────────────────────────────────
class _AttachmentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AttachmentOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}


// ── Forward Message Dialog ─────────────────────────────────────────────────────
class _ForwardMessageDialog extends StatefulWidget {
  final List<Conversation> conversations;

  const _ForwardMessageDialog({required this.conversations});

  @override
  State<_ForwardMessageDialog> createState() => _ForwardMessageDialogState();
}

class _ForwardMessageDialogState extends State<_ForwardMessageDialog> {
  String _searchQuery = '';
  
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Filter conversations based on search
    final filteredConversations = widget.conversations.where((conv) {
      if (_searchQuery.isEmpty) return true;
      return conv.displayName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return AlertDialog(
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      title: Text(
        'Forward to',
        style: TextStyle(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Search field
            TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              style: TextStyle(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search conversations...',
                hintStyle: TextStyle(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Conversations list
            Flexible(
              child: filteredConversations.isEmpty
                  ? Center(
                      child: Text(
                        'No conversations found',
                        style: TextStyle(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: filteredConversations.length,
                      itemBuilder: (context, index) {
                        final conv = filteredConversations[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                            backgroundImage: conv.avatarUrl != null
                                ? CachedNetworkImageProvider(conv.avatarUrl!)
                                : null,
                            child: conv.avatarUrl == null
                                ? Text(
                                    conv.displayName[0].toUpperCase(),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                          title: Text(
                            conv.displayName,
                            style: TextStyle(
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            conv.type == 'group' ? 'Group chat' : 'Direct message',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                            ),
                          ),
                          onTap: () => Navigator.pop(context, conv.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}


// ── Transfer Message Bubble ────────────────────────────────────────────────
class _TransferMessageBubble extends StatelessWidget {
  final double amount;
  final String transferType; // 'sent' or 'received'
  final String? recipientName;
  final String? senderName;
  final String? note;
  final String? reference;
  final String? transactionId;
  final bool isMine;
  final bool isDark;
  final VoidCallback? onTap;

  const _TransferMessageBubble({
    required this.amount,
    required this.transferType,
    this.recipientName,
    this.senderName,
    this.note,
    this.reference,
    this.transactionId,
    required this.isMine,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSent = transferType == 'sent';
    final displayName = isSent ? recipientName : senderName;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSent
                ? [AppColors.primary.withOpacity(0.8), AppColors.accent.withOpacity(0.8)]
                : [Colors.green.withOpacity(0.8), Colors.green.withOpacity(0.9)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: (isSent ? AppColors.primary : Colors.green).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSent ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSent ? 'Money Sent' : 'Money Received',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (displayName != null)
                        Text(
                          isSent ? 'To $displayName' : 'From $displayName',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Amount
            Center(
              child: Text(
                '₦${NumberFormat('#,##0.00').format(amount)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            
            // Note (if any)
            if (note != null && note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '"$note"',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.95),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Footer with "View Receipt" button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (reference != null)
                  Text(
                    reference!,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 10,
                      fontFamily: 'monospace',
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Receipt',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.receipt_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Call Message Bubble ────────────────────────────────────────────────
class _CallMessageBubble extends StatelessWidget {
  final String callType; // 'audio' or 'video'
  final String content; // e.g., "Voice call • 5m 23s" or "Video call missed"
  final bool isMine;
  final bool isDark;

  const _CallMessageBubble({
    required this.callType,
    required this.content,
    required this.isMine,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Determine icon and color based on call type
    final isVideo = callType == 'video';
    final icon = isVideo ? Icons.videocam : Icons.phone;
    final iconColor = isDark ? Colors.white70 : Colors.black54;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark 
            ? Colors.grey[800]!.withOpacity(0.3)
            : Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Call icon
          Icon(
            icon,
            size: 20,
            color: iconColor,
          ),
          const SizedBox(width: 8),
          
          // Call text
          Text(
            content,
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
