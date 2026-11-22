// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';

class CoordinatorNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final String category;
  bool isRead;

  CoordinatorNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.category,
    this.isRead = false,
  });
}

class CoordinatorNotificationsPage extends StatefulWidget {
  const CoordinatorNotificationsPage({super.key});

  @override
  State<CoordinatorNotificationsPage> createState() => _CoordinatorNotificationsPageState();
}

class _CoordinatorNotificationsPageState extends State<CoordinatorNotificationsPage> {
  String _selectedFilter = 'All';

  final List<CoordinatorNotificationItem> _notifications = [
    CoordinatorNotificationItem(
      id: 'CNOTIF-01',
      title: 'Unassigned Students Pending',
      message: '2 new Computer Science students (Daniel Kim, Jessica Taylor) require mentor allocation.',
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      category: 'Student Assignment',
      isRead: false,
    ),
    CoordinatorNotificationItem(
      id: 'CNOTIF-02',
      title: 'Mentor Capacity Limit Reached',
      message: 'Prof. Grace Hopper has reached maximum capacity (10/10 students).',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      category: 'Mentor Capacity',
      isRead: false,
    ),
    CoordinatorNotificationItem(
      id: 'CNOTIF-03',
      title: 'Student Performance Alert',
      message: 'Marcus Johnson (STU-2023-118) GPA drop flagged for coordinator review.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      category: 'Academic Progress',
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
      const SnackBar(content: Text('All department notifications marked as read.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final readCount = _notifications.where((n) => n.isRead).length;

    final filtered = _notifications.where((n) {
      if (_selectedFilter == 'Unread') return !n.isRead;
      if (_selectedFilter == 'Read') return n.isRead;
      return true;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Department Notifications', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Stay updated on Computer Science department mentoring alerts.', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _markAllAsRead,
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
          Row(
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
          const SizedBox(height: 24),

          // List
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
                      child: const Icon(Icons.notifications_active_outlined, color: AppColors.textPrimary, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: TextStyle(fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 6),
                          Text(item.message, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${item.category} • ${item.timestamp.hour}:${item.timestamp.minute == 0 ? '00' : item.timestamp.minute}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              TextButton(
                                onPressed: () {
                                  setState(() => item.isRead = !item.isRead);
                                },
                                child: Text(item.isRead ? 'Mark as Unread' : 'Mark as Read', style: const TextStyle(fontSize: 12)),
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
}
