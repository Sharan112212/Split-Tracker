import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../domain/models/enums.dart';

/// Continuous-corner icon tile using the paired Dark/Light category colors.
class CategoryIconTile extends StatelessWidget {
  const CategoryIconTile({
    super.key,
    required this.category,
    this.size = 42,
  });

  final ExpenseCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: category.backgroundColor(c),
        shape: AppShapes.superellipse(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Icon(
        category.icon,
        size: size * 0.48,
        color: category.foregroundColor(c),
      ),
    );
  }
}
