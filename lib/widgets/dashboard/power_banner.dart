import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/strip_state.dart';

class PowerBanner extends StatelessWidget {
  final StripState state;
  final VoidCallback onTogglePower;
  const PowerBanner({
    super.key,
    required this.state,
    required this.onTogglePower,
  });

  @override
  Widget build(BuildContext context) {
    final glowOpacity = state.power
        ? (0.28 + state.brightness.clamp(0.0, 1.0) * 0.42)
        : 0.08;
    final primaryGlow = state.primaryColor.withValues(alpha: glowOpacity);
    final secondaryGlow = state.secondaryColor.withValues(
      alpha: glowOpacity * 0.85,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: state.power
              ? state.primaryColor.withValues(alpha: 0.35)
              : AppColors.border,
        ),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.surface, primaryGlow, secondaryGlow],
          stops: const [0.16, 0.62, 1.0],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Row(
          children: [
            IconButton.filled(
              tooltip: state.power ? 'Turn off' : 'Turn on',
              style: IconButton.styleFrom(
                backgroundColor: state.power
                    ? AppColors.accent
                    : AppColors.surfaceElevated,
                foregroundColor: Colors.white,
                minimumSize: const Size.square(60),
              ),
              iconSize: 28,
              onPressed: onTogglePower,
              icon: const Icon(Icons.power_settings_new),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.power ? 'Strip on' : 'Strip off',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${state.mode.label} · ${(state.brightness * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
