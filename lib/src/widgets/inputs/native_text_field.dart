import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../fallback/fallback_policy.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';

/// Visual style of a text field.
enum NativeTextFieldStyle {
  /// Rounded field on iOS, outlined on Android.
  automatic,

  /// Outline.
  outlined,

  /// Filled background.
  filled,

  /// No decoration.
  plain,
}

/// Software keyboard layout.
enum NativeKeyboardType {
  /// Letters.
  text,

  /// Email address.
  email,

  /// Whole numbers.
  number,

  /// Decimal numbers.
  decimal,

  /// Phone number.
  phone,

  /// Web address.
  url,
}

/// Action of the keyboard's return key.
enum NativeInputAction {
  /// Finish editing.
  done,

  /// Move to the next field.
  next,

  /// Search.
  search,

  /// Send.
  send,

  /// Go.
  go,

  /// Insert a line break.
  newline,
}

/// Automatic capitalization.
enum NativeCapitalization {
  /// None.
  none,

  /// Every word.
  words,

  /// Every sentence.
  sentences,

  /// Every letter.
  characters,
}

/// Native text input: SwiftUI `TextField` or `SecureField`, Material 3 text
/// fields on Android.
///
/// The platform edits the text, so the cursor, selection, and unfinished
/// composition survive rebuilds. Update [value] in [onChanged].
class NativeTextField extends StatefulWidget {
  /// Creates a single-line field. A null [onChanged] disables it.
  const NativeTextField({
    super.key,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.prefix,
    this.suffix,
    this.leadingIcon,
    this.trailingIcon,
    this.secure = false,
    this.readOnly = false,
    this.autocorrect = true,
    this.style = NativeTextFieldStyle.automatic,
    this.keyboardType = NativeKeyboardType.text,
    this.inputAction = NativeInputAction.done,
    this.capitalization = NativeCapitalization.sentences,
    this.maxLength,
    this.color,
    this.focusNode,
    this.testId,
    this.policy = NativeRenderPolicy.nativePreferred,
  }) : _kind = WireTextFieldKind.field,
       minLines = 1,
       maxLines = 1;

  const NativeTextField._({
    super.key,
    required this.value,
    required this.onChanged,
    required this._kind,
    this.onSubmitted,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.leadingIcon,
    this.autocorrect = true,
    this.inputAction = NativeInputAction.done,
    this.capitalization = NativeCapitalization.sentences,
    this.maxLength,
    this.minLines = 1,
    this.maxLines = 1,
    this.focusNode,
    this.testId,
    this.policy = NativeRenderPolicy.nativePreferred,
  }) : prefix = null,
       suffix = null,
       trailingIcon = null,
       secure = false,
       readOnly = false,
       color = null,
       style = NativeTextFieldStyle.automatic,
       keyboardType = NativeKeyboardType.text;

  final WireTextFieldKind _kind;

  /// Text, owned by the app.
  final String value;

  /// Called after every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the return key finishes editing.
  final ValueChanged<String>? onSubmitted;

  /// Field label.
  final String? label;

  /// Text while empty.
  final String? placeholder;

  /// Text below the field.
  final String? helperText;

  /// Error below the field; replaces [helperText].
  final String? errorText;

  /// Fixed text before the value.
  final String? prefix;

  /// Fixed text after the value.
  final String? suffix;

  /// Leading icon.
  final NativeIconToken? leadingIcon;

  /// Trailing icon.
  final NativeIconToken? trailingIcon;

  /// Hides the text, for passwords.
  final bool secure;

  /// Shows the text without allowing edits.
  final bool readOnly;

  /// Whether the keyboard corrects spelling.
  final bool autocorrect;

  /// Visual style.
  final NativeTextFieldStyle style;

  /// Keyboard layout.
  final NativeKeyboardType keyboardType;

  /// Return key action.
  final NativeInputAction inputAction;

  /// Automatic capitalization.
  final NativeCapitalization capitalization;

  /// Longest allowed text, in characters.
  final int? maxLength;

  /// Fewest visible lines.
  final int minLines;

  /// Most visible lines before the field scrolls.
  final int maxLines;

  /// Accent color.
  final Color? color;

  /// Controls and observes focus.
  final FocusNode? focusNode;

  /// UI test identifier.
  final String? testId;

  /// Policy controlling native rendering vs fallback.
  final NativeRenderPolicy policy;

  @override
  State<NativeTextField> createState() => _NativeTextFieldState();
}

class _NativeTextFieldState extends State<NativeTextField>
    with WidgetsBindingObserver {
  FocusNode? _ownNode;

  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _node.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(NativeTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownNode)?.removeListener(_onFocusChanged);
      _node.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _node.removeListener(_onFocusChanged);
    _ownNode?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// Keeps the field visible while the keyboard opens.
  @override
  void didChangeMetrics() {
    if (!_node.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_node.hasFocus) return;
      if (Scrollable.maybeOf(context) == null) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _onEvent(WireEventPayload payload) {
    switch (payload) {
      case WireTextChangedEvent(:final text):
        widget.onChanged?.call(text);
      case WireTextSubmittedEvent(:final text):
        widget.onSubmitted?.call(text);
        if (widget.inputAction == NativeInputAction.next) _node.nextFocus();
      case WireFocusEvent(:final focused):
        if (focused) {
          // The platform view's own focus node may already hold focus.
          if (!_node.hasFocus) _node.requestFocus();
        } else if (_node.hasFocus) {
          _node.unfocus();
        }
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    descendantsAreTraversable: false,
    child: TapRegion(
      groupId: NativeTextField,
      onTapOutside: _node.hasFocus ? (_) => _node.unfocus() : null,
      child: _TextFieldHost(
        widget: widget,
        focused: _node.hasFocus,
        onEvent: _onEvent,
      ),
    ),
  );
}

class _TextFieldHost extends NativeComponentWidget {
  _TextFieldHost({
    required this.widget,
    required this.focused,
    required this.onEvent,
  }) : super(testId: widget.testId, policy: widget.policy);

  final NativeTextField widget;
  final bool focused;
  final ValueChanged<WireEventPayload> onEvent;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return host(
      componentId: NativeComponentIds.textField,
      props: WireTextFieldProps(
        kind: w._kind,
        style: WireTextFieldStyle.values.byName(w.style.name),
        text: w.value,
        label: w.label,
        placeholder: w.placeholder,
        helperText: w.helperText,
        errorText: w.errorText,
        prefix: w.prefix,
        suffix: w.suffix,
        leadingIcon: wireIcon(w.leadingIcon),
        trailingIcon: wireIcon(w.trailingIcon),
        secure: w.secure,
        readOnly: w.readOnly,
        autocorrect: w.autocorrect,
        keyboardType: WireKeyboardType.values.byName(w.keyboardType.name),
        inputAction: WireInputAction.values.byName(w.inputAction.name),
        capitalization: WireCapitalization.values.byName(w.capitalization.name),
        maxLength: w.maxLength,
        minLines: w.minLines,
        maxLines: w.maxLines,
        focused: focused,
        tintArgb: w.color?.toARGB32(),
      ),
      controlled: true,
      passive: false,
      onEvent: w.onChanged == null ? null : onEvent,
      fillWidth: true,
      estimateSize: (scale) {
        final note = w.helperText ?? w.errorText;
        return Size(
          320,
          ((note == null ? 56 : 80) + (w.minLines - 1) * 24) * scale,
        );
      },
      fallback: (_) => _FallbackField(widget: w),
    );
  }
}

class _FallbackField extends StatefulWidget {
  const _FallbackField({required this.widget});

  final NativeTextField widget;

  @override
  State<_FallbackField> createState() => _FallbackFieldState();
}

class _FallbackFieldState extends State<_FallbackField> {
  late final _controller = TextEditingController(text: widget.widget.value);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(_FallbackField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.widget.value) {
      _controller.text = widget.widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (w.label != null) Text(w.label!),
        EditableText(
          controller: _controller,
          focusNode: _focus,
          obscureText: w.secure,
          readOnly: w.readOnly || w.onChanged == null,
          maxLines: w.secure ? 1 : w.maxLines,
          minLines: w.secure ? null : w.minLines,
          style: DefaultTextStyle.of(context).style,
          cursorColor: const Color(0xFF007AFF),
          backgroundCursorColor: const Color(0x1F8E8E93),
          onChanged: w.onChanged,
          onSubmitted: w.onSubmitted,
        ),
        if (w.errorText ?? w.helperText case final text?) Text(text),
      ],
    );
  }
}

/// Search field with a clear button.
class NativeSearchBar extends NativeTextField {
  /// Creates a search bar. A null [onChanged] disables it.
  const NativeSearchBar({
    super.key,
    required super.value,
    required super.onChanged,
    super.onSubmitted,
    super.placeholder,
    super.focusNode,
    super.testId,
    super.policy,
  }) : super._(
         kind: WireTextFieldKind.search,
         inputAction: NativeInputAction.search,
         capitalization: NativeCapitalization.none,
         autocorrect: false,
       );
}

/// Multi-line text input that grows with its content.
class NativeTextEditor extends NativeTextField {
  /// Creates a text editor. A null [onChanged] disables it.
  const NativeTextEditor({
    super.key,
    required super.value,
    required super.onChanged,
    super.label,
    super.placeholder,
    super.helperText,
    super.errorText,
    super.autocorrect,
    super.capitalization,
    super.maxLength,
    super.minLines = 3,
    super.maxLines = 8,
    super.focusNode,
    super.testId,
    super.policy,
  }) : super._(
         kind: WireTextFieldKind.editor,
         inputAction: NativeInputAction.newline,
       );
}
