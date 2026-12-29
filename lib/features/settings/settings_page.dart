import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../data/repositories/settings_repository.dart';
import '../../l10n/messages.dart';

/// Expansion is available in M5.
const bool kExpansionAvailable = true;

/// App settings for history, retention, and privacy.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _loaded = false;
  bool _loadFailed = false;
  bool _historyEnabled = SettingsRepository.defaultHistoryEnabled;
  int _retentionDays = SettingsRepository.defaultRetentionDays;
  bool _expansionEnabled = SettingsRepository.defaultExpansionEnabled;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loadFailed = false;
    });
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final historyEnabled = await repo.getHistoryEnabled();
      final retentionDays = await repo.getRetentionDays();
      final expansionEnabled = await repo.getExpansionEnabled();
      if (!mounted) {
        return;
      }
      setState(() {
        _historyEnabled = historyEnabled;
        _retentionDays = retentionDays;
        _expansionEnabled = expansionEnabled;
        _loaded = true;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadFailed = true;
        _loaded = true;
      });
    }
  }

  void _showDbError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
    );
  }

  Future<void> _setHistoryEnabled(bool value) async {
    try {
      await ref.read(settingsRepositoryProvider).setHistoryEnabled(value);
      if (!mounted) return;
      setState(() {
        _historyEnabled = value;
      });
    } on Object {
      _showDbError();
    }
  }

  Future<void> _deleteAllHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete all history?'),
        content: const Text('This removes every saved check from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref.read(historyRepositoryProvider).deleteAll();
    } on Object {
      _showDbError();
    }
  }

  bool _isShorterRetention(int nextDays, int currentDays) {
    if (nextDays == 0) {
      return false;
    }
    if (currentDays == 0) {
      return true;
    }
    return nextDays < currentDays;
  }

  String _retentionLabel(int days) {
    if (days == 0) {
      return 'Keep forever';
    }
    return '$days days';
  }

  Future<void> _selectRetention(int nextDays) async {
    if (nextDays == _retentionDays) {
      return;
    }
    final isShorter = _isShorterRetention(nextDays, _retentionDays);
    if (isShorter) {
      final label = _retentionLabel(nextDays);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Shorten retention to $label?'),
          content: Text('Entries older than $label will be deleted now.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }

    try {
      await ref.read(settingsRepositoryProvider).setRetentionDays(nextDays);
      if (isShorter) {
        await ref
            .read(historyRepositoryProvider)
            .pruneOlderThan(nextDays, DateTime.now().millisecondsSinceEpoch);
      }
      if (!mounted) return;
      setState(() {
        _retentionDays = nextDays;
      });
    } on Object {
      _showDbError();
    }
  }

  Future<void> _setExpansionEnabled(bool value) async {
    try {
      await ref.read(settingsRepositoryProvider).setExpansionEnabled(value);
      if (!mounted) return;
      setState(() {
        _expansionEnabled = value;
      });
    } on Object {
      _showDbError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : _loadFailed
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: scheme.error,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            AppMessages.textFor(AppMessages.eDb),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton(
                            onPressed: _load,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    children: [
                      const _SectionHeader(title: 'History'),
                      SwitchListTile(
                        title: const Text('Save check history'),
                        subtitle: const Text(
                          'Turning history off stops new saves, but keeps existing entries.',
                        ),
                        value: _historyEnabled,
                        onChanged: _setHistoryEnabled,
                      ),
                      ListTile(
                        title: const Text('History retention'),
                        // Under the title: beside it, large text leaves no room.
                        subtitle: DropdownButton<int>(
                          isExpanded: true,
                          value: _retentionDays,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 7, child: Text('7 days')),
                            DropdownMenuItem(value: 30, child: Text('30 days')),
                            DropdownMenuItem(value: 90, child: Text('90 days')),
                            DropdownMenuItem(
                              value: 365,
                              child: Text('365 days'),
                            ),
                            DropdownMenuItem(
                              value: 0,
                              child: Text('Keep forever'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              _selectRetention(value);
                            }
                          },
                        ),
                      ),
                      ListTile(
                        leading: Icon(
                          Icons.delete_outline,
                          color: scheme.error,
                        ),
                        title: Text(
                          'Delete all history',
                          style: TextStyle(color: scheme.error),
                        ),
                        onTap: _deleteAllHistory,
                      ),
                      if (kExpansionAvailable) ...[
                        const Divider(),
                        const _SectionHeader(title: 'Links'),
                        SwitchListTile(
                          title: const Text('Expand shortened links'),
                          subtitle: const Text(
                            'When on and confirmed, contacts the sites a link '
                            'leads through; they can see your IP address.',
                          ),
                          value: _expansionEnabled,
                          onChanged: _setExpansionEnabled,
                        ),
                      ],
                      const Divider(),
                      const _SectionHeader(title: 'About and privacy'),
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Privacy'),
                        subtitle: const Text(
                          'What is stored and how your data is handled',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/privacy'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
