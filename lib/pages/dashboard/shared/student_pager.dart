// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/student_counts.dart';
import '../../../core/services/university_admin_service.dart';
import 'student_profile_dialog.dart';
import 'list_preset.dart';

/// Loads a large student list in pages of 100 (Student ID order) instead of
/// all at once, with "Load more", "Load all" and a server-side search that
/// finds any student without loading the rest.
///
/// [builder] gets the students loaded so far; filters and sorting in the
/// list apply to those (the bar says so while not everything is loaded).
class StudentPager extends StatefulWidget {
  final Widget Function(BuildContext context, List<QueryDocumentSnapshot> students, bool complete) builder;

  /// What the list calls its rows (e.g. "students").
  final String noun;

  /// Set when a card asked for some students only. Risk filters fetch just
  /// those students from the server; other filters load the whole list, so
  /// the result is never limited to the first page.
  final ListPreset? preset;
  final VoidCallback? onClearPreset;

  const StudentPager({super.key, required this.builder, this.noun = 'students', this.preset, this.onClearPreset});

  @override
  State<StudentPager> createState() => _StudentPagerState();
}

class _StudentPagerState extends State<StudentPager> {
  static const pageSize = UniversityAdminService.studentPageSize;
  int _limit = pageSize;
  bool _all = false;
  late Stream<QuerySnapshot> _stream = UniversityAdminService().streamStudentPage(_limit);
  late final Future<StudentCounts?> _counts = UniversityAdminService().studentCounts();

  final _search = TextEditingController();
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _results;

  /// Only the at-risk students, when a risk card was tapped.
  Future<List<QueryDocumentSnapshot>>? _atRisk;

  @override
  void initState() {
    super.initState();
    _apply(widget.preset);
  }

  @override
  void didUpdateWidget(StudentPager old) {
    super.didUpdateWidget(old);
    if (!identical(old.preset, widget.preset)) _apply(widget.preset);
  }

  void _apply(ListPreset? p) {
    final risk = p?[PresetKey.risk];
    _atRisk = risk == null || risk == AttentionLevel.label(AttentionLevel.none) ? null : UniversityAdminService().atRiskStudents();
    if (p != null && p.filters.keys.any((k) => k != '_') && _atRisk == null && !_all) {
      _all = true;
      _stream = UniversityAdminService().streamStudents();
    }
  }

  Widget _presetBar() => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: AppColors.bgFadedLemon, borderRadius: BorderRadius.circular(12)),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(Icons.filter_alt_outlined, size: 18),
            Text('Filtered from a card: ${widget.preset!.text}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            if (widget.onClearPreset != null) TextButton(onPressed: widget.onClearPreset, child: const Text('Show all students')),
          ],
        ),
      );

  bool get _hasPreset => widget.preset != null && widget.preset!.filters.keys.any((k) => k != '_');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _more() => setState(() {
        _limit += pageSize;
        _stream = UniversityAdminService().streamStudentPage(_limit);
      });

  void _loadAll() => setState(() {
        _all = true;
        _stream = UniversityAdminService().streamStudents();
      });

  void _find() {
    final t = _search.text.trim();
    final results = t.isEmpty ? null : UniversityAdminService().searchStudents(t);
    setState(() {
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_atRisk != null) {
      return FutureBuilder<List<QueryDocumentSnapshot>>(
        future: _atRisk,
        builder: (context, snap) {
          if (snap.hasError) return Text('Could not load students: ${snap.error}', style: const TextStyle(color: Colors.red));
          if (!snap.hasData) return const SkeletonTable();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_presetBar(), widget.builder(context, snap.data!, true)]);
        },
      );
    }
    return StreamBuilder<QuerySnapshot>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) return Text('Could not load students: ${snap.error}', style: const TextStyle(color: Colors.red));
        if (!snap.hasData) return const SkeletonTable();
        // The page includes archived students (so its size tells whether more
        // exist); they are not listed here.
        final docs = snap.data!.docs.where((d) => (d.data() as Map<String, dynamic>)['archived'] != true).toList();
        final complete = _all || snap.data!.size < _limit;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_hasPreset) _presetBar(),
            _bar(docs.length, complete),
            if (_results != null) _searchResults(),
            const SizedBox(height: 12),
            widget.builder(context, docs, complete),
            if (!complete) ...[
              const SizedBox(height: 12),
              Center(
                child: Wrap(spacing: 12, children: [
                  OutlinedButton.icon(onPressed: _more, icon: const Icon(Icons.expand_more, size: 18), label: Text('Load $pageSize more')),
                  TextButton(onPressed: _loadAll, child: const Text('Load all')),
                ]),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _bar(int loaded, bool complete) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FutureBuilder<StudentCounts?>(
              future: _counts,
              builder: (context, c) {
                final total = c.data?.total;
                final text = complete
                    ? 'All $loaded ${widget.noun} loaded.'
                    : 'Showing the first $loaded${total == null ? '' : ' of $total'} ${widget.noun} (by Student ID). '
                        'Filters and sorting below apply to these; load more, or find anyone with "Find any student".';
                return Text(text, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary));
              },
            ),
            SizedBox(
              width: 300,
              child: TextField(
                controller: _search,
                onSubmitted: (_) => _find(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Find any student by ID or name',
                  prefixIcon: const Icon(Icons.person_search_outlined, size: 20),
                  suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 18), onPressed: _find, tooltip: 'Find'),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _searchResults() => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: FutureBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          future: _results,
          builder: (context, r) {
            if (r.hasError) return Text('Search failed: ${r.error}', style: const TextStyle(color: Colors.red, fontSize: 12));
            if (!r.hasData) return const SkeletonLines();
            final found = r.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      found.isEmpty
                          ? 'No student\'s ID or name starts with "${_search.text.trim()}".'
                          : '${found.length} match${found.length == 1 ? '' : 'es'} (ID or name starting with "${_search.text.trim()}")',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() {
                      _results = null;
                      _search.clear();
                    }),
                  ),
                ]),
                for (final d in found)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${d.data()['fullName'] ?? 'Student'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${d.data()['studentId'] ?? ''} • ${d.data()['department'] ?? ''} • Mentor: ${d.data()['assignedMentorName'] ?? 'not assigned'}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: TextButton(onPressed: () => showStudentProfile(context, d.id), child: const Text('Profile')),
                  ),
              ],
            );
          },
        ),
      );
}
