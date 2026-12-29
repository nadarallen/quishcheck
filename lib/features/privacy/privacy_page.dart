import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Explains what quishcheck stores, where it is stored, and that nothing is
/// sent over the network by default.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: const [
                _PrivacySection(
                  title: 'No network by default',
                  body:
                      'quishcheck sends nothing over the network. All checks run '
                      'offline on this device.',
                ),
                _PrivacySection(
                  title: 'Link expansion',
                  body:
                      'Link expansion is off by default. If you turn it on in '
                      'Settings and confirm for a link, the app will contact the '
                      'sites that link leads through, so they can see your IP '
                      'address and that the link was opened.',
                ),
                _PrivacySection(
                  title: 'What is stored',
                  body:
                      'When history is enabled, the app stores the checked text, '
                      'the check result, and the time. It also stores your allow '
                      'and deny lists and your app settings.',
                ),
                _PrivacySection(
                  title: 'Where it is stored',
                  body:
                      'All data is stored only on this device in a local database '
                      'and is excluded from Android cloud backup.',
                ),
                _PrivacySection(
                  title: 'How long it is kept',
                  body:
                      'History entries are kept according to your retention '
                      'setting (90 days by default, or until you delete them if '
                      'set to Keep forever).',
                ),
                _PrivacySection(
                  title: 'How to delete your data',
                  body:
                      'You can delete individual entries or all history from the '
                      'History or Settings screens, and remove list entries from '
                      'the Allow & deny lists screen.',
                ),
                _PrivacySection(
                  title: 'Export',
                  body:
                      'Exporting history creates a readable file that you choose '
                      'where to save or share.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
