import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_model.dart';

/// Page with a native app bar over a scrolling list.
class CatalogPage extends StatelessWidget {
  /// Creates a page.
  const CatalogPage({
    super.key,
    required this.title,
    required this.children,
    this.variant = NativeAppBarVariant.standard,
    this.actions = const <NativeBarItem>[],
  });

  /// App bar title.
  final String title;

  /// App bar kind.
  final NativeAppBarVariant variant;

  /// App bar actions.
  final List<NativeBarItem> actions;

  /// List content.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => NativeScaffold(
    backgroundColor: NativeColors.of(context).groupedBackground,
    appBar: NativeAppBar(
      title: title,
      variant: variant,
      actions: actions,
      testId: 'app_bar_$title',
      onDiagnostics: CatalogScope.of(context).record,
    ),
    body: Builder(
      builder: (context) => ListView(
        key: PageStorageKey<String>(title),
        padding: EdgeInsets.only(
          top: 8 + MediaQuery.paddingOf(context).top,
          bottom: 24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: children,
      ),
    ),
  );
}

/// Opens [page] with the platform's page transition.
Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context)
        .push(NativePageRoute<void>(builder: (context) => page));
