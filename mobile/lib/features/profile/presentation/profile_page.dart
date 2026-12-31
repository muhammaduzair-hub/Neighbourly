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
        title: context.l10n.profile,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NPersonRow(
                  initials: store.initials,
                  name: store.name,
                  meta: '${store.hood} · ${context.l10n.memberSince(2025)}',
                ),
                const SizedBox(height: 12),
                NBody(store.bio),
                const SizedBox(height: 16),
                Row(
                  spacing: 10,
                  children: [
                    _Stat(
                      '2',
                      context.l10n.activeOrders,
                      onTap: () => open(const OrderPage()),
                    ),
                    _Stat(
                      '${store.listings.length}',
                      context.l10n.listings,
                      onTap: () => open(const ProviderPage()),
                    ),
                    _Stat(
                      context.l10n.km(radiusKm.value),
                      context.l10n.radius,
                      onTap: () => showRadiusSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                NButton.ghost(
                  label: context.l10n.editProfile,
                  onPressed: () => open(const EditProfilePage()),
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              children: [
                NSwitchRow(
                  label: context.l10n.providerMode,
                  value: store.flags['provider'] ?? false,
                  onChanged: (v) {
                    store.toggle('provider');
                    toast(
                      context,
                      v
                          ? context.l10n.providerModeOn
                          : context.l10n.providerModeOff,
                    );
                  },
                ),
                NSwitchRow(
                  label: context.l10n.notifyReplies,
                  value: store.flags['replies'] ?? false,
                  onChanged: (_) => store.toggle('replies'),
                ),
                NSwitchRow(
                  label: context.l10n.showMyEvents,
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
                    context.l10n.myOrders,
                    context.l10n.activeCount(2),
                    () => open(const OrderPage()),
                  ),
                  (
                    NIcons.tools,
                    context.l10n.providerDashboard,
                    context.l10n.listingsCount(store.listings.length),
                    () => open(const ProviderPage()),
                  ),
                  (
                    NIcons.bell,
                    context.l10n.notificationSettings,
                    null,
                    () => open(const NotificationSettingsPage()),
                  ),
                  (
                    NIcons.pin,
                    context.l10n.discoveryRadius,
                    context.l10n.km(radiusKm.value),
                    () => showRadiusSheet(context),
                  ),
                  (
                    NIcons.block,
                    context.l10n.blockedPeople,
                    null,
                    () => open(const BlockedPage()),
                  ),
                  (
                    NIcons.folder,
                    context.l10n.dataAndAccount,
                    null,
                    () => open(const AccountPage()),
                  ),
                  (
                    NIcons.wave,
                    context.l10n.replayTour,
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
                  label: context.l10n.signOut,
                  danger: true,
                  last: true,
                  onTap: () => signOut(context, context.l10n.signedOut),
                ),
              ],
            ),
          ),
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NMeta(context.l10n.appearance),
                const SizedBox(height: 8),
                NSegControl(
                  options: [
                    context.l10n.light,
                    context.l10n.dark,
                    context.l10n.system,
                  ],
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
