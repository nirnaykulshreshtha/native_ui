import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';

/// Dialogs, sheets, and short messages.
final List<CatalogEntry> overlayEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'dialog',
    title: 'Dialog',
    icon: NativeIconToken.warning,
    summary: 'Asks for a decision before anything else can happen.',
    ios: 'UIAlertController',
    android: 'Compose AlertDialog',
    keywords: 'alert confirm',
    code: '''final delete = await showNativeDialog<bool>(
  context: context,
  title: 'Delete this trip?',
  message: 'This cannot be undone.',
  actions: const [
    NativeDialogAction(label: 'Cancel', isCancel: true),
    NativeDialogAction(label: 'Delete', value: true, destructive: true),
  ],
);''',
    demo: (d) {
      final icon = !isIos && d.flag('Icon');
      final button = NativeButton(
        label: 'Delete trip',
        variant: NativeButtonVariant.filled,
        testId: 'open_dialog',
        onPressed: () async {
          final delete = await showNativeDialog<bool>(
            context: d.context,
            title: 'Delete this trip?',
            message: 'This cannot be undone.',
            android: icon
                ? const NativeDialogAndroidOptions(icon: NativeIconToken.delete)
                : null,
            actions: const <NativeDialogAction<bool>>[
              NativeDialogAction<bool>(label: 'Cancel', isCancel: true),
              NativeDialogAction<bool>(
                label: 'Delete',
                value: true,
                destructive: true,
              ),
            ],
          );
          d.event((delete ?? false) ? 'Deleted' : 'Kept');
        },
      );
      d.eventRow();
      return button;
    },
  ),
  CatalogEntry(
    id: 'action_sheet',
    title: 'Action Sheet',
    icon: NativeIconToken.list,
    summary: 'Offers a few actions from the bottom of the screen.',
    ios: 'UIAlertController with the action sheet style',
    android: 'Compose ModalBottomSheet with action rows',
    code: '''final source = await showNativeActionSheet<String>(
  context: context,
  title: 'Add a photo',
  actions: const [
    NativeDialogAction(label: 'Take Photo', value: 'camera'),
    NativeDialogAction(label: 'Choose Photo', value: 'library'),
    NativeDialogAction(label: 'Cancel', isCancel: true),
  ],
);''',
    demo: (d) {
      d.eventRow();
      return NativeButton(
        label: 'Add a photo',
        variant: NativeButtonVariant.filled,
        onPressed: () async {
          final source = await showNativeActionSheet<String>(
            context: d.context,
            title: 'Add a photo',
            actions: const <NativeDialogAction<String>>[
              NativeDialogAction<String>(
                label: 'Take Photo',
                value: 'Take Photo',
              ),
              NativeDialogAction<String>(
                label: 'Choose Photo',
                value: 'Choose Photo',
              ),
              NativeDialogAction<String>(label: 'Cancel', isCancel: true),
            ],
          );
          d.event(source ?? 'Cancelled');
        },
      );
    },
  ),
  CatalogEntry(
    id: 'bottom_sheet',
    title: 'Bottom Sheet',
    icon: NativeIconToken.chevronUp,
    summary: 'Flutter content on a native sheet that can rest at set heights.',
    ios: 'Native sheet surface behind Flutter content',
    android: 'Compose sheet surface behind Flutter content',
    needs: kGlassNeeds,
    keywords: 'modal detents',
    code: '''showNativeBottomSheet<void>(
  context: context,
  detents: const [0.5, 0.9],
  builder: (context) => const TripDetails(),
);''',
    demo: (d) {
      final detents = d.flag('Two heights', initial: true);
      final dismissible = d.flag('Can be dismissed', initial: true);
      return NativeButton(
        label: 'Open sheet',
        variant: NativeButtonVariant.filled,
        testId: 'open_sheet',
        onPressed: () => showNativeBottomSheet<void>(
          context: d.context,
          detents: detents ? const <double>[0.4, 0.9] : null,
          dismissible: dismissible,
          builder: (context) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 16,
              children: <Widget>[
                Text(
                  'Drag the sheet up or down',
                  style: NativeTypography.of(context, NativeTextRole.title),
                ),
                NativeButton(
                  label: 'Close',
                  variant: NativeButtonVariant.filled,
                  testId: 'close_sheet',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'popover',
    title: 'Popover',
    icon: NativeIconToken.info,
    summary: 'Flutter content on a small native panel next to a control.',
    ios: 'Liquid Glass panel',
    android: 'Compose surface',
    needs: kGlassNeeds,
    code: '''showNativePopover<void>(
  context: buttonContext,
  builder: (context) => const Text('Saved 5 minutes ago'),
);''',
    demo: (d) => Builder(
      builder: (context) => NativeButton(
        label: 'Sync status',
        variant: NativeButtonVariant.filled,
        onPressed: () => showNativePopover<void>(
          context: context,
          builder: (context) => Text(
            'Saved 5 minutes ago. Everything is up to date.',
            style: NativeTypography.of(context, NativeTextRole.body),
          ),
        ),
      ),
    ),
  ),
  CatalogEntry(
    id: 'snackbar',
    title: 'Snackbar',
    icon: NativeIconToken.mail,
    summary: 'A short message that goes away by itself.',
    ios: 'Floating Liquid Glass capsule',
    android: 'Compose Snackbar',
    needs: kGlassNeeds,
    keywords: 'toast',
    code: '''showNativeSnackbar(
  context: context,
  message: 'Trip archived',
  actionLabel: 'Undo',
  onAction: undo,
);''',
    demo: (d) {
      final action = d.flag('Undo action', initial: true);
      d.eventRow();
      return NativeButton(
        label: 'Archive trip',
        variant: NativeButtonVariant.filled,
        testId: 'open_snackbar',
        onPressed: () => showNativeSnackbar(
          context: d.context,
          message: 'Trip archived',
          actionLabel: action ? 'Undo' : null,
          onAction: action ? () => d.event('Undo') : null,
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'tooltip',
    title: 'Tooltip',
    icon: NativeIconToken.info,
    summary: 'Hold a control to see what it does.',
    ios: 'Small system panel',
    android: 'Compose plain tooltip surface',
    code: '''NativeTooltip(
  message: 'Add to favorites',
  child: const FavoriteIcon(),
)''',
    demo: (d) => NativeTooltip(
      message: 'Add to favorites',
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Hold here', style: d.bodyStyle),
      ),
    ),
  ),
];
