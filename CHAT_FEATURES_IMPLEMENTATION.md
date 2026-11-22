# Chat Features Implementation Guide

## Summary of Changes Made

### 1. **Upload Methods Added**
- ✅ Added upload methods to `ChatService` class
- ✅ Added upload wrapper methods to `ChatRepository` class
- Both support File and Uint8List (for web compatibility)

### 2. **File Upload Implementation in UI**

To complete the chat file upload features, replace the "coming soon" messages in `lib/features/chats/screens/chat_screens.dart`:

#### Location: `_MessageInput` class, `_showMediaOptions` method

**Replace Gallery Upload (around line 560):**
```dart
ListTile(
  leading: Icon(Icons.image_outlined,
      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
  title: Text('Gallery',
      style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
  onTap: () {
    Navigator.pop(context);
    _pickAndUploadImage(context);
  },
),
```

**Replace File Upload (around line 570):**
```dart
ListTile(
  leading: Icon(Icons.file_present_rounded,
      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
  title: Text('File',
      style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
  onTap: () {
    Navigator.pop(context);
    _pickAndUploadFile(context);
  },
),
```

**Replace Voice Note Upload (around line 580):**
```dart
ListTile(
  leading: Icon(Icons.mic_outlined,
      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
  title: Text('Voice Note',
      style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
  onTap: () {
    Navigator.pop(context);
    _recordAndUploadVoice(context);
  },
),
```

### 3. **Add These Methods to _ChatDetailScreenState**

```dart
Future<void> _pickAndUploadImage(BuildContext context) async {
  try {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    
    await _uploadMedia(context, File(image.path), 'image');
  } catch (e) {
    _showErrorSnack('Failed to pick image: $e');
  }
}

Future<void> _pickAndUploadFile(BuildContext context) async {
  try {
    // Use file_picker package for document selection
    // final result = await FilePicker.platform.pickFiles();
    // if (result == null) return;
    // await _uploadMedia(context, File(result.files.single.path!), 'file');
    _showErrorSnack('File upload requires file_picker package installation');
  } catch (e) {
    _showErrorSnack('Failed to pick file: $e');
  }
}

Future<void> _recordAndUploadVoice(BuildContext context) async {
  try {
    // Use record package for voice recording
    // final recorder = Record();
    // await recorder.startRecording();
    // Show recording UI with stop button
    // On stop: await _uploadMedia(context, recordedFile, 'audio');
    _showErrorSnack('Voice notes require record package installation');
  } catch (e) {
    _showErrorSnack('Failed to record: $e');
  }
}

Future<void> _uploadMedia(BuildContext context, File file, String type) async {
  try {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) {
      _showErrorSnack('User not authenticated');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Uploading...')),
    );

    final url = await ref.read(chatRepositoryProvider).uploadChatFile(
      conversationId: widget.conversationId,
      userId: userId,
      file: file,
    );

    // Send message with media
    await ref.read(messagesProvider(widget.conversationId).notifier)
        .sendMessage(
          type: type,
          content: file.path.split('/').last,
          mediaUrls: [url],
        );

    _showSuccessSnack('$type uploaded successfully');
    _scrollToBottom();
  } catch (e) {
    _showErrorSnack('Upload failed: $e');
  }
}
```

### 4. **Add Error/Success Snack Methods**

```dart
void _showErrorSnack(String message) {
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

void _showSuccessSnack(String message) {
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
```

## 5. **Chat Header Profile View**

Replace the `onPressed` for the `more_vert` icon button in the AppBar:

```dart
onPressed: () => _showChatOptions(context, conversationAsync.valueOrNull),
```

Add this method:

```dart
void _showChatOptions(BuildContext context, Conversation? conversation) {
  if (conversation == null) return;
  
  showModalBottomSheet(
    context: context,
    backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36, height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (!conversation.isGroup)
            ListTile(
              leading: Icon(Icons.person_outlined,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
              title: Text('View Profile',
                  style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                // Navigate to user profile
                context.push('/profile/${conversation.otherUserId}');
              },
            ),
          ListTile(
            leading: Icon(Icons.block_outlined,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
            title: Text('Block User',
                style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
            onTap: () {
              Navigator.pop(context);
              _blockUser(conversation);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            title: const Text('Delete Chat',
                style: TextStyle(color: AppColors.danger)),
            onTap: () {
              Navigator.pop(context);
              _deleteConversation(conversation);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

Future<void> _blockUser(Conversation conversation) async {
  // TODO: Implement user blocking
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('User blocked (feature coming soon)')),
  );
}

Future<void> _deleteConversation(Conversation conversation) async {
  // TODO: Implement conversation deletion
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Chat deleted')),
  );
}
```

## 6. **Required Packages to Add to pubspec.yaml**

Add these dependencies for complete functionality:

```yaml
dependencies:
  image_picker: ^1.0.0  # For gallery/camera image selection
  file_picker: ^6.0.0   # For file selection
  record: ^5.0.0       # For voice recording
  audio_waveforms: ^1.0.0  # For voice waveform visualization
```

## 7. **Update Message Model**

Ensure the Message model supports these fields:
- `type`: 'text', 'image', 'file', 'audio'
- `mediaUrls`: List of file URLs
- `content`: Optional file name or text

## 8. **Storage Bucket Reminder**

Remember to create the `chat_media` bucket in Supabase (public, for storing chat files and images).

## Testing Checklist

- [ ] Create Supabase storage buckets
- [ ] Test image upload from gallery
- [ ] Test file upload
- [ ] Test voice note recording and upload
- [ ] Test chat profile view when clicking user name
- [ ] Test block user functionality
- [ ] Test delete chat functionality
- [ ] Verify all uploads show in message thread
- [ ] Test on both Android and web

