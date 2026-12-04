// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The Guru Mantrana logo, for menus and headers. (The sign-in page shows the
/// full-size picture.) Made by tools/make-logo-icons.ps1.
class AppLogo extends StatelessWidget {
  static const asset = 'assets/logo_small.png';

  final double size;
  const AppLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Guru Mantrana logo',
      );
}
