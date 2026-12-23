import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'app_icons.dart';
import 'motion.dart';

/// The three steps of a swap. [light] is for coloured backgrounds; [dense]
/// leaves out the second line of each step.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key, this.light = false, this.dense = false, this.across = false});

  final bool light;
  final bool dense;

  /// Side by side when there is room.
  final bool across;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final steps = [
      (Icons.photo_camera_rounded, AppColors.primary, s.howPost, s.howPostBody),
      (AppIcons.swap, AppColors.accent, s.howMatch, s.howMatchBody),
      (Icons.handshake_rounded, const Color(0xFF0E9F6E), s.howMeet, s.howMeetBody),
    ];
    if (across) {
      return LayoutBuilder(
        builder: (context, box) => box.maxWidth < 640
            ? const HowItWorks()
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (icon, color, title, body)) in steps.indexed) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 176),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Floating(
                              distance: 5,
                              period: Duration(milliseconds: 2400 + 500 * i),
                              child: Icon(icon, size: 36, color: color),
                            ),
                            const SizedBox(height: 14),
                            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            Text(body, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, (icon, color, title, body)) in steps.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : (dense ? 10 : 18)),
            child: Row(
              children: [
                Container(
                  width: dense ? 34 : 48,
                  height: dense ? 34 : 48,
                  decoration: BoxDecoration(
                    color: light ? Colors.white.withValues(alpha: 0.16) : color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(dense ? 12 : 16),
                  ),
                  child: Icon(icon, size: dense ? 19 : 24, color: light ? Colors.white : color),
                ),
                SizedBox(width: dense ? 12 : 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: dense ? 1 : null,
                        overflow: dense ? TextOverflow.ellipsis : null,
                        style: TextStyle(
                          fontSize: dense ? 13.5 : 16,
                          fontWeight: FontWeight.w800,
                          color: light ? Colors.white : AppColors.ink,
                        ),
                      ),
                      if (!dense)
                        Text(
                          body,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: light ? Colors.white.withValues(alpha: 0.82) : AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
