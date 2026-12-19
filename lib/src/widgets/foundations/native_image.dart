import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';

/// Where native code loads an image from.
@immutable
class NativeImageSource {
  const NativeImageSource._(this._kind, {this.path, this.bytes});

  /// A bundled Flutter asset. For an asset of a package, pass [package].
  factory NativeImageSource.asset(String name, {String? package}) =>
      NativeImageSource._(
        WireImageKind.asset,
        path: package == null ? name : 'packages/$package/$name',
      );

  /// An `http` or `https` URL.
  const NativeImageSource.network(String url)
    : this._(WireImageKind.network, path: url);

  /// An absolute path to a file the app can read.
  const NativeImageSource.file(String path)
    : this._(WireImageKind.file, path: path);

  /// Encoded image bytes, at most 2 MiB.
  const NativeImageSource.memory(Uint8List bytes)
    : this._(WireImageKind.memory, bytes: bytes);

  final WireImageKind _kind;

  /// Asset name, URL, or file path.
  final String? path;

  /// Encoded bytes.
  final Uint8List? bytes;
}

/// Maps an image source to its wire form.
WireImageSource wireImageSource(NativeImageSource source) =>
    WireImageSource(kind: source._kind, path: source.path, bytes: source.bytes);

/// How an image fills its box.
enum NativeImageFit {
  /// Whole image visible.
  contain,

  /// Box covered, edges cropped.
  cover,

  /// Stretched to the box.
  fill,
}

/// Image loaded, cached, and drawn natively.
class NativeImage extends NativeComponentWidget {
  /// Creates an image. [width] and [height] fix its size; without them the
  /// parent must bound it.
  const NativeImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = NativeImageFit.cover,
    this.cornerRadius = 0,
    this.tint,
    this.semanticLabel,
    this.onLoaded,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Image source.
  final NativeImageSource source;

  /// Fixed width.
  final double? width;

  /// Fixed height.
  final double? height;

  /// How the image fills its box.
  final NativeImageFit fit;

  /// Corner radius.
  final double cornerRadius;

  /// Draws the image as a template in this color.
  final Color? tint;

  /// Accessibility label. Without one the image is decorative.
  final String? semanticLabel;

  /// Called with whether loading succeeded.
  final ValueChanged<bool>? onLoaded;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: host(
      componentId: NativeComponentIds.image,
      semanticLabel: semanticLabel,
      props: WireImageProps(
        source: wireImageSource(source),
        fit: WireImageFit.values.byName(fit.name),
        cornerRadius: cornerRadius,
        tintArgb: tint?.toARGB32(),
      ),
      onEvent: (payload) {
        if (payload is WireImageEvent) onLoaded?.call(payload.loaded);
      },
      passive: true,
      fillWidth: true,
      fillHeight: true,
      estimateSize: (_) => Size(width ?? 100, height ?? 100),
      fallback: (_) => Semantics(
        label: semanticLabel,
        image: true,
        child: ColoredBox(
          color: const Color(0x1F8E8E93),
          child: SizedBox(width: width, height: height),
        ),
      ),
    ),
  );
}
