import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Muted circular member initials badge cycling through the TripSplit palette.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.size = 32,
    this.borderColor,
    this.borderWidth = 0,
  });

  final String name;
  final int colorIndex;
  final double size;
  final Color? borderColor;
  final double borderWidth;

  static String initialFor(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bg = TripSplitColors.avatarBg(colorIndex);
    final fg = TripSplitColors.avatarFg(colorIndex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: borderWidth > 0 && borderColor != null
            ? Border.all(color: borderColor!, width: borderWidth)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initialFor(name),
        style: TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          height: 1,
          color: fg,
        ),
      ),
    );
  }
}

class AvatarMemberData {
  const AvatarMemberData({required this.name, required this.colorIndex});

  final String name;
  final int colorIndex;
}

/// Overlapping row of member avatars with an optional `+N` overflow pill.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.members,
    this.maxVisible = 3,
    this.size = 28,
    this.overlap = 8,
    this.ringColor,
  });

  final List<AvatarMemberData> members;
  final int maxVisible;
  final double size;
  final double overlap;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = ringColor ?? c.surface;
    final visibleCount =
        members.length > maxVisible ? maxVisible : members.length;
    final extra = members.length - visibleCount;
    final totalSlots = visibleCount + (extra > 0 ? 1 : 0);
    final step = size - overlap;

    if (totalSlots == 0) return const SizedBox.shrink();

    return SizedBox(
      width: size + (totalSlots - 1) * step,
      height: size,
      child: Stack(
        children: <Widget>[
          for (var i = 0; i < visibleCount; i++)
            Positioned(
              left: i * step,
              child: MemberAvatar(
                name: members[i].name,
                colorIndex: members[i].colorIndex,
                size: size,
                borderColor: ring,
                borderWidth: 2,
              ),
            ),
          if (extra > 0)
            Positioned(
              left: visibleCount * step,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: c.surfaceRaised,
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$extra',
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w700,
                    color: c.onSurface,
                    fontFeatures: AppTypography.tabularNums,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
