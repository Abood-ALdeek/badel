import 'package:material_ui/material_ui.dart';

/// On computers and tablets, shows the app as a phone-width column in the
/// middle of the window. On phones it changes nothing.
class WideFrame extends StatelessWidget {
  const WideFrame({super.key, required this.child});

  final Widget child;

  static const maxWidth = 520.0;
  static const _breakpoint = 700.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final wide = mq.size.width >= _breakpoint;
    // Same widget tree at every size, so resizing the window keeps the screen.
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1170), Color(0xFF2E1A87), Color(0xFF5B3DF5)],
        ),
      ),
      child: Center(
        child: SizedBox(
          width: wide ? maxWidth : mq.size.width,
          child: MediaQuery(
            // Screens measure themselves against the column, not the window.
            data: wide ? mq.copyWith(size: Size(maxWidth, mq.size.height)) : mq,
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
