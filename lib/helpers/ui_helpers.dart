import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

abstract final class UIHelper {
  static SizedBox verticalSpace(double size) => SizedBox(height: size.h);
  static SizedBox horizontalSpace(double size) => SizedBox(width: size.w);
}
