import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/testing.dart' show NativeBridgeScope;

import 'src/catalog_model.dart';
import 'src/pages/root_tabs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const NativeUiExampleApp());
}

/// Interactive catalog of every `native_ui_kit` component.
class NativeUiExampleApp extends StatefulWidget {
  /// Creates the app. Tests pass a fake [bridge].
  const NativeUiExampleApp({super.key, this.bridge});

  /// Replaces the real native side in tests.
  final NativePlatformBridge? bridge;

  @override
  State<NativeUiExampleApp> createState() => _NativeUiExampleAppState();
}

class _NativeUiExampleAppState extends State<NativeUiExampleApp> {
  late final CatalogModel _model = CatalogModel(bridge: widget.bridge);

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  /// Theme, colors, and overrides above every route.
  Widget _scope(BuildContext context, Widget? navigator) {
    final model = CatalogScope.of(context);
    final scale = kTextSizes[model.textSize];
    final media = MediaQuery.of(context);
    Widget child = NativeTheme(
      data: model.theme,
      child: NativeColorScope(child: navigator!),
    );
    final bridge = widget.bridge;
    if (bridge != null) child = NativeBridgeScope(bridge: bridge, child: child);
    return Directionality(
      textDirection: model.direction ?? Directionality.of(context),
      child: MediaQuery(
        data: scale == null
            ? media
            : media.copyWith(textScaler: TextScaler.linear(scale)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CatalogScope(
    model: _model,
    child: WidgetsApp(
      title: 'native_ui_kit',
      color: const Color(0xFF007AFF),
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) =>
          NativePageRoute<T>(settings: settings, builder: builder),
      builder: (context, child) => ScrollConfiguration(
        behavior: const _PlatformScrollBehavior(),
        child: Builder(builder: (context) => _scope(context, child)),
      ),
      home: const CatalogShell(),
    ),
  );
}

/// Android 12 and later stretch at the end of a list; `WidgetsApp` on its own
/// still draws the older glow.
class _PlatformScrollBehavior extends ScrollBehavior {
  const _PlatformScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => getPlatform(context) == TargetPlatform.android
      ? StretchingOverscrollIndicator(
          axisDirection: details.direction,
          child: child,
        )
      : child;
}

const List<({String title, NativeIconToken icon, Widget page})> _tabs = [
  (title: 'Components', icon: NativeIconToken.home, page: ComponentsTab()),
  (title: 'Foundations', icon: NativeIconToken.star, page: FoundationsTab()),
  (title: 'Settings', icon: NativeIconToken.settings, page: SettingsTab()),
  (title: 'Search', icon: NativeIconToken.search, page: SearchTab()),
];

/// Bottom navigation where every tab keeps its own page history.
class CatalogShell extends StatefulWidget {
  /// Creates the shell.
  const CatalogShell({super.key});

  @override
  State<CatalogShell> createState() => _CatalogShellState();
}

class _CatalogShellState extends State<CatalogShell> {
  final List<GlobalKey<NavigatorState>> _navigators =
      List<GlobalKey<NavigatorState>>.generate(
        _tabs.length,
        (_) => GlobalKey<NavigatorState>(),
      );
  final Set<int> _visited = <int>{0};
  int _tab = 0;

  void _select(int index) {
    if (index == _tab) {
      _reselect(_navigators[index].currentState);
      return;
    }
    setState(() {
      _visited.add(index);
      _tab = index;
    });
  }

  /// Both platforms go back to the tab's first page, then to its top.
  void _reselect(NavigatorState? navigator) {
    if (navigator == null) return;
    Route<dynamic>? top;
    navigator.popUntil((route) {
      top ??= route;
      return true;
    });
    if (!(top?.isFirst ?? false)) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    final page = (top! as ModalRoute<dynamic>).subtreeContext;
    if (page == null) return;
    final controller = PrimaryScrollController.maybeOf(page);
    if (controller == null || !controller.hasClients) return;
    controller.animateTo(
      0,
      duration: NativeMotion.medium,
      curve: NativeMotion.standard,
    );
  }

  Widget _buildTab(int index) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    return TickerMode(
      enabled: index == _tab,
      // Sends the Android back button to the visible tab's pages.
      child: NavigatorPopHandler(
        enabled: index == _tab,
        onPopWithResult: (_) => _navigators[index].currentState?.maybePop(),
        child: Navigator(
          key: _navigators[index],
          onGenerateRoute: (settings) => NativePageRoute<void>(
            settings: settings,
            builder: (_) => _tabs[index].page,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => NativeScaffold(
    backgroundColor: NativeColors.of(context).groupedBackground,
    // Keeps pages clear of the notch and the side buttons in landscape.
    body: SafeArea(
      top: false,
      bottom: false,
      child: IndexedStack(
        index: _tab,
        sizing: StackFit.expand,
        children: List<Widget>.generate(_tabs.length, _buildTab),
      ),
    ),
    bottomBar: NativeNavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: _select,
      testId: 'shell_navigation_bar',
      onDiagnostics: CatalogScope.of(context).record,
      destinations: <NativeNavigationDestination>[
        for (final tab in _tabs)
          NativeNavigationDestination(
            icon: tab.icon,
            label: tab.title,
            isSearch:
                tab.icon == NativeIconToken.search &&
                defaultTargetPlatform == TargetPlatform.iOS,
          ),
      ],
    ),
  );
}
