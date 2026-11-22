// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import 'profile_button.dart';
import 'notification_bell.dart';

class DashboardHeader extends StatelessWidget {
  final UserProfile user;
  final bool showHamburger;
  final ValueChanged<String>? onRoleChanged;

  const DashboardHeader({
    super.key,
    required this.user,
    this.showHamburger = false,
    this.onRoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          if (showHamburger) ...[
            IconButton(
              icon: const Icon(Icons.menu, size: 28),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            ),
            const SizedBox(width: 16),
          ],
          const Spacer(),
          const NotificationBell(),
          const SizedBox(width: 16),
          ProfileButton(
            user: user,
            onRoleChanged: onRoleChanged,
          ),
        ],
      ),
    );
  }
}
