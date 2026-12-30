import 'package:flutter/material.dart';

/// Chooser sheet (prototype `openCreate`): post, help, event, listing.
/// The composers are not built yet; each option shows a placeholder message.
Future<void> showCreateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      final t = Theme.of(sheetContext);
      final options = [
        ('New post', 'Share an update with neighbours'),
        ('Ask for help', 'Ask for a drill, a lift or a hand'),
        ('Create event', 'Organise a walk, market or clean-up'),
        ('List a service', 'Offer a service with a price or quote'),
      ];
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Create', style: t.textTheme.titleMedium),
              const SizedBox(height: 6),
              for (final (title, subtitle) in options)
                InkWell(
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$title composer: next milestone'),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: t.dividerColor)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: t.textTheme.labelLarge?.copyWith(fontSize: 16),
                        ),
                        Text(subtitle, style: t.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
