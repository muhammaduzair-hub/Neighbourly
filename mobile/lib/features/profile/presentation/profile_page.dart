import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/radius_sheet.dart';

/// Profile (prototype `profile` screen): identity card, switches, account links.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: NTitle('Profile'),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: NThemeToggle()),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const NAvatar(initials: 'AK', size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Amina Khan', style: t.textTheme.titleMedium),
                            Text(
                              'Maple Park · Member since 2025'.toUpperCase(),
                              style: t.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dog walker, gardener, and always up for a Sunday cricket match.',
                    style: t.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  NButton(label: 'Edit profile', ghost: true, onPressed: () {}),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _SwitchRow(label: 'Provider mode', initial: false),
                  _SwitchRow(label: 'Notifications for replies', initial: true),
                  _SwitchRow(
                    label: 'Show my events to neighbours',
                    initial: true,
                    last: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _LinkRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'My orders',
                    meta: '2 active',
                    onTap: () {},
                  ),
                  _LinkRow(
                    icon: Icons.build_outlined,
                    label: 'Provider dashboard',
                    meta: '2 listings',
                    onTap: () {},
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: radiusKm,
                    builder: (_, km, _) => _LinkRow(
                      icon: Icons.near_me_outlined,
                      label: 'Discovery radius',
                      meta: '$km km',
                      onTap: () => showRadiusSheet(context),
                    ),
                  ),
                  _LinkRow(
                    icon: Icons.notifications_none,
                    label: 'Notification settings',
                    onTap: () {},
                  ),
                  _LinkRow(
                    icon: Icons.lock_outline,
                    label: 'Privacy and blocked people',
                    onTap: () {},
                    last: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatefulWidget {
  const _SwitchRow({
    required this.label,
    required this.initial,
    this.last = false,
  });

  final String label;
  final bool initial;
  final bool last;

  @override
  State<_SwitchRow> createState() => _SwitchRowState();
}

class _SwitchRowState extends State<_SwitchRow> {
  late bool _on = widget.initial;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: widget.last
            ? null
            : Border(bottom: BorderSide(color: t.dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(widget.label, style: t.textTheme.bodyMedium)),
          Switch(value: _on, onChanged: (v) => setState(() => _on = v)),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.meta,
    this.last = false,
  });

  final IconData icon;
  final String label;
  final String? meta;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: t.dividerColor)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: t.colorScheme.onSurface),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: t.textTheme.bodyMedium)),
            if (meta != null) ...[
              Text(meta!, style: t.textTheme.bodySmall),
              const SizedBox(width: 6),
            ],
            Icon(Icons.chevron_right, size: 20, color: t.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}
