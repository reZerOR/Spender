import 'package:material_ui/material_ui.dart';

/// Isolates keyboard viewInsets rebuilds to a single leaf spacer so parent
/// sheets and heavy chip/provider trees do not relayout on every IME frame.
class KeyboardBottomSpacer extends StatelessWidget {
  const KeyboardBottomSpacer({super.key, this.extra = 0});

  final double extra;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(height: inset + extra);
  }
}
