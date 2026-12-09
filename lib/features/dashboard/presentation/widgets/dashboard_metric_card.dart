import 'package:flutter/material.dart';

import 'dashboard_palette.dart';

class DashboardMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  /// Color of the icon and of its soft square.
  final Color iconColor;
  final String? errorMessage;
  final VoidCallback? onViewDetails;

  const DashboardMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.errorMessage,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final palette = DashboardPalette.of(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: palette.panel(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(
                      alpha: palette.isDark ? 0.14 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const Spacer(),
                if (onViewDetails != null)
                  InkWell(
                    onTap: onViewDetails,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View Details',
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: palette.accent,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 28,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Failed to load data: $errorMessage',
                    child: Icon(
                      Icons.error_outline,
                      size: 18,
                      color: palette.error,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.subText,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
