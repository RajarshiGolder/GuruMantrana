// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          description,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
