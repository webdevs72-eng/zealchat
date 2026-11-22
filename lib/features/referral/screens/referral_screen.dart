import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_theme.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../profile/providers/profile_providers.dart';
import '../../authentication/models/user_profile.dart';

// ── Referral Stats Provider ────────────────────────────────────────────────

class ReferralStats {
  final int total;
  final int completed;
  final int pending;
  const ReferralStats({
    required this.total,
    required this.completed,
    required this.pending,
  });
}

final referralStatsProvider = FutureProvider<ReferralStats>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return const ReferralStats(total: 0, completed: 0, pending: 0);
  }
  
  final snapshot = await FirebaseFirestore.instance
      .collection('referrals')
      .where('referrer_id', isEqualTo: user.uid)
      .get();
  
  final rows = snapshot.docs.map((doc) => doc.data()).toList();

  return ReferralStats(
    total: rows.length,
    completed: rows.where((r) => r['status'] == 'completed').length,
    pending: rows.where((r) => r['status'] == 'pending').length,
  );
});

// ── Screen ─────────────────────────────────────────────────────────────────

class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final statsAsync = ref.watch(referralStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Referral Program'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(referralStatsProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero banner
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.primaryColor.withBlue(180),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                children: [
                  Icon(Icons.card_giftcard,
                      color: Colors.white, size: 56),
                  SizedBox(height: 12),
                  Text(
                    'Invite Friends, Earn Rewards!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Get marketplace coupons when your friends make their first purchase.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Stats
            statsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const SizedBox.shrink(),
              data: (stats) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _StatItem(
                      icon: Icons.people_outline,
                      color: Colors.orange,
                      value: stats.total.toString(),
                      label: 'Invited',
                    ),
                    const SizedBox(width: 12),
                    _StatItem(
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                      value: stats.completed.toString(),
                      label: 'Completed',
                    ),
                    const SizedBox(width: 12),
                    _StatItem(
                      icon: Icons.hourglass_empty,
                      color: Colors.blue,
                      value: stats.pending.toString(),
                      label: 'Pending',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your Referral Code',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            profileAsync.when(
              loading: () => Container(
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => Container(
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: Text('Error loading code')),
              ),
              data: (profile) {
                final code = _generateCode(profile, user?.uid);
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          code,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: code));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Referral code copied!'),
                                backgroundColor: Colors.green,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_outlined,
                            color: AppTheme.primaryColor),
                        tooltip: 'Copy code',
                      ),
                      IconButton(
                        onPressed: () => _showShareSheet(context, code),
                        icon: const Icon(Icons.share_outlined,
                            color: AppTheme.primaryColor),
                        tooltip: 'Share',
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final code =
                      _generateCode(profileAsync.valueOrNull, user?.uid);
                  _showShareSheet(context, code);
                },
                icon: const Icon(Icons.share),
                label: const Text('Share Referral Link'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'How it works',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildStep(1, 'Share Your Code',
                'Share your referral code or link with friends and family.',
                Icons.send_outlined, Colors.blue),
            _buildStep(2, 'They Sign Up',
                'Your friends sign up using your referral code during registration.',
                Icons.person_add_outlined, Colors.purple),
            _buildStep(3, 'They Make Purchase',
                'When they complete their first order on ZealChat.',
                Icons.shopping_bag_outlined, Colors.green),
            _buildStep(4, 'You Earn Rewards',
                'Both you and your friend get marketplace coupons.',
                Icons.card_giftcard, Colors.orange),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _generateCode(UserProfile? profile, String? userId) {
    if (profile != null && profile.username.isNotEmpty) {
      return 'ZEAL${profile.username.toUpperCase().padRight(6, '0').substring(0, 6)}';
    }
    if (userId != null) {
      return 'ZEAL${userId.substring(0, 6).toUpperCase()}';
    }
    return 'ZEALCHAT';
  }

  Widget _buildStep(int step, String title, String description,
      IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Step $step',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                      color: Colors.grey[600], fontSize: 13, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showShareSheet(BuildContext context, String code) {
    final shareLink = 'https://zealchat.app/ref?code=$code';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Invite Friends to ZealChat',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Use code $code',
                style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            const SizedBox(height: 20),
            Text(shareLink,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _shareOption('WhatsApp', Icons.chat, Colors.green, () {}),
                _shareOption(
                    'SMS', Icons.sms_outlined, Colors.blue, () {}),
                _shareOption('Email', Icons.email_outlined,
                    Colors.orange, () {}),
                _shareOption('Copy Link', Icons.link, Colors.grey,
                    () async {
                  await Clipboard.setData(
                      ClipboardData(text: shareLink));
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Link copied to clipboard'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _shareOption(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ── Stat Item Widget ───────────────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      ),
    );
  }
}
