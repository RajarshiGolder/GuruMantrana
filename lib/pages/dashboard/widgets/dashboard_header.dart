// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/constants/app_colors.dart';
import '../models/user_profile.dart';
import 'profile_button.dart';
import 'notification_bell.dart';

class DashboardHeader extends StatelessWidget {
  final UserProfile user;
  final bool showHamburger;
  final VoidCallback? onProfileTap;
  final String? title;
  final String? subtitle;

  const DashboardHeader({
    super.key,
    required this.user,
    this.showHamburger = false,
    this.onProfileTap,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: showHamburger ? 8 : 24, vertical: showHamburger ? 8 : 16),
      child: Row(
        children: [
          if (showHamburger) ...[
            IconButton(
              icon: const Icon(Icons.menu, size: 26),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            ),
            // The menu (with the logo) is closed on phones.
            const AppLogo(size: 34),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title!,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            )
          else
            const Spacer(),
          const NotificationBell(),
          SizedBox(width: showHamburger ? 4 : 16),
          ProfileButton(
            user: user,
            onTap: onProfileTap,
            // Phones (where the menu button shows): avatar only.
            compact: showHamburger,
          ),
        ],
      ),
    );
  }
}
