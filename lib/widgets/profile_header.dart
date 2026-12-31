
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../screens/profile/level_badge.dart';

class ProfileHeader extends StatelessWidget {
  final String displayName;
  final String publicId;
  final int level;
  final String? photoUrl;
  final String? coverPhotoUrl;
  final VoidCallback? onPhotoTap;
  final VoidCallback? onEditTap;

  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.publicId,
    required this.level,
    this.photoUrl,
    this.coverPhotoUrl,
    this.onPhotoTap,
    this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 155,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [
                    AppColors.deepPurple,
                    AppColors.purple,
                    AppColors.brightPurple,
                  ],
                ),
                image: coverPhotoUrl != null &&
                        coverPhotoUrl!.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(coverPhotoUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
            ),
            Positioned(
              bottom: -43,
              child: GestureDetector(
                onTap: onPhotoTap,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold,
                    border: Border.all(
                      color: AppColors.lightGold,
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 43,
                    backgroundColor: AppColors.surface,
                    backgroundImage: photoUrl != null &&
                            photoUrl!.isNotEmpty
                        ? NetworkImage(photoUrl!)
                        : null,
                    child: photoUrl == null ||
                            photoUrl!.isEmpty
                        ? const Icon(
                            Icons.person,
                            size: 42,
                            color: AppColors.purple,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 50),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepPurple,
                ),
              ),
            ),
            IconButton(
              onPressed: onEditTap,
              icon: const Icon(
                Icons.edit_rounded,
                color: AppColors.purple,
                size: 18,
              ),
            ),
          ],
        ),
        Text(
          'ID: $publicId',
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        LevelBadge(level: level),
      ],
    );
  }
}
