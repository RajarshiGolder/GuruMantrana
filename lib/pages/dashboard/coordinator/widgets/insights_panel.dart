// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/mentoring_insights.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/insights_service.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/charts.dart';
import '../../shared/mentoring_widgets.dart';

/// Charts about the department's mentoring: how many students are at risk
/// over time, who recovered, and how each mentor's mentees did.
class InsightsPanel extends StatefulWidget {
  const InsightsPanel({super.key});

  @override
  State<InsightsPanel> createState() => _InsightsPanelState();
}

class _InsightsPanelState extends State<InsightsPanel> {
  late Future<(MentoringInsights, Map<String, String>)> _data = InsightsService().load();
  final _meetings = MentoringService().streamMeetings();
  final _requests = MentoringService().streamRequests();
  InsightUnit _unit = InsightUnit.month;
  int _span = 0;

  /// The periods mentors and movement can be compared over.
  List<Period> _spans(DateTime now) {
    final current = Period.semester(now), last = Period.semester(now, 1), third = Period.semester(now, 2);
    return [
      Period(current.start, current.end, '${current.label} (now)'),
      last,
      third,
      Period(third.start, current.end, 'Last 3 semesters'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // All three are asked for at the same time.
    return StreamBuilder<List<MentoringMeeting>>(
      stream: _meetings,
      builder: (context, meetings) => StreamBuilder<List<CounsellingRequest>>(
        stream: _requests,
        builder: (context, requests) => FutureBuilder<(MentoringInsights, Map<String, String>)>(
          future: _data,
          builder: (context, snap) {
            if (snap.hasError) {
              return Text('Could not load the charts: ${errorText(snap.error!)}', style: const TextStyle(color: Colors.red));
            }
            final ready = (meetings.hasData || meetings.hasError) && (requests.hasData || requests.hasError);
            if (!snap.hasData || !ready) return const SkeletonCharts();
            final (insights, mentors) = snap.data!;
            return _body(now, insights, mentors, meetings.data ?? const [], requests.data ?? const []);
          },
        ),
      ),
    );
  }

  Widget _body(DateTime now, MentoringInsights insights, Map<String, String> mentors, List<MentoringMeeting> meetings, List<CounsellingRequest> requests) {
    final buckets = insights.trend(Period.last(_unit, now), now);
    final labels = [for (final b in buckets) b.period.label];
    final completed = meetings.where((m) => m.status == MeetingStatus.completed).toList();
    final held = [for (final b in buckets) completed.where((m) => b.period.contains(m.dateTime)).length];
    final asked = [for (final b in buckets) requests.where((r) => b.period.contains(r.createdAt)).length];

    final spans = _spans(now);
    final span = spans[_span];
    final movement = insights.movement(span);
    final perMentor = <String, int>{};
    for (final m in completed) {
      if (span.contains(m.dateTime)) perMentor[m.mentorId] = (perMentor[m.mentorId] ?? 0) + 1;
    }
    final outcomes = insights.mentorOutcomes(span, mentors, meetings: perMentor);
    final longest = outcomes.fold<int>(1, (a, o) => o.judged > a ? o.judged : a);
    final persistence = insights.persistence(now);
    final start = insights.historyStart;

    Widget pair(Widget a, Widget b) => LayoutBuilder(
          builder: (context, box) => box.maxWidth < 900
              ? Column(children: [a, const SizedBox(height: 16), b])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 16), Expanded(child: b)]),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(child: Text('Mentoring insights', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(
            tooltip: 'Load the newest data',
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () {
              final next = InsightsService().load(refresh: true);
              setState(() => _data = next);
            },
          ),
        ]),
        Text(
          start == null
              ? 'No risk changes have been recorded yet. The charts fill in as teachers enter marks.'
              : 'Based on risk levels from marks, recorded since ${formatDate(start)}. Earlier periods show 0.',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<InsightUnit>(
            segments: const [
              ButtonSegment(value: InsightUnit.day, label: Text('Daily')),
              ButtonSegment(value: InsightUnit.week, label: Text('Weekly')),
              ButtonSegment(value: InsightUnit.month, label: Text('Monthly')),
              ButtonSegment(value: InsightUnit.year, label: Text('Yearly')),
            ],
            selected: {_unit},
            onSelectionChanged: (s) => setState(() => _unit = s.first),
          ),
        ),
        const SizedBox(height: 16),
        pair(
          ChartCard(
            title: 'Students at risk',
            subtitle: 'How many students were in each risk level at the end of each period.',
            legend: [for (final l in AttentionLevel.all) (AttentionLevel.categoryName(l), ChartColors.level(l))],
            chart: BarsChart(labels: labels, series: [
              for (final l in AttentionLevel.all) ChartSeries(AttentionLevel.categoryName(l), ChartColors.level(l), [for (final b in buckets) b.atEnd[l]!]),
            ]),
            columns: ['Period', for (final l in AttentionLevel.all) AttentionLevel.categoryName(l), 'Total'],
            rows: [for (final b in buckets) [b.period.label, for (final l in AttentionLevel.all) '${b.atEnd[l]}', '${b.total}']],
          ),
          ChartCard(
            title: 'Getting worse or better',
            subtitle: 'Students who moved to a worse level, and students who moved to a better one.',
            legend: const [('Got worse', ChartColors.worse), ('Got better', ChartColors.better)],
            chart: BarsChart(labels: labels, stacked: false, series: [
              ChartSeries('Got worse', ChartColors.worse, [for (final b in buckets) b.gotWorse]),
              ChartSeries('Got better', ChartColors.better, [for (final b in buckets) b.gotBetter]),
            ]),
            columns: const ['Period', 'Got worse', 'Got better'],
            rows: [for (final b in buckets) [b.period.label, '${b.gotWorse}', '${b.gotBetter}']],
          ),
        ),
        const SizedBox(height: 16),
        pair(
          ChartCard(
            title: 'Mentoring activity',
            subtitle: 'Counselling requests made, and mentoring meetings completed.',
            legend: const [('Counselling requests', ChartColors.moderate), ('Meetings completed', ChartColors.better)],
            chart: BarsChart(labels: labels, stacked: false, series: [
              ChartSeries('Counselling requests', ChartColors.moderate, asked),
              ChartSeries('Meetings completed', ChartColors.better, held),
            ]),
            columns: const ['Period', 'Counselling requests', 'Meetings completed'],
            rows: [for (var i = 0; i < labels.length; i++) [labels[i], '${asked[i]}', '${held[i]}']],
          ),
          ChartCard(
            title: 'How long students stay at risk',
            subtitle: 'Students at risk now, by how many semesters in a row they have been at risk.',
            chart: BarsChart(
              labels: const ['1 semester', '2 semesters', '3 semesters', '4 or more'],
              series: [ChartSeries('Students', ChartColors.serious, persistence)],
            ),
            columns: const ['Semesters in a row', 'Students'],
            rows: [for (var i = 0; i < persistence.length; i++) [i == 3 ? '4 or more' : '${i + 1}', '${persistence[i]}']],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Compare the start and end of:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<int>(
                initialValue: _span,
                isExpanded: true,
                decoration: mentoringInput('Period'),
                items: [for (var i = 0; i < spans.length; i++) DropdownMenuItem(value: i, child: Text(spans[i].label))],
                onChanged: (v) => setState(() => _span = v ?? 0),
              ),
            ),
            const Text('Spring = Jan–Apr, Summer = May–Aug, Fall = Sep–Dec', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 16),
        pair(
          ChartCard(
            title: 'Did students recover or slip?',
            subtitle: 'Each box counts students: the row is where they started, the column where they ended.',
            legend: const [('Got better', ChartColors.better), ('Stayed the same', ChartColors.same), ('Got worse', ChartColors.worse)],
            chart: MovementGrid(movement: movement),
            columns: ['Started as', for (final l in MovementGrid.levels) 'Ended: ${MovementGrid.name(l)}'],
            rows: [for (final a in MovementGrid.levels) [MovementGrid.name(a), for (final b in MovementGrid.levels) '${movement[a]![b]}']],
          ),
          ChartCard(
            title: 'Mentor results',
            subtitle: 'Each mentor\'s mentees who were at risk: how many got better, stayed at risk or got worse. '
                'Mentors needing a look come first. Marks depend on more than the mentor, so use this to start a conversation.',
            legend: const [('Got better', ChartColors.better), ('Stayed at risk', ChartColors.same), ('Got worse', ChartColors.worse)],
            chart: outcomes.isEmpty
                ? const Text('No mentors have mentees in this period.', style: TextStyle(color: AppColors.textSecondary))
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: SingleChildScrollView(
                      child: Column(children: [
                        for (final o in outcomes)
                          SplitBar(
                            label: o.name,
                            note: '${o.verdict} • ${o.mentees} mentees • ${o.meetings} meetings',
                            max: longest,
                            parts: [
                              ChartSeries('Got better', ChartColors.better, [o.better]),
                              ChartSeries('Stayed at risk', ChartColors.same, [o.stuck]),
                              ChartSeries('Got worse', ChartColors.worse, [o.worse]),
                            ],
                          ),
                      ]),
                    ),
                  ),
            columns: const ['Mentor', 'Result', 'Mentees', 'Got better', 'Stayed at risk', 'Got worse', 'Never at risk', 'Meetings'],
            rows: [
              for (final o in outcomes) [o.name, o.verdict, '${o.mentees}', '${o.better}', '${o.stuck}', '${o.worse}', '${o.fine}', '${o.meetings}'],
            ],
          ),
        ),
      ],
    );
  }
}
