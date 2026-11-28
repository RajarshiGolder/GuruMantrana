// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/notification_service.dart';

/// The bell in the header: shows the signed-in user's unread count and opens
/// their notifications. Opening one marks it read.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _stream = NotificationService().streamMine();

  void _open(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogContext, animation, secondaryAnimation) => Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 72, right: 24, left: 16),
          child: const Material(color: Colors.transparent, child: _NotificationPanel()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _stream,
      builder: (context, snapshot) {
        final unread = (snapshot.data ?? const []).where((n) => n.isUnread).length;
        return IconButton(
          tooltip: unread == 0 ? 'Notifications' : '$unread unread notification${unread == 1 ? '' : 's'}',
          onPressed: () => _open(context),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary),
              if (unread > 0)
                Positioned(
                  right: -6,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationPanel extends StatefulWidget {
  const _NotificationPanel();

  @override
  State<_NotificationPanel> createState() => _NotificationPanelState();
}

class _NotificationPanelState extends State<_NotificationPanel> {
  // Its own subscription: a second listener on the bell's stream would not
  // receive the snapshot the bell already got.
  final _stream = NotificationService().streamMine();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      constraints: const BoxConstraints(maxHeight: 480),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: StreamBuilder<List<AppNotification>>(
        stream: _stream,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <AppNotification>[];
          final unread = items.where((n) => n.isUnread).length;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Notifications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    ),
                    if (unread > 0)
                      TextButton(
                        onPressed: () => NotificationService().markAllRead(),
                        child: const Text('Mark all read', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              if (snapshot.hasError)
                Padding(padding: const EdgeInsets.all(16), child: Text('Could not load notifications: ${snapshot.error}', style: const TextStyle(color: Colors.red)))
              else if (!snapshot.hasData)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text("You're all caught up.", style: TextStyle(color: AppColors.textSecondary))),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, i) => _NotificationTile(item: items[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification item;
  const _NotificationTile({required this.item});

  IconData get _icon => switch (item.type) {
        NotificationType.counselling => Icons.question_answer_outlined,
        NotificationType.meeting => Icons.event_outlined,
        NotificationType.assignment => Icons.assignment_ind_outlined,
        NotificationType.section => Icons.menu_book_outlined,
        NotificationType.grade => Icons.grade_outlined,
        _ => Icons.notifications_none_rounded,
      };

  String get _time {
    final diff = DateTime.now().difference(item.createdAt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} h ago';
    final d = item.createdAt;
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.isUnread ? () => NotificationService().markRead(item.id) : null,
      child: Container(
        color: item.isUnread ? AppColors.accent.withValues(alpha: 0.08) : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, size: 20, color: AppColors.textPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: TextStyle(fontSize: 13, fontWeight: item.isUnread ? FontWeight.w700 : FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(item.message, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3)),
                  const SizedBox(height: 4),
                  Text(_time, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (item.isUnread)
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 8),
                child: CircleAvatar(radius: 4, backgroundColor: AppColors.accent),
              ),
          ],
        ),
      ),
    );
  }
}
