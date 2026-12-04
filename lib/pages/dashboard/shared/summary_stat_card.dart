// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/models/attention.dart';

/// How a stat card is colored. Only numbers about students at risk or
/// needing attention get a color; everything else stays neutral.
enum StatTone { neutral, warning, high, risk }

/// A compact number card: icon, label and value on one short row.
class SummaryStatCard extends StatelessWidget {
  /// Every stat grid uses this fixed height, so cards stay small.
  static const double height = 72;

  /// Pass this as the value while the number is still loading.
  static const loading = '…';

  /// [value] once [snapshot] has data, a dash if it failed, else [loading].
  static String of(AsyncSnapshot snapshot, String value) =>
      snapshot.hasData ? value : (snapshot.hasError ? '—' : loading);

  final String title;
  final String value;
  final IconData icon;
  final StatTone tone;
  final VoidCallback? onTap;

  const SummaryStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.tone = StatTone.neutral,
    this.onTap,
  });

  /// (background, border, foreground) for a tone.
  static (Color, Color, Color) colors(StatTone tone) => switch (tone) {
        StatTone.neutral => (AppColors.inputBackground, AppColors.containerBorder, AppColors.textPrimary),
        StatTone.warning => (Colors.amber.shade50, Colors.amber.shade300, Colors.amber.shade900),
        StatTone.high => (Colors.orange.shade50, Colors.orange.shade300, Colors.deepOrange.shade800),
        StatTone.risk => (Colors.red.shade50, Colors.red.shade300, Colors.red.shade800),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = colors(tone);
    final neutral = tone == StatTone.neutral;
    final card = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: neutral ? AppColors.background : border.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: neutral ? AppColors.textSecondary : fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: neutral ? AppColors.textSecondary : fg),
                ),
                const SizedBox(height: 2),
                if (value == loading)
                  const SkeletonPulse(child: SkeletonBox(width: 56, height: 20))
                else
                  Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: fg, letterSpacing: -0.5),
                ),
              ],
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: neutral ? AppColors.textSecondary : fg),
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: Stack(children: [
        card,
        // On top, so the hover and press effects show over the card's fill.
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ]),
    );
  }
}

/// A grid of stat cards at the compact fixed height.
class StatCardGrid extends StatelessWidget {
  final List<Widget> children;
  final int maxColumns;
  const StatCardGrid({super.key, required this.children, this.maxColumns = 4});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final columns = (c.maxWidth >= 1024 ? maxColumns : (c.maxWidth >= 600 ? 2 : 1)).clamp(1, children.isEmpty ? 1 : children.length);
      return GridView(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: SummaryStatCard.height,
        ),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: children,
      );
    });
  }
}

/// The "students at risk" warning cards, kept apart from the ordinary
/// numbers: one colored card per level, with a heading naming whose
/// students they are (the whole university or one department).
class RiskStatCards extends StatelessWidget {
  final int serious;
  final int high;
  final int moderate;

  /// e.g. "Across the university" or "Computer Science and Engineering".
  final String scope;

  /// Opens the students of one risk level.
  final void Function(String level)? onLevel;

  const RiskStatCards({
    super.key,
    required this.serious,
    required this.high,
    required this.moderate,
    required this.scope,
    this.onLevel,
  });

  @override
  Widget build(BuildContext context) {
    final total = serious + high + moderate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 18, color: total > 0 ? Colors.red.shade700 : AppColors.textSecondary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Students at risk · $scope',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StatCardGrid(
          maxColumns: 3,
          children: [
            SummaryStatCard(title: 'Serious risk', value: '$serious', icon: Icons.priority_high_rounded, tone: StatTone.risk, onTap: onLevel == null ? null : () => onLevel!(AttentionLevel.serious)),
            SummaryStatCard(title: 'High risk', value: '$high', icon: Icons.trending_down_rounded, tone: StatTone.high, onTap: onLevel == null ? null : () => onLevel!(AttentionLevel.high)),
            SummaryStatCard(title: 'Moderate risk', value: '$moderate', icon: Icons.warning_amber_rounded, tone: StatTone.warning, onTap: onLevel == null ? null : () => onLevel!(AttentionLevel.moderate)),
          ],
        ),
      ],
    );
  }
}
