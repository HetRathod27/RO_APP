import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Side by side when both panels have phone-width space. Heights follow content.
class ResponsivePanels extends StatelessWidget {
  const ResponsivePanels({super.key, required this.first, this.second});
  final Widget first;
  final Widget? second;
  @override
  Widget build(BuildContext context) {
    final other = second;
    if (other == null) return first;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < AppLayout.twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              const SizedBox(height: AppLayout.gap),
              other,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppLayout.gap),
            Expanded(child: other),
          ],
        );
      },
    );
  }
}
