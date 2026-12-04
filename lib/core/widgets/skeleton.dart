// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'app_logo.dart';
import '../constants/app_colors.dart';

/// Grey shapes that gently pulse where content will appear, shown until the
/// data has loaded. People who turned animations off get still shapes.
/// Screen readers hear "Loading" instead of the shapes.
class SkeletonPulse extends StatefulWidget {
  final Widget child;
  const SkeletonPulse({super.key, required this.child});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  late final _opacity = Tween(begin: 1.0, end: 0.4).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: ExcludeSemantics(child: FadeTransition(opacity: _opacity, child: widget.child)),
      );
}

/// One grey shape. A null [width] fills the space.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, this.height = 12, this.radius = 6});

  @override
  Widget build(BuildContext context) => Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(color: AppColors.bgWarmGrey, borderRadius: BorderRadius.circular(radius)),
      );
}

Widget _panel(Widget child, {double padding = 16}) => Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: child,
    );

/// A line that takes [share] of 10 parts of the width.
Widget _line(int share, {double height = 12}) => Row(children: [
      Expanded(flex: share, child: SkeletonBox(height: height)),
      if (share < 10) Spacer(flex: 10 - share),
    ]);

Widget _row() => Row(children: [
      const SkeletonBox(width: 36, height: 36, radius: 18),
      const SizedBox(width: 12),
      Expanded(child: Column(children: [_line(6), const SizedBox(height: 8), _line(9, height: 9)])),
    ]);

/// Scrolls only if the space is too short, so it never overflows.
Widget _fit(Widget child) => SkeletonPulse(
      child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: child),
    );

/// A list of people, requests or records.
class SkeletonList extends StatelessWidget {
  final int rows;

  /// Each row in its own card.
  final bool cards;
  const SkeletonList({super.key, this.rows = 4, this.cards = true});

  Widget get content => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows; i++)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: cards ? _panel(_row()) : _row()),
        ],
      );

  @override
  Widget build(BuildContext context) => _fit(content);
}

/// A table: a title row and [rows] rows.
class SkeletonTable extends StatelessWidget {
  final int rows;
  const SkeletonTable({super.key, this.rows = 7});

  Widget _cells(double height) => Row(children: [
        for (final flex in [3, 2, 2, 1]) Expanded(flex: flex, child: Padding(padding: const EdgeInsets.only(right: 20), child: SkeletonBox(height: height))),
      ]);

  Widget get content => _panel(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _line(4, height: 34),
          const SizedBox(height: 18),
          _cells(14),
          for (var i = 0; i < rows; i++) ...[const SizedBox(height: 20), _cells(11)],
        ],
      ));

  @override
  Widget build(BuildContext context) => _fit(content);
}

/// Number cards.
class SkeletonCards extends StatelessWidget {
  final int count;
  const SkeletonCards({super.key, this.count = 4});

  Widget content(BuildContext context) {
    final columns = MediaQuery.sizeOf(context).width < 600 ? 1 : 2;
    Widget card() => _panel(
          Row(children: [
            const SkeletonBox(width: 36, height: 36, radius: 10),
            const SizedBox(width: 12),
            Expanded(child: Column(children: [_line(6, height: 9), const SizedBox(height: 8), _line(3, height: 16)])),
          ]),
          padding: 14,
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              for (var k = 0; k < columns; k++) ...[
                if (k > 0) const SizedBox(width: 12),
                Expanded(child: i + k < count ? card() : const SizedBox()),
              ],
            ]),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => _fit(content(context));
}

/// Charts.
class SkeletonCharts extends StatelessWidget {
  final int count;
  const SkeletonCharts({super.key, this.count = 2});

  Widget get content => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _panel(Column(children: [
                _line(4, height: 14),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final h in [40.0, 70.0, 55.0, 100.0, 80.0, 120.0, 65.0, 90.0])
                      Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: SkeletonBox(height: h, radius: 4))),
                  ],
                ),
              ])),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) => _fit(content);
}

/// A form or a profile: labels with values below.
class SkeletonForm extends StatelessWidget {
  final int fields;
  const SkeletonForm({super.key, this.fields = 4});

  @override
  Widget build(BuildContext context) => _fit(_panel(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < fields; i++) ...[_line(3, height: 10), const SizedBox(height: 8), const SkeletonBox(height: 38, radius: 10), const SizedBox(height: 18)],
        ],
      )));
}

/// A few lines of text (small areas and dialogs).
class SkeletonLines extends StatelessWidget {
  final int lines;
  const SkeletonLines({super.key, this.lines = 3});

  @override
  Widget build(BuildContext context) => _fit(Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < lines; i++) Padding(padding: const EdgeInsets.only(bottom: 10), child: _line(i.isEven ? 9 : 6))],
      ));
}

/// A page with number cards above a list.
class SkeletonPage extends StatelessWidget {
  final int cards;
  final bool table;
  const SkeletonPage({super.key, this.cards = 4, this.table = false});

  @override
  Widget build(BuildContext context) => _fit(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonCards(count: cards).content(context),
          const SizedBox(height: 16),
          table ? const SkeletonTable().content : const SkeletonList().content,
        ],
      ));
}

/// The whole screen while signing back in: side menu, top bar and page.
class SkeletonScreen extends StatelessWidget {
  const SkeletonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (width >= 600)
              Container(
                width: width >= 1024 ? 260 : 80,
                height: double.infinity,
                color: AppColors.inputBackground,
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Align(alignment: width >= 1024 ? Alignment.centerLeft : Alignment.center, child: const AppLogo(size: 40)),
                  const SizedBox(height: 48),
                  Expanded(child: _fit(Column(children: [
                  for (var i = 0; i < 6; i++) const Padding(padding: EdgeInsets.only(bottom: 28), child: SkeletonBox(height: 18)),
                  ]))),
                ]),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(width < 600 ? 16 : 32),
                child: _fit(Column(children: [
                  Row(children: [if (width < 600) ...[const AppLogo(size: 34), const SizedBox(width: 12)], Expanded(child: _line(6, height: 20)), const SkeletonBox(width: 36, height: 36, radius: 18)]),
                  const SizedBox(height: 32),
                  const SkeletonCards().content(context),
                  const SizedBox(height: 16),
                  const SkeletonList().content,
                ])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
