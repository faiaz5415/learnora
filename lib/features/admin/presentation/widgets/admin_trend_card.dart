import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../model/admin_models.dart';

class _TrendCubit extends Cubit<bool> {
  _TrendCubit() : super(false);
  void select(bool revenue) => emit(revenue);
}

class AdminTrendCard extends StatelessWidget {
  const AdminTrendCard({super.key, required this.daily});
  final List<AdminDailyMetric> daily;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _TrendCubit(),
    child: BlocBuilder<_TrendCubit, bool>(
      builder: (context, revenue) {
        final values = daily
            .map((entry) => revenue ? entry.revenue : entry.enrollments)
            .toList();
        final max = values.fold<int>(
          1,
          (largest, value) => value > largest ? value : largest,
        );
        final total = values.fold<int>(0, (sum, value) => sum + value);
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSizes.sm,
                runSpacing: AppSizes.xs,
                children: [
                  ChoiceChip(
                    label: const Text('Enrollments'),
                    selected: !revenue,
                    showCheckmark: false,
                    selectedColor: AppColors.adminAccentSoft,
                    onSelected: (_) =>
                        context.read<_TrendCubit>().select(false),
                  ),
                  ChoiceChip(
                    label: const Text('Revenue'),
                    selected: revenue,
                    showCheckmark: false,
                    selectedColor: AppColors.adminAccentSoft,
                    onSelected: (_) => context.read<_TrendCubit>().select(true),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                revenue ? 'BDT $total' : '$total enrollments',
                style: TextFontStyle.headline,
              ),
              Text('7-day sample trend', style: TextFontStyle.caption),
              const SizedBox(height: AppSizes.lg),
              for (var i = 0; i < daily.length; i++) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 38,
                      child: Text(daily[i].day, style: TextFontStyle.caption),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(
                      child: Semantics(
                        label: daily[i].day,
                        value: revenue
                            ? 'BDT ${values[i]}'
                            : '${values[i]} enrollments',
                        child: LinearProgressIndicator(
                          value: values[i] / max,
                          minHeight: 9,
                          backgroundColor: AppColors.adminAccentSoft,
                          color: AppColors.adminAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Text('${values[i]}', style: TextFontStyle.caption),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),
              ],
            ],
          ),
        );
      },
    ),
  );
}
