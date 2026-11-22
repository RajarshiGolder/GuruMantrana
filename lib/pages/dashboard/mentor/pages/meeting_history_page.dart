// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/mentor_demo_data.dart';
import '../models/meeting_model.dart';

class MeetingHistoryPage extends StatefulWidget {
  const MeetingHistoryPage({super.key});

  @override
  State<MeetingHistoryPage> createState() => _MeetingHistoryPageState();
}

class _MeetingHistoryPageState extends State<MeetingHistoryPage> {
  String _searchQuery = '';
  String? _selectedMode;

  @override
  Widget build(BuildContext context) {
    final completedMeetings = MentorDemoData.meetings.where((m) => m.status == 'Completed').toList();

    final filtered = completedMeetings.where((m) {
      final matchesSearch = _searchQuery.isEmpty ||
          m.studentName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.studentId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesMode = _selectedMode == null || m.mode == _selectedMode;
      return matchesSearch && matchesMode;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Meeting History', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Review your previous mentoring meetings and recorded outcomes.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Search & Filter
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by student or title...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedMode,
                  decoration: InputDecoration(
                    hintText: 'Meeting Mode',
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: ['All Modes', 'Face-to-Face', 'Online'].map((m) {
                    return DropdownMenuItem(value: m == 'All Modes' ? null : m, child: Text(m, style: const TextStyle(fontSize: 14)));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedMode = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // History List
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.history, size: 40, color: AppColors.textSecondary),
                    SizedBox(height: 12),
                    Text('No previous meeting records found.', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final mtg = filtered[index];
                return _HistoryCard(meeting: mtg);
              },
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final MeetingModel meeting;

  const _HistoryCard({required this.meeting});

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
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Completed',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Student: ${meeting.studentName} (${meeting.studentId})', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text('Date: ${meeting.dateTime.day}/${meeting.dateTime.month}/${meeting.dateTime.year} • ${meeting.mode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          if (meeting.summary != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Meeting Summary:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(meeting.summary!, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                  if (meeting.followUpNotes != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.flag_outlined, size: 14, color: Colors.amber),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Follow-up: ${meeting.followUpNotes}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
