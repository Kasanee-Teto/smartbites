import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:flutter/material.dart';

/// A model-independent metric surface; feature owners supply the calculations.
class SummaryMetricCard extends StatelessWidget {
  const SummaryMetricCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.progress,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.semanticLabel,
    this.detail,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final String caption;
  final String? detail;
  final double progress;
  final IconData icon;
  final Color background;
  final Color foreground;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    button: onTap != null,
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: background,
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: foreground, size: 18),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: TextStyle(
                  color: foreground,
                  fontSize: 21,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress.clamp(0, 1),
                minHeight: 6,
                borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
                color: foreground,
                backgroundColor: foreground.withAlpha(40),
              ),
              if (detail != null) ...[
                const SizedBox(height: 12),
                Text(
                  detail!,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceSm),
              Text(
                caption,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
