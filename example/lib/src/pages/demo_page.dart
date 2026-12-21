import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';
import '../demo.dart';
import 'catalog_page.dart';
import 'code_sheet.dart';

/// Live demo of one entry, followed by the options that change it.
class DemoPage extends StatefulWidget {
  /// Creates the page of [entry].
  const DemoPage({super.key, required this.entry});

  /// The entry to show.
  final CatalogEntry entry;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  late final Demo _demo = Demo(() {
    if (mounted) setState(() {});
  });

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    // The demo declares its options while it builds.
    _demo.begin(context);
    final demo = entry.demo(_demo);
    final colors = NativeColors.of(context);
    final caption = NativeTypography.of(context, NativeTextRole.label);
    return CatalogPage(
      key: ValueKey<String>('page_${entry.id}'),
      title: entry.title,
      actions: <NativeBarItem>[
        NativeBarItem(
          label: 'Code',
          onPressed: () => showCodeSheet(context, entry),
        ),
      ],
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: colors.separator, width: 0.5),
              borderRadius: BorderRadius.circular(NativeShapes.large),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(NativeShapes.large),
              child: ColoredBox(
                color: colors.background,
                // The demo is not at a screen edge, so bars need no safe area.
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: true,
                  child: entry.edgeToEdge
                      ? demo
                      : Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 24,
                          ),
                          child: Center(child: demo),
                        ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 10, 32, 8),
          child: Text(
            entry.summary,
            style: caption.copyWith(color: colors.secondaryLabel),
          ),
        ),
        for (final MapEntry(:key, :value) in _demo.options.entries)
          NativeSection(
            key: ValueKey<String>('options_$key'),
            header: key,
            rows: value,
            testId: 'options_$key',
          ),
      ],
    );
  }
}
