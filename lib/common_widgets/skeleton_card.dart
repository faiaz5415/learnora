import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import 'app_card.dart';

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, required this.semanticLabel});
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: const AppCard(
      child: ExcludeSemantics(
        child: Row(
          children: [
            _SkeletonBlock(width: 76, height: 64),
            SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBlock(height: 14),
                  SizedBox(height: AppSizes.sm),
                  FractionallySizedBox(
                    widthFactor: .7,
                    child: _SkeletonBlock(height: 10),
                  ),
                  SizedBox(height: AppSizes.sm),
                  FractionallySizedBox(
                    widthFactor: .45,
                    child: _SkeletonBlock(height: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height, this.width});
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.border,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}
