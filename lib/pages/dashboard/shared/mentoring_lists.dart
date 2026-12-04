// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/models/mentoring_models.dart';
import 'filterable_list.dart';
import 'list_preset.dart';

/// Counselling requests with search, filters and sorting.
/// [showStudent] / [showMentor] add filters for those people.
Widget filterableRequests(
  List<CounsellingRequest> requests, {
  Key? key,
  required Widget Function(BuildContext context, List<CounsellingRequest> shown) builder,
  bool showStudent = true,
  bool showMentor = false,
  ListPreset? preset,
}) {
  return FilterableList<CounsellingRequest>(
    key: key,
    preset: preset,
    items: requests,
    searchHint: 'Search subject, student or message',
    searchText: (r) => '${r.subject} ${r.studentName} ${r.studentId} ${r.mentorName} ${r.requestedByName} ${r.message}',
    filters: [
      ListFilter('Status', (r) => r.status),
      ListFilter('Category', (r) => r.category),
      if (showStudent) ListFilter('Student', (r) => r.studentName),
      if (showMentor) ListFilter('Mentor', (r) => r.mentorName),
      ListFilter('Requested by', (r) => r.requestedByRole.isEmpty ? r.requestedByName : r.requestedByRole),
    ],
    sorts: [
      ListSort('Newest first', (r) => r.createdAt, descending: true),
      ListSort('Status', (r) => r.status),
      if (showStudent) ListSort('Student', (r) => r.studentName),
      if (showMentor) ListSort('Mentor', (r) => r.mentorName),
      ListSort('Subject', (r) => r.subject),
      ListSort('Oldest first', (r) => r.createdAt),
      ListSort('Category', (r) => r.category),
      ListSort('Requested by', (r) => r.requestedByName),
    ],
    builder: builder,
  );
}

/// Mentoring meetings with search, filters and sorting.
Widget filterableMeetings(
  List<MentoringMeeting> meetings, {
  Key? key,
  required Widget Function(BuildContext context, List<MentoringMeeting> shown) builder,
  bool showStudent = true,
  bool showMentor = false,
  bool newestFirst = true,
  ListPreset? preset,
}) {
  return FilterableList<MentoringMeeting>(
    key: key,
    preset: preset,
    items: meetings,
    searchHint: 'Search title, student or agenda',
    searchText: (m) => '${m.title} ${m.studentName} ${m.studentId} ${m.mentorName} ${m.agenda} ${m.location}',
    filters: [
      ListFilter('Status', (m) => m.status),
      ListFilter('Mode', (m) => m.mode),
      if (showStudent) ListFilter('Student', (m) => m.studentName),
      if (showMentor) ListFilter('Mentor', (m) => m.mentorName),
    ],
    sorts: [
      ListSort(newestFirst ? 'Date (latest first)' : 'Date (soonest first)', (m) => m.dateTime, descending: newestFirst),
      if (showStudent) ListSort('Student', (m) => m.studentName),
      if (showMentor) ListSort('Mentor', (m) => m.mentorName),
      ListSort('Title', (m) => m.title),
      ListSort('Status', (m) => m.status),
      ListSort('Mode', (m) => m.mode),
    ],
    builder: builder,
  );
}
