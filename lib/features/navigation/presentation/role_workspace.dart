import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../bloc/role_navigation_cubit.dart';
import '../../../constants/app_sizes.dart';
import '../model/role_destination.dart';
import 'widgets/role_bottom_navigation_bar.dart';

class RoleWorkspace extends StatelessWidget {
  const RoleWorkspace({
    super.key,
    required this.role,
    required this.pages,
    this.topNotice,
  });
  final AppRole role;
  final List<Widget> pages;
  final Widget? topNotice;

  @override
  Widget build(BuildContext context) {
    assert(pages.length == RoleNavigationConfig.destinations(role).length);
    return BlocProvider(
      create: (_) => RoleNavigationCubit(role),
      child: BlocBuilder<RoleNavigationCubit, int>(
        builder: (context, index) => PopScope(
          canPop: index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && index != 0) {
              context.read<RoleNavigationCubit>().select(0);
            }
          },
          child: Scaffold(
            body: Column(
              children: [
                if (topNotice != null)
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.screenPadding,
                        AppSizes.sm,
                        AppSizes.screenPadding,
                        0,
                      ),
                      child: topNotice,
                    ),
                  )
                else
                  const SizedBox.shrink(),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: topNotice != null,
                    child: _LazyRoleStack(index: index, pages: pages),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: RoleBottomNavigationBar(
              role: role,
              selectedIndex: index,
              onSelected: (selected) {
                FocusManager.instance.primaryFocus?.unfocus();
                context.read<RoleNavigationCubit>().select(selected);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Mount each tab only on its first visit, then keep its scroll/filter state.
class _LazyRoleStack extends StatefulWidget {
  const _LazyRoleStack({required this.index, required this.pages});
  final int index;
  final List<Widget> pages;
  @override
  State<_LazyRoleStack> createState() => _LazyRoleStackState();
}

class _LazyRoleStackState extends State<_LazyRoleStack> {
  late final Set<int> _visited = {widget.index};
  @override
  void didUpdateWidget(covariant _LazyRoleStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
  }

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: widget.index,
    children: [
      for (var i = 0; i < widget.pages.length; i++)
        if (_visited.contains(i))
          TickerMode(
            key: ValueKey(i),
            enabled: i == widget.index,
            child: ExcludeFocus(
              excluding: i != widget.index,
              child: widget.pages[i],
            ),
          )
        else
          SizedBox.shrink(key: ValueKey(i)),
    ],
  );
}
