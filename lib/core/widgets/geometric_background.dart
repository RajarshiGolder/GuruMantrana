// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class GeometricBackground extends StatelessWidget {
  final Widget child;

  const GeometricBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base flat background
        Container(color: AppColors.background),
        
        // 1. Large Top-Right Faded Lemon Soft Glow
        Positioned(
          top: -150,
          right: -100,
          child: Container(
            width: 600,
            height: 600,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.bgFadedLemon.withValues(alpha: 0.8),
                  AppColors.bgFadedLemon.withValues(alpha: 0.0),
                ],
                stops: const [0.3, 1.0],
              ),
            ),
          ),
        ),

        // 2. Large Bottom-Left Warm Cream Aura
        Positioned(
          bottom: -200,
          left: -150,
          child: Container(
            width: 700,
            height: 700,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.bgWarmCream.withValues(alpha: 0.8),
                  AppColors.bgWarmCream.withValues(alpha: 0.0),
                ],
                stops: const [0.3, 1.0],
              ),
            ),
          ),
        ),

        // 3. Center-Left Muted Sage Pill / Rounded Rectangle
        Positioned(
          top: 150,
          left: -80,
          child: Transform.rotate(
            angle: -0.2, // Slight tilt for organic feel
            child: Container(
              width: 300,
              height: 500,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(150),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.bgMutedSage.withValues(alpha: 0.6),
                    AppColors.bgMutedSage.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 4. Center-Right Pale Beige / Warm Grey Blob
        Positioned(
          bottom: 100,
          right: -50,
          child: Transform.rotate(
            angle: 0.4,
            child: Container(
              width: 400,
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(150),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    AppColors.bgPaleBeige.withValues(alpha: 0.7),
                    AppColors.bgWarmGrey.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // The foreground content layer
        Positioned.fill(child: child),
      ],
    );
  }
}
