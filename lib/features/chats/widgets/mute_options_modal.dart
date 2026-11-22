import 'package:flutter/material.dart';
import '../../../core/constants/app_theme.dart';

/// Modal bottom sheet for selecting mute duration
class MuteOptionsModal extends StatelessWidget {
  final bool isCurrentlyMuted;
  final DateTime? mutedUntil;
  final Function(Duration? duration) onMuteSelected;

  const MuteOptionsModal({
    super.key,
    required this.isCurrentlyMuted,
    this.mutedUntil,
    required this.onMuteSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  isCurrentlyMuted ? Icons.notifications_off : Icons.notifications,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mute Notifications',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (isCurrentlyMuted && mutedUntil != null)
                        Text(
                          'Muted until ${_formatMutedUntil(mutedUntil!)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey,
                              ),
                        )
                      else if (isCurrentlyMuted)
                        Text(
                          'Muted forever',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey,
                              ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Mute options
          if (!isCurrentlyMuted) ...[
            _buildMuteOption(
              context: context,
              icon: Icons.schedule,
              title: 'For 1 hour',
              onTap: () {
                Navigator.pop(context);
                onMuteSelected(const Duration(hours: 1));
              },
            ),
            _buildMuteOption(
              context: context,
              icon: Icons.access_time,
              title: 'For 8 hours',
              onTap: () {
                Navigator.pop(context);
                onMuteSelected(const Duration(hours: 8));
              },
            ),
            _buildMuteOption(
              context: context,
              icon: Icons.calendar_today,
              title: 'For 1 week',
              onTap: () {
                Navigator.pop(context);
                onMuteSelected(const Duration(days: 7));
              },
            ),
            _buildMuteOption(
              context: context,
              icon: Icons.notifications_off,
              title: 'Until I turn it back on',
              subtitle: 'Mute forever',
              onTap: () {
                Navigator.pop(context);
                onMuteSelected(null); // null = forever
              },
            ),
          ] else ...[
            _buildMuteOption(
              context: context,
              icon: Icons.notifications_active,
              title: 'Unmute',
              subtitle: 'Turn notifications back on',
              iconColor: AppColors.primary,
              onTap: () {
                Navigator.pop(context);
                onMuteSelected(Duration.zero); // zero = unmute
              },
            ),
          ],
          
          // Cancel button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuteOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: iconColor ?? Colors.grey,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            )
          : null,
      onTap: onTap,
    );
  }

  String _formatMutedUntil(DateTime mutedUntil) {
    final now = DateTime.now();
    final difference = mutedUntil.difference(now);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours';
    } else if (difference.inDays == 1) {
      return 'tomorrow';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days';
    } else {
      return '${mutedUntil.day}/${mutedUntil.month}/${mutedUntil.year}';
    }
  }
}

/// Helper function to show mute options modal
Future<void> showMuteOptionsModal({
  required BuildContext context,
  required bool isCurrentlyMuted,
  DateTime? mutedUntil,
  required Function(Duration? duration) onMuteSelected,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => MuteOptionsModal(
      isCurrentlyMuted: isCurrentlyMuted,
      mutedUntil: mutedUntil,
      onMuteSelected: onMuteSelected,
    ),
  );
}
