// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../dashboard/shared/summary_stat_card.dart';
import '../data/student_portal_demo_data.dart';
import '../models/student_portal_models.dart';

class MyMeetingsPage extends StatefulWidget {
  const MyMeetingsPage({super.key});

  @override
  State<MyMeetingsPage> createState() => _MyMeetingsPageState();
}

class _MyMeetingsPageState extends State<MyMeetingsPage> {
  bool _isCalendarView = false;

  @override
  Widget build(BuildContext context) {
    final upcoming = StudentPortalDemoData.meetings.where((m) => m.status == 'Scheduled').toList();
    final completed = StudentPortalDemoData.meetings.where((m) => m.status == 'Completed').toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Meetings', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Review your upcoming mentoring schedule and previous meeting summaries.', style: Theme.of(context).textTheme.bodyMedium),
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
                  SummaryStatCard(title: 'Upcoming Meetings', value: '${upcoming.length}', icon: Icons.event_outlined),
                  SummaryStatCard(title: 'Completed Meetings', value: '${completed.length}', icon: Icons.event_available_outlined),
                  const SummaryStatCard(title: 'Cancelled Meetings', value: '0', icon: Icons.event_busy_outlined),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // View Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_isCalendarView ? 'Calendar View' : 'Upcoming Meetings', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              Row(
                children: [
                  ChoiceChip(
                    label: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.format_list_bulleted, size: 16),
                        SizedBox(width: 6),
                        Text('List View'),
                      ],
                    ),
                    selected: !_isCalendarView,
                    onSelected: (val) {
                      if (val) setState(() => _isCalendarView = false);
                    },
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.inputBackground,
                    labelStyle: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: !_isCalendarView ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_month_outlined, size: 16),
                        SizedBox(width: 6),
                        Text('Calendar View'),
                      ],
                    ),
                    selected: _isCalendarView,
                    onSelected: (val) {
                      if (val) setState(() => _isCalendarView = true);
                    },
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.inputBackground,
                    labelStyle: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: _isCalendarView ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isCalendarView)
            _buildCalendarView(upcoming)
          else ...[
            if (upcoming.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No upcoming meetings scheduled.', style: TextStyle(color: AppColors.textSecondary)),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: upcoming.length,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final mtg = upcoming[index];
                  return _StudentMeetingCard(meeting: mtg);
                },
              ),
            const SizedBox(height: 32),

            // Completed Meetings
            const Text('Completed Meetings & Summaries', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: completed.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final mtg = completed[index];
                return _StudentMeetingCard(meeting: mtg, isCompleted: true);
              },
            ),
          ],
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildCalendarView(List<StudentPortalMeeting> meetings) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstDayWeekday = DateTime(now.year, now.month, 1).weekday;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('November ${now.year}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const Row(
                children: [
                  Icon(Icons.chevron_left, color: AppColors.textSecondary),
                  SizedBox(width: 12),
                  Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) {
              return Expanded(
                child: Center(child: Text(day, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary))),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: daysInMonth + (firstDayWeekday - 1),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 50,
            ),
            itemBuilder: (context, index) {
              if (index < firstDayWeekday - 1) return const SizedBox.shrink();
              final dayNumber = index - (firstDayWeekday - 2);
              final isToday = dayNumber == now.day;
              final hasMeeting = meetings.any((m) => m.dateTime.day == dayNumber);

              return Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isToday ? AppColors.accent.withValues(alpha: 0.3) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isToday ? Border.all(color: AppColors.accent, width: 1.5) : null,
                ),
                child: Stack(
                  children: [
                    Center(child: Text('$dayNumber', style: TextStyle(fontSize: 13, fontWeight: isToday ? FontWeight.w700 : FontWeight.w500))),
                    if (hasMeeting)
                      Positioned(
                        bottom: 6,
                        right: 0,
                        left: 0,
                        child: Center(
                          child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.textPrimary, shape: BoxShape.circle)),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StudentMeetingCard extends StatelessWidget {
  final StudentPortalMeeting meeting;
  final bool isCompleted;

  const _StudentMeetingCard({
    required this.meeting,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(meeting.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted ? Colors.green.shade50 : AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  meeting.status,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isCompleted ? Colors.green.shade900 : AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Mentor: ${meeting.mentorName}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('${meeting.dateTime.day}/${meeting.dateTime.month}/${meeting.dateTime.year} at ${meeting.dateTime.hour}:${meeting.dateTime.minute == 0 ? '00' : meeting.dateTime.minute} (${meeting.duration})', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(width: 16),
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(meeting.locationOrLink, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
          if (meeting.agenda.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Agenda: ${meeting.agenda}', style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
          ],
          if (isCompleted && meeting.summary != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Summary & Shared Outcome: ${meeting.summary}', style: const TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}
