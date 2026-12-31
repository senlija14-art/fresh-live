
import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class ProfileStats extends StatelessWidget {
  final int visitors;
  final int following;
  final int followers;
  final VoidCallback? onVisitorsTap;
  final VoidCallback? onFollowingTap;
  final VoidCallback? onFollowersTap;

  const ProfileStats({
    super.key,
    required this.visitors,
    required this.following,
    required this.followers,
    this.onVisitorsTap,
    this.onFollowingTap,
    this.onFollowersTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          _item('Visitors', visitors, onVisitorsTap),
          _divider(),
          _item('Following', following, onFollowingTap),
          _divider(),
          _item('Followers', followers, onFollowersTap),
        ],
      ),
    );
  }

  Widget _item(
    String label,
    int count,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: const TextStyle(
                color: AppColors.deepPurple,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return Container(
      height: 32,
      width: 1,
      color: AppColors.gold.withValues(alpha: 0.5),
    );
  }
}
