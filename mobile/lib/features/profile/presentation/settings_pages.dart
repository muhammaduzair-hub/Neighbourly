import 'package:flutter/material.dart';

import '../../../core/mock/mock_data.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../auth/presentation/auth_pages.dart';

/// Switch bound to one of the store's flags.
class _Flag extends StatelessWidget {
  const _Flag(this.flag, this.label, {this.note, this.last = false});

  final String flag;
  final String label;
  final String? note;
  final bool last;

  @override
  Widget build(BuildContext context) => NSwitchRow(
    label: label,
    note: note,
    size: 16,
    vertical: 12,
    divider: !last,
    value: store.flags[flag] ?? false,
    onChanged: (_) => store.toggle(flag),
  );
}

/// 12 px muted footnote.
class _Mini extends StatelessWidget {
  const _Mini(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: figtree(12, color: context.colors.muted, tabular: true),
  );
}

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.notificationSettings,
        children: [
          NMeta(context.l10n.notificationSettingsLead),
          const SizedBox(height: 13),
          for (final kind in const [
            'Replies',
            'RSVP reminders',
            'Booking updates',
            'Nearby news',
          ])
            NCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NName(context.l10n.notifLabel(kind)),
                  const SizedBox(height: 4),
                  for (final channel in const ['Push', 'Email', 'In app'])
                    _Flag(
                      'notif.$kind.$channel',
                      context.l10n.notifLabel(channel),
                      last: channel == 'In app',
                    ),
                ],
              ),
            ),
          NCard(child: _Flag('quiet', context.l10n.quietHours, last: true)),
        ],
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _name = TextEditingController(text: store.name);
  final _bio = TextEditingController(text: store.bio);
  final _city = TextEditingController(text: store.city);
  final _hood = TextEditingController(text: store.hood);

  @override
  void dispose() {
    for (final t in [_name, _bio, _city, _hood]) {
      t.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim(), hood = _hood.text.trim();
    store.update(() {
      if (name.isNotEmpty) store.name = name;
      if (hood.isNotEmpty) store.hood = hood;
      store.bio = _bio.text.trim();
      store.city = _city.text.trim();
    });
    toast(context, context.l10n.profileSaved);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.editProfile,
        footer: [NButton(label: context.l10n.saveProfile, onPressed: _save)],
        children: [
          NPhotoAdd(label: context.l10n.changePhoto),
          const SizedBox(height: 14),
          NField(
            label: context.l10n.displayName,
            controller: _name,
            maxLength: 40,
            action: TextInputAction.next,
          ),
          NField(
            label: context.l10n.bio,
            help: context.l10n.bioHelp,
            controller: _bio,
            maxLength: 500,
            showCount: true,
            multiline: true,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: NField(
                  label: context.l10n.city,
                  controller: _city,
                  action: TextInputAction.next,
                ),
              ),
              Expanded(
                child: NField(
                  label: context.l10n.neighbourhood,
                  controller: _hood,
                  action: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          NLabel(context.l10n.privacy),
          NCard(
            child: Column(
              children: [
                _Flag('showEvents', context.l10n.showMyEvents),
                _Flag(
                  'fullName',
                  context.l10n.showFullName,
                  note: context.l10n.showFullNameNote,
                ),
                _Flag('showRating', context.l10n.showRating, last: true),
              ],
            ),
          ),
          NLabel(context.l10n.contact),
          NCard(
            child: Column(
              children: [
                NSwitchRow(
                  label: context.l10n.inAppMessages,
                  note: context.l10n.alwaysOn,
                  size: 16,
                  vertical: 12,
                  value: true,
                  onChanged: null,
                ),
                _Flag('contactPhone', context.l10n.phone),
                _Flag('contactEmail', context.l10n.email, last: true),
              ],
            ),
          ),
          _Mini(context.l10n.phoneNote),
        ],
      ),
    );
  }
}

class BlockedPage extends StatelessWidget {
  const BlockedPage({super.key});

  Future<void> _unblock(BuildContext context, String name) async {
    final yes = await confirmSheet(
      context,
      title: context.l10n.unblockQuestion(name),
      note: context.l10n.unblockNote(name.split(' ').first),
      confirm: context.l10n.unblock,
      danger: false,
    );
    if (!yes) return;
    if (context.mounted) toast(context, context.l10n.unblockedToast(name));
    store.update(() => store.blocked.remove(name));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.blockedPeople,
        children: [
          if (store.blocked.isEmpty)
            NEmptyState(message: context.l10n.nobodyBlocked),
          for (final MapEntry(key: name, value: initials)
              in store.blocked.entries)
            NCard(
              child: NPersonRow(
                initials: initials,
                name: name,
                meta: context.l10n.blocked,
                avatarSize: 34,
                trailing: NButton.ghost(
                  label: context.l10n.unblock,
                  small: true,
                  onPressed: () => _unblock(context, name),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  Future<void> _export(BuildContext context) async {
    final yes = await confirmSheet(
      context,
      title: context.l10n.exportQuestion,
      note: context.l10n.exportNote,
      confirm: context.l10n.requestCopy,
      danger: false,
    );
    if (yes && context.mounted) {
      toast(context, context.l10n.exportRequested);
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
    title: context.l10n.dataAndAccount,
    children: [
      NCard(
        child: Column(
          children: [
            NOption(
              icon: NIcons.down,
              label: context.l10n.downloadData,
              solidLine: true,
              onTap: () => _export(context),
            ),
            NOption(
              icon: NIcons.trash,
              label: context.l10n.deleteAccount,
              danger: true,
              last: true,
              onTap: () => openPage<void>(context, const DeleteAccountPage()),
            ),
          ],
        ),
      ),
      _Mini(context.l10n.exportFootnote),
    ],
  );
}

/// Deletion is blocked while an order is open, then needs the word DELETE.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  bool _typed = false;

  @override
  Widget build(BuildContext context) {
    final o = store.order;
    final open = !o.status.ended && o.status != OrderStatus.reviewed;
    return SubPage(
      title: context.l10n.deleteAccount,
      footer: [
        NButton.danger(
          label: context.l10n.deleteMyAccount,
          onPressed: open || !_typed
              ? null
              : () => signOut(context, context.l10n.deletionScheduled),
        ),
      ],
      children: [
        for (final (title, text) in [
          (context.l10n.deletedTitle, context.l10n.deletedText),
          (context.l10n.keptTitle, context.l10n.keptText),
        ])
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [NName(title), NBody(text)],
            ),
          ),
        if (open)
          NAlert(
            context.l10n.closeOrdersFirst(
              o.title,
              context.l10n.orderStatus(o.status),
            ),
            warn: true,
          ),
        NField(
          label: context.l10n.typeToConfirm(context.l10n.deleteWord),
          enabled: !open,
          onChanged: (v) =>
              setState(() => _typed = v == context.l10n.deleteWord),
        ),
      ],
    );
  }
}
