// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/university_admin_service.dart';
import '../../../core/auth/rbac_models.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/services/notification_service.dart';
import '../shared/summary_stat_card.dart';
import '../shared/scope_dialog.dart';
import '../widgets/notification_bell.dart';
import '../shared/list_preset.dart';

class OverviewStatistics extends StatelessWidget {
  const OverviewStatistics({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 1;
        if (constraints.maxWidth >= 1024) {
          crossAxisCount = 4;
        } else if (constraints.maxWidth >= 600) {
          crossAxisCount = 2;
        }

        return StreamBuilder<QuerySnapshot>(
          stream: UniversityAdminService().streamDepartments(),
          builder: (context, deptSnapshot) {
            int deptCount = deptSnapshot.hasData ? deptSnapshot.data!.docs.length : 0;

            return StreamBuilder<QuerySnapshot>(
              stream: UniversityAdminService().streamCustomRoles(),
              builder: (context, roleSnapshot) {
                // Built-in roles a university uses (admin and staff positions) plus its custom positions.
                final builtIn = RbacService.systemRoles.where((r) => r.tier == RoleTier.admin || r.tier == RoleTier.staff).length;
                int roleCount = builtIn + (roleSnapshot.data?.docs.length ?? 0);

                return StreamBuilder<QuerySnapshot>(
                  stream: UniversityAdminService().streamAdminPanelMembers(),
                  builder: (context, adminSnapshot) {
                    int adminCount = adminSnapshot.hasData ? adminSnapshot.data!.docs.where((d) => (d.data() as Map)['roleTier'] != UniversityAdminService.revokedTier).length : 0;

                    return StreamBuilder<List<AppNotification>>(
                      stream: NotificationService().streamMine(),
                      builder: (context, notifSnapshot) {
                        final alertCount = (notifSnapshot.data ?? const []).where((n) => n.isUnread).length;

                        return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                          children: [
                            SummaryStatCard(title: 'Active Departments', value: SummaryStatCard.of(deptSnapshot, '$deptCount'), icon: Icons.business_outlined, onTap: () => showScopeDialog(context)),
                            SummaryStatCard(title: 'Roles & Positions', value: SummaryStatCard.of(roleSnapshot, '$roleCount'), icon: Icons.security_outlined, onTap: DashboardNav.tap(const ['Positions & Roles']) ?? () => showScopeDialog(context)),
                            SummaryStatCard(title: 'Admin Panel Members', value: SummaryStatCard.of(adminSnapshot, '$adminCount'), icon: Icons.admin_panel_settings_outlined, onTap: DashboardNav.tap(const ['Manage Admins'])),
                            SummaryStatCard(title: 'Unread Notifications', value: SummaryStatCard.of(notifSnapshot, '$alertCount'), icon: Icons.notifications_active_outlined, onTap: () => showNotificationPanel(context)),
                          ],
                        );
                      }
                    );
                  }
                );
              }
            );
          }
        );
      },
    );
  }
}
