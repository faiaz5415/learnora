import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../bloc/role_navigation_cubit.dart';
import '../model/role_destination.dart';
import 'widgets/role_bottom_navigation_bar.dart';

class RoleWorkspace extends StatelessWidget {
  const RoleWorkspace({super.key, required this.role, required this.pages});
  final AppRole role;
  final List<Widget> pages;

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
            body: IndexedStack(index: index, children: pages),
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
