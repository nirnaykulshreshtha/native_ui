import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../platform/scroll_under_scope.dart';
import '../../tokens/native_bar_items.dart';
import '../../tokens/native_tokens.dart';

/// App bar size and title placement.
enum NativeAppBarVariant {
  /// Small bar. The title is centered on iOS and leading on Android.
  standard,

  /// Small bar with a centered title on both platforms.
  centered,

  /// Two-row bar (`MediumFlexibleTopAppBar`); a large title on iOS.
  medium,

  /// Large two-row bar (`LargeFlexibleTopAppBar`); a large title on iOS.
  large,
}

/// Native top bar: `UINavigationBar` on iOS (Liquid Glass buttons on iOS 26+),
/// a Material 3 top app bar on Android.
///
/// Works as `Scaffold.appBar`. It extends behind the status bar by itself.
class NativeAppBar extends NativeComponentWidget
    implements PreferredSizeWidget {
  /// Creates an app bar.
  const NativeAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.backLabel,
    this.actions = const <NativeBarItem>[],
    this.variant = NativeAppBarVariant.standard,
    this.backgroundColor,
    this.transparent = false,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Title text.
  final String title;

  /// Secondary text under the title.
  final String? subtitle;

  /// Leading action. When null, a back button appears on pages that can be
  /// popped; see [automaticallyImplyLeading].
  final NativeBarItem? leading;

  /// Whether to show a back button when [leading] is null and the page can be
  /// popped. Full-screen dialogs get a close button instead.
  final bool automaticallyImplyLeading;

  /// What screen readers say for the automatic back or close button. Pass a
  /// translated string; the default is English.
  final String? backLabel;

  /// Trailing actions in reading order.
  final List<NativeBarItem> actions;

  /// Size and title placement.
  final NativeAppBarVariant variant;

  /// Bar background override.
  final Color? backgroundColor;

  /// Whether the bar draws no background, letting content show behind it.
  final bool transparent;

  bool get _isTall =>
      variant == NativeAppBarVariant.medium ||
      variant == NativeAppBarVariant.large;

  /// How much shorter a tall bar gets while the body scrolls. On iOS it follows
  /// the content, like `UINavigationController`; Android animates it.
  double get collapsibleHeight =>
      _isTall && defaultTargetPlatform == TargetPlatform.iOS
      ? preferredSize.height - collapsedHeight
      : 0;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Height once a tall bar has collapsed.
  static double get collapsedHeight => _isAndroid ? 64 : 54;

  NativeBarItem? _resolveLeading(BuildContext context) {
    if (leading != null || !automaticallyImplyLeading) return leading;
    final route = ModalRoute.of(context);
    if (route == null || !route.impliesAppBarDismissal) return null;
    final closes = route is PageRoute && route.fullscreenDialog;
    return NativeBarItem(
      icon: closes
          ? NativeIconToken.close
          : _isAndroid
          ? NativeIconToken.arrowBack
          : NativeIconToken.chevronBack,
      semanticLabel: backLabel ?? (closes ? 'Close' : 'Back'),
      onPressed: () => Navigator.maybePop(context),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
    defaultTargetPlatform == TargetPlatform.android
        ? switch (variant) {
            NativeAppBarVariant.medium => subtitle == null ? 112 : 136,
            NativeAppBarVariant.large => subtitle == null ? 120 : 152,
            _ => 64,
          }
        : _isTall
        ? 106
        : 54,
  );

  void _onEvent(WireEventPayload payload, NativeBarItem? leading) {
    if (payload is! WireItemPressedEvent) return;
    final index = payload.index;
    final item = index == -1
        ? leading
        : index >= 0 && index < actions.length
        ? actions[index]
        : null;
    if (item != null && item.enabled) item.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final scope = ScrollUnderScope.maybeOf(context);
    final scrolled = scope?.scrolled ?? false;
    final leading = _resolveLeading(context);
    final height =
        (scrolled && _isTall ? collapsedHeight : preferredSize.height) +
        topInset;
    final bar = host(
      componentId: NativeComponentIds.appBar,
      props: WireAppBarProps(
        title: title,
        subtitle: subtitle,
        leading: leading == null ? null : wireBarItem(leading),
        actions: actions.map(wireBarItem).toList(),
        variant: WireAppBarVariant.values.byName(variant.name),
        topInset: topInset,
        transparent: transparent,
        scrolled: scrolled,
        backgroundArgb: backgroundColor?.toARGB32(),
      ),
      onEvent: (payload) => _onEvent(payload, leading),
      fillWidth: true,
      fillHeight: true,
      estimateSize: (_) => Size(360, height),
      fallback: (_) => Padding(
        padding: EdgeInsets.only(top: topInset, left: 16, right: 16),
        child: Row(
          children: <Widget>[
            if (leading != null)
              fallbackItems(
                labels: <String>[_labelOf(leading)],
                onTap: (_) => leading.onPressed?.call(),
              ),
            Expanded(child: Text(title, textAlign: TextAlign.center)),
            fallbackItems(
              labels: actions.map(_labelOf).toList(),
              onTap: (i) => actions[i].onPressed?.call(),
            ),
          ],
        ),
      ),
    );
    final offset = scope?.offset;
    if (offset != null && collapsibleHeight > 0) {
      final full = preferredSize.height + topInset;
      return ValueListenableBuilder<double>(
        valueListenable: offset,
        builder: (context, value, child) => SizedBox(
          height: full - value.clamp(0, collapsibleHeight),
          child: child,
        ),
        child: bar,
      );
    }
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: height,
      child: bar,
    );
  }
}

String _labelOf(NativeBarItem item) =>
    item.semanticLabel ?? item.label ?? item.icon!.name;
