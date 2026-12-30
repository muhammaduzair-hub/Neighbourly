import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'app_widgets.dart';

/// Discovery radius picker (prototype `openRadius`). Sets [radiusKm] and closes.
Future<void> showRadiusSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Discovery radius',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder<int>(
              valueListenable: radiusKm,
              builder: (_, km, _) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in const [1, 2, 5, 10, 20])
                    NChip(
                      label: '$k km',
                      selected: k == km,
                      onTap: () {
                        radiusKm.value = k;
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
