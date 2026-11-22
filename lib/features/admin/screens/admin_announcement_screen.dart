import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminAnnouncementScreen extends ConsumerStatefulWidget {
  const AdminAnnouncementScreen({super.key});

  @override
  ConsumerState<AdminAnnouncementScreen> createState() =>
      _AdminAnnouncementScreenState();
}

class _AdminAnnouncementScreenState
    extends ConsumerState<AdminAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  AnnouncementRecipient _selectedRecipient = AnnouncementRecipient.allUsers;
  bool _isPinned = false;
  bool _isScheduled = false;
  DateTime? _scheduleTime;
  AnnouncementRepeatInterval _repeatInterval = AnnouncementRepeatInterval.once;
  
  File? _selectedImage;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedImage == null) return null;

    setState(() => _isUploading = true);

    try {
      final fileName = 'announcements/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      
      await ref.putFile(_selectedImage!);
      final url = await ref.getDownloadURL();
      
      setState(() {
        _uploadedImageUrl = url;
        _isUploading = false;
      });
      
      return url;
    } catch (e) {
      setState(() => _isUploading = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _scheduleTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _sendAnnouncement() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isScheduled && _scheduleTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a schedule time'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      // Upload image if selected
      String? imageUrl = _uploadedImageUrl;
      if (_selectedImage != null && imageUrl == null) {
        imageUrl = await _uploadImage();
      }

      // Send announcement
      final repository = ref.read(adminRepositoryProvider);
      final result = await repository.sendAnnouncement(
        title: _titleController.text.trim(),
        message: _messageController.text.trim(),
        imageUrl: imageUrl,
        recipients: _selectedRecipient,
        isPinned: _isPinned,
        scheduleTime: _isScheduled ? _scheduleTime : null,
        repeatInterval: _isScheduled ? _repeatInterval : AnnouncementRepeatInterval.once,
      );

      setState(() => _isSending = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['status'] == 'scheduled'
                  ? 'Announcement scheduled successfully!'
                  : 'Announcement sent successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // Clear form
        _titleController.clear();
        _messageController.clear();
        setState(() {
          _selectedImage = null;
          _uploadedImageUrl = null;
          _isPinned = false;
          _isScheduled = false;
          _scheduleTime = null;
          _repeatInterval = AnnouncementRepeatInterval.once;
        });

        // Navigate back or to announcements list
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _isSending = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send announcement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Announcement'),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title Input
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Enter announcement title',
                prefixIcon: Icon(Icons.title),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
              maxLength: 100,
            ),
            const SizedBox(height: 16),

            // Message Input
            TextFormField(
              controller: _messageController,
              decoration: const InputDecoration(
                labelText: 'Message',
                hintText: 'Enter announcement message',
                prefixIcon: Icon(Icons.message),
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a message';
                }
                return null;
              },
              maxLength: 500,
            ),
            const SizedBox(height: 16),

            // Image Picker
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.image, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Image (Optional)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (_selectedImage == null)
                          TextButton.icon(
                            onPressed: _isUploading ? null : _pickImage,
                            icon: const Icon(Icons.add_photo_alternate),
                            label: const Text('Add Image'),
                          ),
                      ],
                    ),
                    if (_selectedImage != null) ...[
                      const SizedBox(height: 12),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              _selectedImage!,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              onPressed: () {
                                setState(() {
                                  _selectedImage = null;
                                  _uploadedImageUrl = null;
                                });
                              },
                              icon: const Icon(Icons.close),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_isUploading)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Recipients Dropdown
            DropdownButtonFormField<AnnouncementRecipient>(
              value: _selectedRecipient,
              decoration: const InputDecoration(
                labelText: 'Recipients',
                prefixIcon: Icon(Icons.people),
                border: OutlineInputBorder(),
              ),
              items: AnnouncementRecipient.values.map((recipient) {
                return DropdownMenuItem(
                  value: recipient,
                  child: Text(recipient.displayName),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedRecipient = value);
                }
              },
            ),
            const SizedBox(height: 16),

            // Pin to Shops Tab
            SwitchListTile(
              title: const Text('Pin to Shops Tab'),
              subtitle: const Text('Show as banner on the shops screen'),
              value: _isPinned,
              onChanged: (value) {
                setState(() => _isPinned = value);
              },
              secondary: const Icon(Icons.push_pin),
            ),
            const Divider(),

            // Schedule Options
            SwitchListTile(
              title: const Text('Schedule Delivery'),
              subtitle: Text(
                _isScheduled && _scheduleTime != null
                    ? 'Scheduled for: ${_scheduleTime!.day}/${_scheduleTime!.month}/${_scheduleTime!.year} ${_scheduleTime!.hour}:${_scheduleTime!.minute.toString().padLeft(2, '0')}'
                    : 'Send immediately',
              ),
              value: _isScheduled,
              onChanged: (value) {
                setState(() => _isScheduled = value);
              },
              secondary: const Icon(Icons.schedule),
            ),

            if (_isScheduled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _selectDateTime,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        _scheduleTime == null
                            ? 'Select Date & Time'
                            : 'Change Date & Time',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Repeat Interval
                    DropdownButtonFormField<AnnouncementRepeatInterval>(
                      value: _repeatInterval,
                      decoration: const InputDecoration(
                        labelText: 'Repeat Interval',
                        prefixIcon: Icon(Icons.repeat),
                        border: OutlineInputBorder(),
                      ),
                      items: AnnouncementRepeatInterval.values.map((interval) {
                        return DropdownMenuItem(
                          value: interval,
                          child: Text(interval.displayName),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _repeatInterval = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Send Button
            FilledButton.icon(
              onPressed: _isSending || _isUploading ? null : _sendAnnouncement,
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Icon(_isScheduled ? Icons.schedule_send : Icons.send),
              label: Text(
                _isSending
                    ? 'Sending...'
                    : _isScheduled
                        ? 'Schedule Announcement'
                        : 'Send Announcement',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
              ),
            ),

            const SizedBox(height: 16),

            // View Announcements Button
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pushNamed('/admin/announcements/list');
              },
              icon: const Icon(Icons.list),
              label: const Text('View All Announcements'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
