import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/sheets.dart';
import '../../auth/presentation/auth_pages.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../../orders/presentation/order_page.dart';
import '../../provider/presentation/provider_page.dart';
import 'settings_pages.dart';

/// Identity, quick switches, account options and appearance.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => openPage<void>(context, page);
    return ListenableBuilder(
      listenable: Listenable.merge([appListenable, themeMode]),
      builder: (context, _) => TabScaffold(
        title: 'Profile',
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NPersonRow(
                  initials: store.initials,
                  name: store.name,
                  meta: '${store.hood} · Member since 2025',
                ),
                const SizedBox(height: 12),
                NBody(store.bio),
                const SizedBox(height: 16),
                Row(
                  spacing: 10,
                  children: [
                    _Stat(
                      '2',
                      'Active orders',
                      onTap: () => open(const OrderPage()),
                    ),
                    _Stat(
                      '${store.listings.length}',
                      'Listings',
                      onTap: () => open(const ProviderPage()),
                    ),
                    _Stat(
                      '${radiusKm.value} km',
                      'Radius',
                      onTap: () => showRadiusSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                NButton.ghost(
                  label: 'Edit profile',
                  onPressed: () => open(const EditProfilePage()),
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              children: [
                NSwitchRow(
                  label: 'Provider mode',
                  value: store.flags['provider'] ?? false,
                  onChanged: (v) {
                    store.toggle('provider');
                    toast(
                      context,
                      v
                          ? 'Provider mode on. Add your first listing.'
                          : 'Provider mode off.',
                    );
                  },
                ),
                NSwitchRow(
                  label: 'Notifications for replies',
                  value: store.flags['replies'] ?? false,
                  onChanged: (_) => store.toggle('replies'),
                ),
                NSwitchRow(
                  label: 'Show my events to neighbours',
                  value: store.flags['showEvents'] ?? false,
                  divider: false,
                  onChanged: (_) => store.toggle('showEvents'),
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              children: [
                for (final (icon, label, meta, onTap) in [
                  (
                    NIcons.receipt,
                    'My orders',
                    '2 active',
                    () => open(const OrderPage()),
                  ),
                  (
                    NIcons.tools,
                    'Provider dashboard',
                    '${store.listings.length} listings',
                    () => open(const ProviderPage()),
                  ),
                  (
                    NIcons.bell,
                    'Notification settings',
                    null,
                    () => open(const NotificationSettingsPage()),
                  ),
                  (
                    NIcons.pin,
                    'Discovery radius',
                    '${radiusKm.value} km',
                    () => showRadiusSheet(context),
                  ),
                  (
                    NIcons.block,
                    'Blocked people',
                    null,
                    () => open(const BlockedPage()),
                  ),
                  (
                    NIcons.folder,
                    'Data and account',
                    null,
                    () => open(const AccountPage()),
                  ),
                  (
                    NIcons.wave,
                    'Replay welcome tour',
                    null,
                    () => open(const OnboardingPage()),
                  ),
                ])
                  NOption(
                    icon: icon,
                    label: label,
                    meta: meta,
                    solidLine: true,
                    onTap: onTap,
                  ),
                NOption(
                  icon: NIcons.out,
                  label: 'Sign out',
                  danger: true,
                  last: true,
                  onTap: () => signOut(context, 'Signed out. See you soon.'),
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NMeta('Appearance'),
                const SizedBox(height: 8),
                NSegControl(
                  options: const ['Light', 'Dark', 'System'],
                  selected: _modes.indexOf(themeMode.value),
                  onChanged: (i) => themeMode.value = _modes[i],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {required this.onTap});

  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: figtree(20, w: 600, color: c.text, tabular: true),
                ),
                Text(label, style: figtree(13, color: c.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
