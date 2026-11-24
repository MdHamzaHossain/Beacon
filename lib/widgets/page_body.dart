import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// The standard Beacon page skeleton, so no page can overflow:
///
///   LayoutBuilder              ← knows the real size
///    └─ SingleChildScrollView  ← scrolls instead of overflowing (tiny window, 300% zoom)
///        └─ Center
///            └─ ConstrainedBox(maxWidth)   ← doesn't stretch across a desktop monitor
///                └─ your content
///
/// The builder gets the constraints so content can size itself proportionally.
class PageBody extends StatelessWidget {
  final Widget Function(BuildContext context, BoxConstraints constraints)
  builder;

  final double maxWidth;
  final EdgeInsets padding;

  /// Vertically centers the content when it's shorter than the screen.
  final bool centerVertically;

  const PageBody({
    super.key,
    required this.builder,
    this.maxWidth = AppConstants.maxContentWidth,
    this.padding = const EdgeInsets.all(16),
    this.centerVertically = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: builder(context, constraints),
          ),
        );

        return SingleChildScrollView(
          padding: padding,
          child: centerVertically
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - padding.vertical).clamp(
                      0.0,
                      double.infinity,
                    ),
                  ),
                  child: content,
                )
              : content,
        );
      },
    );
  }
}
