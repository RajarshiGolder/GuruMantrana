// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/user_profile.dart';

/// The signed-in user's badge in the top bar. [compact] (phones) shows only
/// the avatar, so the bar never overflows; long names are cut with "…".
class ProfileButton extends StatelessWidget {
  final UserProfile user;
  final VoidCallback? onTap;
  final bool compact;

  const ProfileButton({
    super.key,
    required this.user,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.accent,
      backgroundImage: user.profileImageUrl != null ? NetworkImage(user.profileImageUrl!) : null,
      child: user.profileImageUrl == null
          ? Text(
              user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            )
          : null,
    );
    if (compact) {
      return Tooltip(
        message: '${user.fullName} • ${user.role}',
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Padding(padding: const EdgeInsets.all(4), child: avatar),
        ),
      );
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 240),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  Text(
                    user.role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
