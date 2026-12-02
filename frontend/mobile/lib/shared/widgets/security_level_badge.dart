// lib/shared/widgets/security_level_badge.dart

import 'package:flutter/material.dart';

import '../../core/models/document_model.dart';
import '../app_theme.dart';

/// Color-coded high-tech security level badge for documents.
class SecurityLevelBadge extends StatelessWidget {
  const SecurityLevelBadge({super.key, required this.level});

  final SecurityLevel level;

  Color get _color => switch (level) {
        SecurityLevel.public => AppColors.secPublic,
        SecurityLevel.internal => AppColors.secInternal,
        SecurityLevel.confidential => AppColors.secConfidential,
        SecurityLevel.restricted => AppColors.secRestricted,
      };

  IconData get _icon => switch (level) {
        SecurityLevel.public => Icons.public_rounded,
        SecurityLevel.internal => Icons.domain_rounded,
        SecurityLevel.confidential => Icons.lock_outline_rounded,
        SecurityLevel.restricted => Icons.shield_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _color.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 12, color: _color),
          const SizedBox(width: 4),
          Text(
            level.displayLabel.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
