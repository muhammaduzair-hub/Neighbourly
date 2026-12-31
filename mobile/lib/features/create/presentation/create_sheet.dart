import 'package:flutter/material.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import 'composer_page.dart';

/// Chooser behind the Create tab.
Future<void> showCreateSheet(BuildContext context) async {
  final type = await showNSheet<ComposeType>(
    context,
    title: context.l10n.create,
    builder: (context, _) => [
      for (final (icon, label, type) in [
        (NIcons.pen, context.l10n.postUpdate, ComposeType.post),
        (NIcons.hands, context.l10n.askForHelp, ComposeType.help),
        (NIcons.cal, context.l10n.createAnEvent, ComposeType.event),
        (NIcons.tools, context.l10n.listService, ComposeType.listing),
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
