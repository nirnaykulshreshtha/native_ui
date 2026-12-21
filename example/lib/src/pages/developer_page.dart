import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:url_launcher/url_launcher.dart';

import 'catalog_page.dart';

/// Opens a link outside the app. Replaced in tests.
Future<bool> Function(Uri uri) openExternalLink = (uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

Future<void> _open(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await openExternalLink(uri);
  } catch (_) {
    // No app on this device can open the link.
  }
  if (!opened && context.mounted) {
    showNativeSnackbar(context: context, message: 'Could not open the link');
  }
}

/// Who made the library, and how to reach them.
class DeveloperPage extends StatelessWidget {
  /// Creates the page.
  const DeveloperPage({super.key});

  @override
  Widget build(BuildContext context) {
    NativeListRow link(
      String title,
      String value,
      NativeIconToken icon,
      String url,
    ) => NativeListRow(
      title: title,
      subtitle: value,
      icon: icon,
      accessory: NativeListAccessory.disclosure,
      onTap: () => _open(context, Uri.parse(url)),
    );

    return CatalogPage(
      title: 'Developer',
      children: <Widget>[
        const NativeSection(
          testId: 'developer_profile',
          footer:
              'Mobile and full-stack developer building products with AI. '
              'Creator of native_ui_kit, which brings Liquid Glass and '
              'Material 3 Expressive to Flutter.',
          rows: <NativeListRow>[
            NativeListRow(
              title: 'Nirnay Kulshreshtha',
              subtitle: 'Mobile & Full-stack Developer with AI',
              icon: NativeIconToken.person,
            ),
            NativeListRow(
              title: 'Gurugram, Haryana, India',
              icon: NativeIconToken.location,
            ),
          ],
        ),
        NativeSection(
          header: 'Contact',
          testId: 'developer_contact',
          rows: <NativeListRow>[
            link(
              'Email',
              'nirnaykulshreshtha@gmail.com',
              NativeIconToken.mail,
              'mailto:nirnaykulshreshtha@gmail.com',
            ),
            link(
              'Phone',
              '+91 98075 64282',
              NativeIconToken.phone,
              'tel:+919807564282',
            ),
            link(
              'WhatsApp',
              '+91 98075 64282',
              NativeIconToken.send,
              'https://wa.me/919807564282',
            ),
          ],
        ),
        NativeSection(
          header: 'Links',
          testId: 'developer_links',
          rows: <NativeListRow>[
            link(
              'GitHub',
              'github.com/nirnaykulshreshtha',
              NativeIconToken.share,
              'https://github.com/nirnaykulshreshtha',
            ),
          ],
        ),
      ],
    );
  }
}
