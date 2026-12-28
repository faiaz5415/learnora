import 'package:flutter/material.dart';

import '../../../../common_widgets/app_svg.dart';
import '../../../../constants/app_assets.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../../auth/model/auth_session.dart';
import '../../model/role_destination.dart';

class RoleBottomNavigationBar extends StatelessWidget {
  const RoleBottomNavigationBar({
    super.key,
    required this.role,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AppRole role;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final destinations = RoleNavigationConfig.destinations(role);
    final accent = RoleNavigationConfig.accent(role);
    final soft = RoleNavigationConfig.softAccent(role);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSizes.dockInset,
        4,
        AppSizes.dockInset,
        10,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSizes.dockRadius),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14172033),
                  blurRadius: 20,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < destinations.length; index++)
                  Expanded(
                    child: _DockItem(
                      destination: destinations[index],
                      selected: index == selectedIndex,
                      accent: accent,
                      soft: soft,
                      onTap: () => onSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.destination,
    required this.selected,
    required this.accent,
    required this.soft,
    required this.onTap,
  });

  final RoleDestination destination;
  final bool selected;
  final Color accent;
  final Color soft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: destination.label,
    onTap: onTap,
    child: ExcludeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    width: AppSizes.dockCapsuleWidth,
                    height: AppSizes.dockCapsuleHeight,
                    decoration: BoxDecoration(
                      color: selected ? soft : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSizes.pillRadius),
                    ),
                    alignment: Alignment.center,
                    child: AppSvg(
                      asset: AppAssets.icon(destination.icon),
                      size: 22,
                      color: selected ? accent : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    destination.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextFontStyle.navLabel.copyWith(
                      color: selected ? accent : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
