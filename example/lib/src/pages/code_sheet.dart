import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';

/// Shows the code and native mapping of [entry].
Future<void> showCodeSheet(BuildContext context, CatalogEntry entry) =>
    showNativeBottomSheet<void>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.only(
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CodeCard(entry: entry),
          ),
          NativeSection(
            header: 'Drawn by',
            footer: entry.platformNeeds.join('  •  '),
            rows: <NativeListRow>[
              NativeListRow(
                title: isIos ? 'iOS' : 'Android',
                subtitle: isIos ? entry.ios : entry.android,
              ),
            ],
          ),
        ],
      ),
    );

/// Highlighted Dart code with a copy button.
class CodeCard extends StatelessWidget {
  /// Shows the code of [entry].
  const CodeCard({super.key, required this.entry});

  /// Entry whose code is shown.
  final CatalogEntry entry;

  static final RegExp _tokens = RegExp(
    r"(?<comment>//.*)|(?<string>'(?:\\.|[^'])*')"
    r'|(?<keyword>\b(?:const|final|await|for|in|true|false|null)\b)'
    r'|(?<type>\b[A-Z]\w*)|(?<number>\b(?:0x)?[0-9A-F][0-9A-Fa-f.]*\b)'
    r'|(?<argument>\b[a-z]\w*(?=:))',
  );

  List<TextSpan> _highlight(String code, NativeColors base) {
    final dark = base.label.computeLuminance() > 0.5;
    final colors = <String, Color>{
      'comment': base.secondaryLabel,
      'string': Color(dark ? 0xFFFC6A5D : 0xFFC41A16),
      'keyword': Color(dark ? 0xFFFC5FA3 : 0xFF9B2393),
      'type': Color(dark ? 0xFF5DD8FF : 0xFF0B4F79),
      'number': Color(dark ? 0xFFD0BF69 : 0xFF1C00CF),
      'argument': Color(dark ? 0xFF67B7A4 : 0xFF326D74),
    };
    final spans = <TextSpan>[];
    var end = 0;
    for (final match in _tokens.allMatches(code)) {
      spans.add(TextSpan(text: code.substring(end, match.start)));
      final kind = colors.keys.firstWhere((k) => match.namedGroup(k) != null);
      spans.add(
        TextSpan(
          text: match[0],
          style: TextStyle(color: colors[kind]),
        ),
      );
      end = match.end;
    }
    return spans..add(TextSpan(text: code.substring(end)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = NativeColors.of(context);
    return NativeCard(
      style: NativeCardStyle.filled,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  entry.title,
                  style: NativeTypography.of(context, NativeTextRole.title),
                ),
              ),
              NativeButton(
                label: 'Copy',
                variant: NativeButtonVariant.text,
                testId: 'copy_code',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: entry.platformCode));
                  showNativeSnackbar(
                    context: context,
                    message: 'Code copied',
                    icon: NativeIconToken.check,
                  );
                },
              ),
            ],
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text.rich(
                TextSpan(children: _highlight(entry.platformCode, colors)),
                style: TextStyle(
                  fontFamily: 'Menlo',
                  fontFamilyFallback: const <String>['monospace'],
                  fontSize: 13,
                  height: 1.45,
                  color: colors.label,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
