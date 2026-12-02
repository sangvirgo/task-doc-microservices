// lib/shared/widgets/status_chip.dart

import 'package:flutter/material.dart';

import '../../core/models/task_model.dart';
import '../app_theme.dart';
import 'decorative_patterns.dart';

/// Color-coded chip for task status with optional pulsing dot.
class TaskStatusChip extends StatelessWidget {
  const TaskStatusChip({super.key, required this.status});

  final TaskStatus status;

  Color get _color => switch (status) {
        TaskStatus.created => AppColors.statusCreated,
        TaskStatus.assigned => AppColors.statusAssigned,
        TaskStatus.inProgress => AppColors.statusInProgress,
        TaskStatus.waitingReview => AppColors.statusWaitingReview,
        TaskStatus.approved => AppColors.statusApproved,
        TaskStatus.needRevision => AppColors.statusNeedRevision,
        TaskStatus.rejected => AppColors.statusRejected,
        TaskStatus.cancelled => AppColors.statusCancelled,
      };

  IconData get _icon => switch (status) {
        TaskStatus.created => Icons.fiber_new_rounded,
        TaskStatus.assigned => Icons.person_pin_circle_rounded,
        TaskStatus.inProgress => Icons.bolt_rounded,
        TaskStatus.waitingReview => Icons.hourglass_top_rounded,
        TaskStatus.approved => Icons.check_circle_rounded,
        TaskStatus.needRevision => Icons.edit_note_rounded,
        TaskStatus.rejected => Icons.cancel_rounded,
        TaskStatus.cancelled => Icons.remove_circle_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final isLive = status == TaskStatus.inProgress;
    final color = _color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.09),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLive) ...[
            PulsingStatusDot(color: color, size: 7),
            const SizedBox(width: 6),
          ] else ...[
            Icon(_icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            status.displayLabel,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Overdue badge — shown when is_overdue is true.
class OverdueBadge extends StatelessWidget {
  const OverdueBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.alertRed.withValues(alpha: 0.22),
            AppColors.alertRed.withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.alertRed.withValues(alpha: 0.55),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.alertRed.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded,
              size: 13, color: AppColors.alertRed),
          SizedBox(width: 5),
          Text(
            'QUÁ HẠN',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.alertRed,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Blocked indicator.
class BlockedBadge extends StatelessWidget {
  const BlockedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.warningOrange.withValues(alpha: 0.22),
            AppColors.warningOrange.withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.warningOrange.withValues(alpha: 0.55),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.warningOrange.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined,
              size: 13, color: AppColors.warningOrange),
          SizedBox(width: 5),
          Text(
            'BỊ CHẶN',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.warningOrange,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
