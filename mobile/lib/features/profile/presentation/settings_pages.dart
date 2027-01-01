import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/failure.dart';
import '../../../core/share.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../auth/presentation/auth_pages.dart';
import '../data/export.dart';
import '../data/profile_repository.dart';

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
    onChanged: (_) => AppStore.savedFlags.contains(flag)
        ? flipSetting(context, flag)
        : store.toggle(flag),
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
          NCard(
            child: Column(
              children: [
                for (final kind in newsKinds)
                  _Flag(
                    'news.$kind',
                    context.l10n.newsKind(kind),
                    note: context.l10n.newsNote(kind),
                    last: kind == newsKinds.last,
                  ),
              ],
            ),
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
  bool _busy = false;

  @override
  void dispose() {
    for (final t in [_name, _bio, _city, _hood]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.clean;
    final l10n = context.l10n;
    var said = l10n.profileSaved;
    setState(() => _busy = true);
    try {
      await saveProfile(
        name: name.isEmpty ? store.name : name,
        bio: _bio.text.clean,
        city: _city.text.clean,
        hood: _hood.text.clean,
      );
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, said);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.editProfile,
        footer: [
          NButton(
            label: context.l10n.saveProfile,
            busy: _busy,
            onPressed: _save,
          ),
        ],
        children: [
          NAvatarEdit(label: context.l10n.changePhoto),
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
          EvenRow(
            [
              NField(
                label: context.l10n.city,
                controller: _city,
                maxLength: 120,
                action: TextInputAction.next,
              ),
              NField(
                label: context.l10n.neighbourhood,
                controller: _hood,
                maxLength: 120,
                action: TextInputAction.done,
              ),
            ],
            gapBelow: 0,
            top: true,
          ),
          NFormRow(
            label: context.l10n.approximateArea,
            hint: context.l10n.approximateAreaNote,
            child: NButton.ghost(
              label: store.hasArea
                  ? context.l10n.updateArea
                  : context.l10n.shareArea,
              onPressed: () => shareArea(context),
            ),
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
                  note: context.l10n.neighboursSee(store.shownName),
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

  Future<void> _unmute(BuildContext context, String id, String name) async {
    final l10n = context.l10n;
    var said = l10n.unmutedToast(name);
    try {
      await unmutePerson(id);
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (context.mounted) toast(context, said);
  }

  Future<void> _unblock(BuildContext context, String id, String name) async {
    final yes = await confirmSheet(
      context,
      title: context.l10n.unblockQuestion(name),
      note: context.l10n.unblockNote(name.split(' ').first),
      confirm: context.l10n.unblock,
      danger: false,
    );
    if (!yes) return;
    if (!context.mounted) return;
    final l10n = context.l10n;
    var said = l10n.unblockedToast(name);
    try {
      await unblockPerson(id, name);
    } on Failure catch (f) {
      said = l10n.failure(f);
    }
    if (context.mounted) toast(context, said);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SubPage(
        title: context.l10n.blockedPeople,
        children: [
          for (final (title, none, people, label, undo) in [
            (
              context.l10n.blocked,
              context.l10n.nobodyBlocked,
              store.blocked,
              context.l10n.unblock,
              _unblock,
            ),
            (
              context.l10n.muted,
              context.l10n.nobodyMuted,
              store.muted,
              context.l10n.unmute,
              _unmute,
            ),
          ]) ...[
            NLabel(title),
            if (people.isEmpty) NEmptyState(message: none),
            for (final MapEntry(key: id, value: name) in people.entries)
              NCard(
                child: NPersonRow(
                  initials: initialsOf(name),
                  name: name,
                  meta: title,
                  avatarSize: 34,
                  trailing: NButton.ghost(
                    label: label,
                    small: true,
                    onPressed: () => undo(context, id, name),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _busy = false;

  Future<void> _export() async {
    if (_busy) return;
    final yes = await confirmSheet(
      context,
      title: context.l10n.exportQuestion,
      note: context.l10n.exportNote,
      confirm: context.l10n.exportConfirm,
      danger: false,
    );
    if (!yes || !mounted) return;
    setState(() => _busy = true);
    try {
      await exportMyData((zip) async {
        // Nobody asks for it any more, or somebody else signed in.
        if (mounted) await share(context, file: zip);
      });
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
    } finally {
      if (mounted) setState(() => _busy = false);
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
              label: _busy
                  ? context.l10n.exportBusy
                  : context.l10n.downloadData,
              solidLine: true,
              onTap: _export,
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

/// Deletes the account after the word DELETE.
// ponytail: open orders do not stop it, they are samples. Check them in
// delete_my_account once they are real.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  bool _typed = false;
  bool _busy = false;

  Future<void> _delete() async {
    // It goes on when this page is left meanwhile.
    final page = Navigator.of(context).context;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await deleteAccount();
    } on Failure catch (f) {
      if (mounted) setState(() => _busy = false);
      if (page.mounted) toast(page, l10n.failure(f));
      return;
    }
    if (page.mounted) signOut(page, l10n.accountDeleted);
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: context.l10n.deleteAccount,
      footer: [
        NButton.danger(
          label: context.l10n.deleteMyAccount,
          busy: _busy,
          onPressed: _typed ? _delete : null,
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
        NField(
          label: context.l10n.typeToConfirm(context.l10n.deleteWord),
          enabled: !_busy,
          onChanged: (v) =>
              setState(() => _typed = v == context.l10n.deleteWord),
        ),
      ],
    );
  }
}
