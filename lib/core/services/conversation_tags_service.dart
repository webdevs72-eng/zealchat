import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

/// Service to manage custom conversation tags
class ConversationTagsService {
  static const String _tagsKey = 'conversation_tags';
  static const String _conversationTagsKey = 'conversation_tag_mappings';

  // Stream to notify when tags change for any conversation
  static final StreamController<String> _tagChangeController = StreamController<String>.broadcast();
  static Stream<String> get tagChanges => _tagChangeController.stream;

  /// Notify listeners that tags changed for a conversation
  static void _notifyTagChange(String conversationId) {
    _tagChangeController.add(conversationId);
  }

  /// Get all custom tags
  static Future<List<String>> getTags() async {
    final prefs = await SharedPreferences.getInstance();
    final tagsJson = prefs.getString(_tagsKey);
    if (tagsJson == null) return [];
    
    final List<dynamic> tagsList = json.decode(tagsJson);
    return tagsList.cast<String>();
  }

  /// Add a new custom tag
  static Future<void> addTag(String tag) async {
    final tags = await getTags();
    if (!tags.contains(tag)) {
      tags.add(tag);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tagsKey, json.encode(tags));
    }
  }

  /// Remove a custom tag
  static Future<void> removeTag(String tag) async {
    final tags = await getTags();
    tags.remove(tag);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tagsKey, json.encode(tags));
    
    // Remove tag from all conversations
    final mappings = await _getConversationTagMappings();
    mappings.forEach((convId, tagList) {
      tagList.remove(tag);
    });
    await _saveConversationTagMappings(mappings);
  }

  /// Rename a custom tag
  static Future<void> renameTag(String oldTag, String newTag) async {
    final tags = await getTags();
    final index = tags.indexOf(oldTag);
    if (index != -1) {
      tags[index] = newTag;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tagsKey, json.encode(tags));
    }
    
    // Update tag in all conversations
    final mappings = await _getConversationTagMappings();
    mappings.forEach((convId, tagList) {
      final tagIndex = tagList.indexOf(oldTag);
      if (tagIndex != -1) {
        tagList[tagIndex] = newTag;
      }
    });
    await _saveConversationTagMappings(mappings);
  }

  /// Get tags for a specific conversation
  static Future<List<String>> getConversationTags(String conversationId) async {
    final mappings = await _getConversationTagMappings();
    return mappings[conversationId] ?? [];
  }

  /// Add tag to a conversation
  static Future<void> addTagToConversation(String conversationId, String tag) async {
    final mappings = await _getConversationTagMappings();
    if (!mappings.containsKey(conversationId)) {
      mappings[conversationId] = [];
    }
    if (!mappings[conversationId]!.contains(tag)) {
      mappings[conversationId]!.add(tag);
      await _saveConversationTagMappings(mappings);
      _notifyTagChange(conversationId); // Notify listeners
    }
  }

  /// Remove tag from a conversation
  static Future<void> removeTagFromConversation(String conversationId, String tag) async {
    final mappings = await _getConversationTagMappings();
    if (mappings.containsKey(conversationId)) {
      mappings[conversationId]!.remove(tag);
      await _saveConversationTagMappings(mappings);
      _notifyTagChange(conversationId); // Notify listeners
    }
  }

  /// Get all conversations with a specific tag
  static Future<List<String>> getConversationsWithTag(String tag) async {
    final mappings = await _getConversationTagMappings();
    return mappings.entries
        .where((entry) => entry.value.contains(tag))
        .map((entry) => entry.key)
        .toList();
  }

  /// Private: Get conversation-tag mappings
  static Future<Map<String, List<String>>> _getConversationTagMappings() async {
    final prefs = await SharedPreferences.getInstance();
    final mappingsJson = prefs.getString(_conversationTagsKey);
    if (mappingsJson == null) return {};
    
    final Map<String, dynamic> decoded = json.decode(mappingsJson);
    return decoded.map((key, value) => MapEntry(
      key,
      (value as List<dynamic>).cast<String>(),
    ));
  }

  /// Private: Save conversation-tag mappings
  static Future<void> _saveConversationTagMappings(Map<String, List<String>> mappings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_conversationTagsKey, json.encode(mappings));
  }
}
