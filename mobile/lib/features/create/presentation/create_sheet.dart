import 'package:flutter/material.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import 'composer_page.dart';

/// Chooser behind the Create tab.
Future<void> showCreateSheet(BuildContext context) async {
  final type = await showNSheet<ComposeType>(
    context,
    title: 'Create',
    builder: (context, _) => [
      for (final (icon, label, type) in const [
        (NIcons.pen, 'Post an update', ComposeType.post),
        (NIcons.hands, 'Ask for help', ComposeType.help),
        (NIcons.cal, 'Create an event', ComposeType.event),
        (NIcons.tools, 'List a service', ComposeType.listing),
      ])
        NOption(
          icon: icon,
          label: label,
          last: type == ComposeType.listing,
          onTap: () => Navigator.of(context).pop(type),
        ),
    ],
  );
  if (type != null && context.mounted) {
    await openPage<void>(context, ComposerPage(type: type));
  }
}
