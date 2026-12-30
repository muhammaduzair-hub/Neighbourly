import 'package:flutter/material.dart';

import '../../../core/widgets/app_widgets.dart';
import 'create_sheet.dart';

/// Create tab (prototype `create` screen): prompt and a button that opens the chooser.
class CreatePage extends StatelessWidget {
  const CreatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: NTitle('Create')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Share something with your neighbours.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              NButton(
                label: 'Choose what to create',
                onPressed: () => showCreateSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
