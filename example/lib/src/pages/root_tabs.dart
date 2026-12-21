import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog.dart';
import '../catalog_entry.dart';
import '../catalog_model.dart';
import '../demo.dart';
import 'catalog_page.dart';
import 'demo_page.dart';
import 'developer_page.dart';

NativeSection _entries(BuildContext context, CatalogGroup group) =>
    NativeSection(
      key: ValueKey<String>('group_${group.title}'),
      header: group.title,
      rows: <NativeListRow>[
        for (final entry in group.entries)
          NativeListRow(
            title: entry.title,
            icon: entry.icon,
            iconColor: NativeColors.of(context).accent,
            accessory: NativeListAccessory.disclosure,
            onTap: () => openPage(context, DemoPage(entry: entry)),
          ),
      ],
    );

/// Every component, grouped.
class ComponentsTab extends StatelessWidget {
  /// Creates the tab.
  const ComponentsTab({super.key});

  @override
  Widget build(BuildContext context) => CatalogPage(
    title: 'Components',
    variant: NativeAppBarVariant.large,
    children: <Widget>[
      for (final group in kComponentGroups) _entries(context, group),
    ],
  );
}

/// Theme, tokens, and system behavior.
class FoundationsTab extends StatelessWidget {
  /// Creates the tab.
  const FoundationsTab({super.key});

  @override
  Widget build(BuildContext context) => CatalogPage(
    title: 'Foundations',
    variant: NativeAppBarVariant.large,
    children: <Widget>[
      for (final group in kFoundationGroups) _entries(context, group),
    ],
  );
}

/// Native search over the whole catalog.
class SearchTab extends StatefulWidget {
  /// Creates the tab.
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final results = <CatalogGroup>[
      for (final group in kAllGroups)
        (
          title: group.title,
          entries: group.entries.where((e) => e.matches(query)).toList(),
        ),
    ].where((group) => group.entries.isNotEmpty);
    return CatalogPage(
      title: 'Search',
      variant: NativeAppBarVariant.large,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: NativeSearchBar(
            value: _query,
            placeholder: 'Components and foundations',
            onChanged: (value) => setState(() => _query = value),
            testId: 'catalog_search',
          ),
        ),
        if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.all(48),
            child: Text(
              'No results for “$_query”',
              textAlign: TextAlign.center,
              style: NativeTypography.of(
                context,
                NativeTextRole.body,
              ).copyWith(color: NativeColors.of(context).secondaryLabel),
            ),
          ),
        for (final group in results) _entries(context, group),
      ],
    );
  }
}

/// App-wide appearance and diagnostics.
class SettingsTab extends StatelessWidget {
  /// Creates the tab.
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final model = CatalogScope.of(context);
    return CatalogPage(
      title: 'Settings',
      variant: NativeAppBarVariant.large,
      children: <Widget>[
        NativeSection(
          header: 'Appearance',
          footer: 'Applies to this app only.',
          testId: 'settings_appearance',
          rows: <NativeListRow>[
            choiceRow<Brightness?>(
              context,
              title: 'Color scheme',
              icon: NativeIconToken.star,
              values: const <Brightness?>[
                null,
                Brightness.light,
                Brightness.dark,
              ],
              current: model.brightness,
              label: (v) => switch (v) {
                null => 'System',
                Brightness.light => 'Light',
                Brightness.dark => 'Dark',
              },
              onPick: (v) => model.update(() => model.brightness = v),
            ),
            choiceRow<String>(
              context,
              title: 'Accent color',
              icon: NativeIconToken.favorite,
              values: kAccents.keys.toList(),
              current: model.accent,
              label: (v) => v,
              onPick: (v) => model.update(() => model.accent = v),
            ),
            choiceRow<String>(
              context,
              title: 'Text size',
              icon: NativeIconToken.edit,
              values: kTextSizes.keys.toList(),
              current: model.textSize,
              label: (v) => v,
              onPick: (v) => model.update(() => model.textSize = v),
            ),
            choiceRow<TextDirection?>(
              context,
              title: 'Layout direction',
              icon: NativeIconToken.arrowForward,
              values: const <TextDirection?>[
                null,
                TextDirection.ltr,
                TextDirection.rtl,
              ],
              current: model.direction,
              label: (v) => switch (v) {
                null => 'System',
                TextDirection.ltr => 'Left to right',
                TextDirection.rtl => 'Right to left',
              },
              onPick: (v) => model.update(() => model.direction = v),
            ),
          ],
        ),
        NativeSection(
          header: 'Device',
          testId: 'settings_device',
          rows: <NativeListRow>[
            NativeListRow(
              title: 'What this device supports',
              icon: NativeIconToken.info,
              accessory: NativeListAccessory.disclosure,
              onTap: () => openPage(context, const CapabilitiesPage()),
            ),
            NativeListRow(
              title: 'Diagnostics',
              icon: NativeIconToken.warning,
              trailingText: '${model.diagnostics.length}',
              accessory: NativeListAccessory.disclosure,
              onTap: () => openPage(context, const DiagnosticsPage()),
            ),
          ],
        ),
        NativeSection(
          header: 'About',
          testId: 'settings_about',
          rows: <NativeListRow>[
            NativeListRow(
              title: 'About the developer',
              icon: NativeIconToken.account,
              accessory: NativeListAccessory.disclosure,
              onTap: () => openPage(context, const DeveloperPage()),
            ),
          ],
        ),
      ],
    );
  }
}

/// What the native backend reports.
class CapabilitiesPage extends StatelessWidget {
  /// Creates the page.
  const CapabilitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final caps = CatalogScope.of(context).capabilities;
    String yesNo(bool? value) => (value ?? false) ? 'Yes' : 'No';
    return CatalogPage(
      title: 'Device Support',
      children: <Widget>[
        NativeSection(
          header: 'Backend',
          rows: <NativeListRow>[
            NativeListRow(
              title: 'Drawn by',
              trailingText: caps?.backend.name ?? 'Checking',
            ),
            NativeListRow(title: 'OS', trailingText: caps?.osVersion ?? '–'),
            NativeListRow(
              title: 'Protocol',
              trailingText: caps == null
                  ? '–'
                  : '${caps.protocolMajor}.${caps.protocolMinor}',
            ),
            NativeListRow(
              title: 'Components',
              trailingText: '${caps?.supportedComponents.length ?? 0}',
            ),
          ],
        ),
        NativeSection(
          header: 'Features',
          rows: <NativeListRow>[
            NativeListRow(
              title: 'Liquid Glass',
              trailingText: yesNo(caps?.supportsLiquidGlass),
            ),
            NativeListRow(
              title: 'Material 3 Expressive',
              trailingText: yesNo(caps?.supportsMaterial3Expressive),
            ),
            NativeListRow(
              title: 'Wallpaper colors',
              trailingText: yesNo(caps?.supportsDynamicColor),
            ),
          ],
        ),
      ],
    );
  }
}

/// Warnings the native components reported.
class DiagnosticsPage extends StatelessWidget {
  /// Creates the page.
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final model = CatalogScope.of(context);
    return CatalogPage(
      title: 'Diagnostics',
      actions: <NativeBarItem>[
        if (model.diagnostics.isNotEmpty)
          NativeBarItem(
            label: 'Clear',
            onPressed: () => model.update(model.diagnostics.clear),
          ),
      ],
      children: <Widget>[
        NativeSection(
          rows: <NativeListRow>[
            if (model.diagnostics.isEmpty)
              const NativeListRow(title: 'No problems reported'),
            for (final diagnostic in model.diagnostics)
              NativeListRow(
                title: diagnostic.code.name,
                subtitle: diagnostic.message,
              ),
          ],
        ),
      ],
    );
  }
}
