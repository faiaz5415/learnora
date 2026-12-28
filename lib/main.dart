import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'constants/app_constants.dart';
import 'constants/custom_theme.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/auth/presentation/role_gate.dart';
import 'helpers/di.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupLocator();
  runApp(const LearnoraApp());
}

class LearnoraApp extends StatelessWidget {
  const LearnoraApp({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => locator<AuthBloc>()..add(const AuthStarted()),
    child: ScreenUtilInit(
      designSize: const Size(
        AppConstants.designWidth,
        AppConstants.designHeight,
      ),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, __) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: CustomTheme.light,
        home: const RoleGate(),
      ),
    ),
  );
}
