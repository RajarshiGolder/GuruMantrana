// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class WelcomeSection extends StatelessWidget {
  final String universityName;

  const WelcomeSection({
    super.key,
    required this.universityName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome back.',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          "Here's your university's mentoring overview.",
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
