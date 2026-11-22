// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';

class MentorNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final String category;
  bool isRead;

  MentorNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.category,
    this.isRead = false,
  });
}

class MentorNotificationsPage extends StatefulWidget {
  const MentorNotificationsPage({super.key});

  @override
  State<MentorNotificationsPage> createState() => _MentorNotificationsPageState();
}

class _MentorNotificationsPageState extends State<MentorNotificationsPage> {
  String _selectedFilter = 'All';
  String _selectedCategory = 'All Categories';

  final List<MentorNotificationItem> _notifications = [
    MentorNotificationItem(
      id: 'NOTIF-01',
      title: 'New Counselling Request Submitted',
      message: 'Marcus Johnson (STU-2023-118) submitted a high-priority counselling request: "Workload Stress & Exam Guidance".',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      category: 'Counselling Requests',
      isRead: false,
    ),
    MentorNotificationItem(
      id: 'NOTIF-02',
      title: 'Upcoming Meeting Reminder',
      message: 'Reminder: "Mid-Semester Performance Review" with Emily Chen in 3 hours at Faculty Block B, Room 304.',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      category: 'Meeting Reminders',
      isRead: false,
    ),
    MentorNotificationItem(
      id: 'NOTIF-03',
      title: 'Student Progress Alert',
      message: 'Academic Alert: Marcus Johnson\'s GPA dropped below 2.50 threshold. Review required.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      category: 'Student Progress Alerts',
      isRead: true,
    ),
    MentorNotificationItem(
      id: 'NOTIF-04',
      title: 'Follow-up Reminder',
      message: 'Follow-up due: Send signed recommendation letter for Alex Vance.',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      category: 'Follow-up Reminders',
      isRead: true,
    ),
  ];

  void _markAllAsRead() {
    setState(() {
      for (var item in _notifications) {
        item.isRead = true;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked as read.')),
    );
  }

  void _toggleReadStatus(MentorNotificationItem item) {
    setState(() {
      item.isRead = !item.isRead;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final readCount = _notifications.where((n) => n.isRead).length;

    final filtered = _notifications.where((n) {
      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'Unread' && !n.isRead) ||
          (_selectedFilter == 'Read' && n.isRead);

      final matchesCategory = _selectedCategory == 'All Categories' || n.category == _selectedCategory;

      return matchesFilter && matchesCategory;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Mark All Read
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Notifications', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Stay updated on your mentoring activities and student-related events.', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _notifications.isEmpty ? null : _markAllAsRead,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                icon: const Icon(Icons.done_all, size: 18),
                label: const Text('Mark All as Read', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Summary Stats
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 3 : (constraints.maxWidth >= 600 ? 3 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 2.0,
                children: [
                  SummaryStatCard(title: 'Total Notifications', value: '${_notifications.length}', icon: Icons.notifications_outlined),
                  SummaryStatCard(title: 'Unread', value: '$unreadCount', icon: Icons.mark_email_unread_outlined),
                  SummaryStatCard(title: 'Read', value: '$readCount', icon: Icons.drafts_outlined),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Filters
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: ['All', 'Unread', 'Read'].map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedFilter = filter),
                      selectedColor: AppColors.accent,
                      backgroundColor: AppColors.inputBackground,
                      labelStyle: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedCategory,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: [
                    'All Categories',
                    'Counselling Requests',
                    'Meeting Reminders',
                    'Student Progress Alerts',
                    'Follow-up Reminders',
                    'System Updates',
                  ].map((cat) {
                    return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13)));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategory = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Notification List
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.notifications_off_outlined, size: 40, color: AppColors.textSecondary),
                    SizedBox(height: 12),
                    Text('No notifications match your selected filter.', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = filtered[index];
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: item.isRead ? AppColors.inputBackground : AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: item.isRead ? AppColors.containerBorder : AppColors.accent, width: item.isRead ? 1.0 : 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: item.isRead ? AppColors.border.withValues(alpha: 0.3) : AppColors.accent.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getCategoryIcon(item.category),
                          color: AppColors.textPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: TextStyle(
                                      fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700,
                                      fontSize: 15,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.inputBackground,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    item.category,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.message,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.3),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatTimeAgo(item.timestamp),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                TextButton.icon(
                                  onPressed: () => _toggleReadStatus(item),
                                  icon: Icon(
                                    item.isRead ? Icons.mark_email_unread_outlined : Icons.mark_email_read_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    item.isRead ? 'Mark as Unread' : 'Mark as Read',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Counselling Requests':
        return Icons.question_answer_outlined;
      case 'Meeting Reminders':
        return Icons.event_outlined;
      case 'Student Progress Alerts':
        return Icons.warning_amber_rounded;
      case 'Follow-up Reminders':
        return Icons.flag_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inHours < 1) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    return '${diff.inDays} days ago';
  }
}
