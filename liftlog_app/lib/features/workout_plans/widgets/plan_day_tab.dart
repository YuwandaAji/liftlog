import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';

class PlanDayTabs extends StatelessWidget {
  const PlanDayTabs({super.key, required this.days, required this.selected, required this.onSelect});

  final int days;
  final int selected; // 1-based
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var d = 1; d <= days; d++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(d),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: d == selected ? AppColors.lime : AppColors.border,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text('HARI $d',
                        style: AppText.head(context, 15,
                            color: d == selected ? Colors.white : AppColors.textSecondary)),
                  ),
                ),
              ),
            ),
        ],
      );
}