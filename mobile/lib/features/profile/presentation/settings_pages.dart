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
        title: 'Notification settings',
        children: [
          const NMeta(
            'Choose how each kind of update reaches you. In-app alerts always stay in Activity.',
          ),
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
                  NName(kind),
                  const SizedBox(height: 4),
                  for (final channel in const ['Push', 'Email', 'In app'])
                    _Flag(
                      'notif.$kind.$channel',
                      channel,
                      last: channel == 'In app',
                    ),
                ],
              ),
            ),
          const NCard(
            child: _Flag('quiet', 'Quiet hours 22:00 to 07:00', last: true),
          ),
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
    toast(context, 'Profile saved.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: 'Edit profile',
        footer: [NButton(label: 'Save profile', onPressed: _save)],
        children: [
          const NPhotoAdd(label: 'Change photo'),
          const SizedBox(height: 14),
          NField(
            label: 'Display name',
            controller: _name,
            maxLength: 40,
            action: TextInputAction.next,
          ),
          NField(
            label: 'Bio',
            help: 'Shown on your profile.',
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
                  label: 'City',
                  controller: _city,
                  action: TextInputAction.next,
                ),
              ),
              Expanded(
                child: NField(
                  label: 'Neighbourhood',
                  controller: _hood,
                  action: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const NLabel('Privacy'),
          const NCard(
            child: Column(
              children: [
                _Flag('showEvents', 'Show my events to neighbours'),
                _Flag(
                  'fullName',
                  'Show my full name to non-members',
                  note: 'Off shows first name and initial only',
                ),
                _Flag(
                  'showRating',
                  'Show my rating on my public profile',
                  last: true,
                ),
              ],
            ),
          ),
          const NLabel('Contact'),
          const NCard(
            child: Column(
              children: [
                NSwitchRow(
                  label: 'In-app messages',
                  note: 'Always on',
                  size: 16,
                  vertical: 12,
                  value: true,
                  onChanged: null,
                ),
                _Flag('contactPhone', 'Phone'),
                _Flag('contactEmail', 'Email', last: true),
              ],
            ),
          ),
          const _Mini('Your phone number is never shown publicly.'),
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
      title: 'Unblock $name?',
      note:
          '${name.split(' ').first} can message you again, and their posts return to your feed.',
      confirm: 'Unblock',
      danger: false,
    );
    if (!yes) return;
    if (context.mounted) toast(context, '$name unblocked.');
    store.update(() => store.blocked.remove(name));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: 'Blocked people',
        children: [
          if (store.blocked.isEmpty)
            const NEmptyState(message: 'You have not blocked anyone.'),
          for (final MapEntry(key: name, value: initials)
              in store.blocked.entries)
            NCard(
              child: NPersonRow(
                initials: initials,
                name: name,
                meta: 'Blocked',
                avatarSize: 34,
                trailing: NButton.ghost(
                  label: 'Unblock',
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
      title: 'Request a copy of your data?',
      note: 'We will email you a download link within 24 hours. The link expires after 7 days.',
      confirm: 'Request copy',
      danger: false,
    );
    if (yes && context.mounted) {
      toast(context, 'Export requested. Check your email within 24 hours.');
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
    title: 'Data and account',
    children: [
      NCard(
        child: Column(
          children: [
            NOption(
              icon: NIcons.down,
              label: 'Download my data',
              solidLine: true,
              onTap: () => _export(context),
            ),
            NOption(
              icon: NIcons.trash,
              label: 'Delete account',
              danger: true,
              last: true,
              onTap: () => openPage<void>(context, const DeleteAccountPage()),
            ),
          ],
        ),
      ),
      const _Mini(
        'Exports include your profile, posts, messages and orders. Download links expire after 7 days.',
      ),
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
      title: 'Delete account',
      footer: [
        NButton.danger(
          label: 'Delete my account',
          onPressed: open || !_typed
              ? null
              : () => signOut(
                  context,
                  'Account scheduled for deletion. Sign in within 14 days to cancel.',
                ),
        ),
      ],
      children: [
        for (final (title, text) in const [
          (
            'What is deleted',
            'Your profile, photos, bio, messages and contact details.',
          ),
          (
            'What is kept',
            'Your reviews stay, shown as “Former neighbour”. Order records are kept anonymised for payment and tax rules.',
          ),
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
            'Close open orders first: ${o.title} (${o.status.label}).',
            warn: true,
          ),
        NField(
          label: 'Type DELETE to confirm',
          enabled: !open,
          onChanged: (v) => setState(() => _typed = v == 'DELETE'),
        ),
      ],
    );
  }
}
