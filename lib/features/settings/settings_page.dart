import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/repositories/settings_repository.dart';

/// Expansion is hidden until M5 implements the network expander.
const bool kExpansionAvailable = false;

/// App settings for history, retention, and privacy.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _loaded = false;
  bool _historyEnabled = SettingsRepository.defaultHistoryEnabled;
  int _retentionDays = SettingsRepository.defaultRetentionDays;
  bool _expansionEnabled = SettingsRepository.defaultExpansionEnabled;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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
  }

  Future<void> _setHistoryEnabled(bool value) async {
    await ref.read(settingsRepositoryProvider).setHistoryEnabled(value);
    if (!mounted) {
      return;
    }
    setState(() {
      _historyEnabled = value;
    });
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
    await ref.read(historyRepositoryProvider).deleteAll();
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

    await ref.read(settingsRepositoryProvider).setRetentionDays(nextDays);
    if (isShorter) {
      await ref
          .read(historyRepositoryProvider)
          .pruneOlderThan(nextDays, DateTime.now().millisecondsSinceEpoch);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _retentionDays = nextDays;
    });
  }

  Future<void> _setExpansionEnabled(bool value) async {
    await ref.read(settingsRepositoryProvider).setExpansionEnabled(value);
    if (!mounted) {
      return;
    }
    setState(() {
      _expansionEnabled = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  SwitchListTile(
                    title: const Text('Save check history'),
                    subtitle: const Text(
                      'Turning history off stops new saves, but keeps existing entries.',
                    ),
                    value: _historyEnabled,
                    onChanged: _setHistoryEnabled,
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Delete all history'),
                    onTap: _deleteAllHistory,
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text('History retention'),
                    subtitle: Text(_retentionLabel(_retentionDays)),
                    trailing: DropdownButton<int>(
                      value: _retentionDays,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 7, child: Text('7 days')),
                        DropdownMenuItem(value: 30, child: Text('30 days')),
                        DropdownMenuItem(value: 90, child: Text('90 days')),
                        DropdownMenuItem(value: 365, child: Text('365 days')),
                        DropdownMenuItem(value: 0, child: Text('Keep forever')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          _selectRetention(value);
                        }
                      },
                    ),
                  ),
                  if (kExpansionAvailable) ...[
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Expand shortened links'),
                      value: _expansionEnabled,
                      onChanged: _setExpansionEnabled,
                    ),
                  ],
                  const Divider(),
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
    );
  }
}
