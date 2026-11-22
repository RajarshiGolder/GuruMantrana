// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../shared/summary_stat_card.dart';

class OverviewStatistics extends StatelessWidget {
  const OverviewStatistics({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate crossAxisCount based on available width
        int crossAxisCount = 1;
        if (constraints.maxWidth >= 1024) {
          crossAxisCount = 4;
        } else if (constraints.maxWidth >= 600) {
          crossAxisCount = 2;
        }

        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16.0,
          mainAxisSpacing: 16.0,
          childAspectRatio: 1.8, // Adjust ratio to make cards rectangular
          children: const [
            SummaryStatCard(title: 'Total Mentors', value: '--', icon: Icons.people_outline),
            SummaryStatCard(title: 'Total Students', value: '--', icon: Icons.school_outlined),
            SummaryStatCard(title: 'Departments', value: '--', icon: Icons.business_outlined),
            SummaryStatCard(title: 'Active Users', value: '--', icon: Icons.how_to_reg_outlined),
          ],
        );
      },
    );
  }
}
