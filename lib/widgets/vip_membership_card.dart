
import 'package:flutter/material.dart';
import '../core/app_theme.dart';

enum MembershipType { vip, svip }

class VipMembershipCard extends StatelessWidget {
  final MembershipType type;
  final bool isActive;
  final DateTime? expiresAt;
  final VoidCallback? onTap;

  const VipMembershipCard({
    super.key,
    required this.type,
    required this.isActive,
    this.expiresAt,
    this.onTap,
  });

  bool get _isVip => type == MembershipType.vip;

  @override
  Widget build(BuildContext context) {
    final colors = _isVip
        ? const [Color(0xFF9B6A20), Color(0xFFFFD66B)]
        : const [Color(0xFF54216F), Color(0xFFC18BE5)];

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: colors.first.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isVip ? 'VIP' : 'SVIP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                isActive ? 'ACTIVE MEMBER' : 'NOT ACTIVE',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                isActive && expiresAt != null
                    ? 'Expires: ${expiresAt!.day}/${expiresAt!.month}/${expiresAt!.year}'
                    : isActive
                        ? 'Membership active'
                        : 'Tap to explore',
                maxLines: 2,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
