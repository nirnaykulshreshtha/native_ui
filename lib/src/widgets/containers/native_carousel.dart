import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../foundations/native_image.dart';

/// Layout of a [NativeCarousel].
enum NativeCarouselStyle {
  /// One large centered item.
  hero,

  /// Several items of different sizes.
  multiBrowse,

  /// Items of equal size that scroll past the edge.
  uncontained,
}

/// One item of a [NativeCarousel].
@immutable
class NativeCarouselItem {
  /// Creates an item.
  const NativeCarouselItem({
    this.image,
    this.title,
    this.subtitle,
    this.color,
    this.semanticLabel,
  });

  /// Background image.
  final NativeImageSource? image;

  /// Title over the image.
  final String? title;

  /// Secondary text.
  final String? subtitle;

  /// Background color without an image.
  final Color? color;

  /// Accessibility label; the title when null.
  final String? semanticLabel;
}

/// Horizontal native carousel: Material 3 carousels, snapping scroll on iOS.
class NativeCarousel extends NativeComponentWidget {
  /// Creates a carousel.
  const NativeCarousel({
    super.key,
    required this.items,
    this.onItemPressed,
    this.style = NativeCarouselStyle.multiBrowse,
    this.height = 220,
    this.itemWidth = 200,
    this.spacing = 8,
    this.cornerRadius = 28,
    this.contentInset = 16,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Items, at most 200.
  final List<NativeCarouselItem> items;

  /// Called with the index of a tapped item.
  final ValueChanged<int>? onItemPressed;

  /// Layout.
  final NativeCarouselStyle style;

  /// Height.
  final double height;

  /// Preferred item width.
  final double itemWidth;

  /// Space between items.
  final double spacing;

  /// Item corner radius.
  final double cornerRadius;

  /// Space before the first and after the last item.
  final double contentInset;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: host(
      componentId: NativeComponentIds.carousel,
      props: WireCarouselProps(
        kind: WireCarouselKind.values.byName(style.name),
        height: height,
        itemWidth: itemWidth,
        spacing: spacing,
        cornerRadius: cornerRadius,
        contentInset: contentInset,
        items: <WireCarouselItem>[
          for (final item in items)
            WireCarouselItem(
              image: item.image == null ? null : wireImageSource(item.image!),
              title: item.title,
              subtitle: item.subtitle,
              semanticLabel: item.semanticLabel,
              colorArgb: item.color?.toARGB32(),
            ),
        ],
      ),
      onEvent: (payload) {
        if (payload is! WireItemPressedEvent) return;
        if (payload.index < 0 || payload.index >= items.length) return;
        onItemPressed?.call(payload.index);
      },
      gestures: horizontalDragGestures,
      fillWidth: true,
      fillHeight: true,
      estimateSize: (_) => Size(360, height),
      fallback: (_) => ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (final (i, item) in items.indexed)
            SizedBox(
              width: itemWidth,
              child: fallbackTap(
                item.title ?? item.semanticLabel ?? '',
                onTap: () => onItemPressed?.call(i),
              ),
            ),
        ],
      ),
    ),
  );
}
