import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../bridge/wire_mapper.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';
import 'native_foundations.dart';

/// Run of text with its own style.
@immutable
class NativeTextSpan {
  /// Creates a run.
  const NativeTextSpan(
    this.text, {
    this.color,
    this.fontSize,
    this.fontWeight,
    this.italic = false,
    this.underline = false,
    this.strikethrough = false,
    this.onTap,
  });

  /// Text.
  final String text;

  /// Color override.
  final Color? color;

  /// Size override; still scales with the user's font size.
  final double? fontSize;

  /// Weight override.
  final NativeFontWeight? fontWeight;

  /// Italic text.
  final bool italic;

  /// Underlined text.
  final bool underline;

  /// Struck-through text.
  final bool strikethrough;

  /// Makes the run a link.
  final VoidCallback? onTap;
}

/// Text with mixed styles and links, drawn natively.
class NativeRichText extends NativeComponentWidget {
  /// Creates rich text.
  const NativeRichText({
    super.key,
    required this.spans,
    this.role = NativeTextRole.body,
    this.align = TextAlign.start,
    this.maxLines,
    super.testId,
    super.policy,
  });

  /// Runs in reading order.
  final List<NativeTextSpan> spans;

  /// Base role.
  final NativeTextRole role;

  /// Alignment: start, center, or end.
  final TextAlign align;

  /// Maximum number of lines.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final text = spans.map((s) => s.text).join();
    return host(
      componentId: NativeComponentIds.richText,
      props: WireRichTextProps(
        role: WireTextRole.values.byName(role.name),
        align: switch (align) {
          TextAlign.center => WireTextAlign.center,
          TextAlign.end => WireTextAlign.end,
          _ => WireTextAlign.start,
        },
        maxLines: maxLines,
        spans: <WireTextSpan>[
          for (final span in spans)
            WireTextSpan(
              text: span.text,
              colorArgb: span.color?.toARGB32(),
              fontSize: span.fontSize,
              fontWeight: span.fontWeight == null
                  ? null
                  : WireMapper.mapFontWeight(span.fontWeight!),
              italic: span.italic,
              underline: span.underline,
              strikethrough: span.strikethrough,
              tappable: span.onTap != null,
            ),
        ],
      ),
      onEvent: spans.every((s) => s.onTap == null)
          ? null
          : (payload) {
              if (payload is! WireItemPressedEvent) return;
              if (payload.index < 0 || payload.index >= spans.length) return;
              spans[payload.index].onTap?.call();
            },
      stretchWidth: true,
      estimateSize: (scale) =>
          Size((text.length * 9.0 * scale).clamp(8, 360), 22 * scale),
      fallback: (_) => Wrap(
        children: <Widget>[
          for (final span in spans)
            span.onTap == null
                ? Text(span.text)
                : fallbackTap(span.text, onTap: span.onTap),
        ],
      ),
    );
  }
}
