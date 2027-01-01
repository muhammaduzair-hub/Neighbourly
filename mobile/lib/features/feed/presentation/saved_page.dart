import 'package:flutter/material.dart';

import '../../../core/data/failure.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../data/feed_repository.dart';
import '../feed_store.dart';
import 'feed_page.dart';

/// The posts I saved, as long as they are there and within my radius.
class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  List<Post>? _posts;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await feed.saved();
      if (mounted) setState(() => _posts = list);
    } on Failure {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: feedStore,
    builder: (context, _) {
      final posts = _posts?.where((p) => p.saved).toList();
      return SubPage(
        title: context.l10n.savedPosts,
        children: [
          if (_failed)
            NEmptyState(
              message: context.l10n.listNotLoaded,
              action: NButton(
                label: context.l10n.tryAgain,
                onPressed: () {
                  setState(() => _failed = false);
                  _load();
                },
              ),
            )
          else if (posts == null)
            const NLoading()
          else if (posts.isEmpty)
            NEmptyState(message: context.l10n.noSavedPosts)
          else
            for (final p in posts) PostPan(key: ValueKey(p.id), post: p),
        ],
      );
    },
  );
}
