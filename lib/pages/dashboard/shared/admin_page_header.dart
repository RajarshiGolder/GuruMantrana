// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Page title and description. Smaller, with less space below, on phones.
class AdminPageHeader extends StatelessWidget {
  final String title;
  final String description;

  const AdminPageHeader({
    super.key,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final theme = Theme.of(context).textTheme;
    final titleStyle = theme.headlineMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: narrow ? titleStyle?.copyWith(fontSize: (titleStyle.fontSize ?? 28) * 0.8) : titleStyle,
        ),
        SizedBox(height: narrow ? 4 : 8),
        Text(description, style: theme.bodyMedium),
        SizedBox(height: narrow ? 20 : 32),
      ],
    );
  }
}
