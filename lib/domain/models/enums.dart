import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum ExpenseCategory {
  stay(id: 'stay', label: 'Stay', icon: Icons.villa_rounded),
  food(id: 'food', label: 'Food', icon: Icons.restaurant_rounded),
  travel(id: 'travel', label: 'Travel', icon: Icons.two_wheeler_rounded),
  activities(
    id: 'activities',
    label: 'Activities',
    icon: Icons.scuba_diving_rounded,
  );

  const ExpenseCategory({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;

  Color backgroundColor(TripSplitColors colors) => switch (this) {
    ExpenseCategory.stay => colors.catStayBg,
    ExpenseCategory.food => colors.catFoodBg,
    ExpenseCategory.travel => colors.catTravelBg,
    ExpenseCategory.activities => colors.catActivitiesBg,
  };

  Color foregroundColor(TripSplitColors colors) => switch (this) {
    ExpenseCategory.stay => colors.catStayFg,
    ExpenseCategory.food => colors.catFoodFg,
    ExpenseCategory.travel => colors.catTravelFg,
    ExpenseCategory.activities => colors.catActivitiesFg,
  };

  Color chartColor(TripSplitColors colors) => switch (this) {
    ExpenseCategory.stay =>
      colors.isDark ? const Color(0xFFC4516A) : const Color(0xFFA83D56),
    ExpenseCategory.activities =>
      colors.isDark ? const Color(0xFF8FB0D6) : const Color(0xFF3D5A80),
    ExpenseCategory.food =>
      colors.isDark ? const Color(0xFFC79AD0) : const Color(0xFF6E4678),
    ExpenseCategory.travel =>
      colors.isDark ? const Color(0xFF7FBFA8) : const Color(0xFF2F6F5C),
  };

  static ExpenseCategory fromId(String id) {
    for (final c in ExpenseCategory.values) {
      if (c.id == id) return c;
    }
    return ExpenseCategory.stay;
  }
}

enum SplitType {
  equal(id: 'equal', label: 'Equally'),
  exact(id: 'exact', label: 'Exact'),
  percent(id: 'percent', label: '%'),
  shares(id: 'shares', label: 'Shares');

  const SplitType({required this.id, required this.label});

  final String id;
  final String label;

  static SplitType fromId(String id) {
    for (final s in SplitType.values) {
      if (s.id == id) return s;
    }
    return SplitType.equal;
  }
}
