/// Major wire protocol version. Incompatible changes must increment this.
const int kNativeUiProtocolMajor = 2;

/// Minor wire protocol version. Additive compatible extensions increment this.
const int kNativeUiProtocolMinor = 0;

/// Platform view registration identifier shared by every native component.
const String kNativeUiViewType = 'dev.nativeui.native_ui_kit/view';

/// Maximum allowed label/accessibility text length accepted across the bridge.
const int kNativeUiMaxTextLength = 16384;
