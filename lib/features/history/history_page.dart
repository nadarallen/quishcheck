import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../data/repositories/history_repository.dart';
import '../../l10n/messages.dart';
import '../../platform/exporter.dart';
import 'history_export.dart';

/// Displays persisted check history with search, delete/undo, and JSON export.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  static const Duration _searchDebounce = Duration(milliseconds: 300);

  final _searchController = TextEditingController();
  Timer? _debounceTimer;
  String _query = '';
  bool _historyEnabled = true;
  int _retryToken = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadHistorySetting);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistorySetting() async {
    try {
      final enabled = await ref
          .read(settingsRepositoryProvider)
          .getHistoryEnabled();
      if (!mounted) return;
      setState(() {
        _historyEnabled = enabled;
      });
    } on Object {
      // Keep default if settings cannot be read.
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_searchDebounce, () {
      if (!mounted) return;
      setState(() => _query = value);
    });
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  Future<void> _deleteEntry(HistoryEntry entry) async {
    final repo = ref.read(historyRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.delete(entry.id);
    } on Object {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
      );
      return;
    }
    if (!mounted) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Entry deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              final saved = await repo.save(
                report: entry.report,
                source: entry.source,
                createdAtMs: entry.createdAtMs,
                expansionJson: entry.expansionJson,
              );
              if (saved == null) {
                messenger.showSnackBar(
                  SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
                );
              }
            } on Object {
              messenger.showSnackBar(
                SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _confirmDeleteAll(int count) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all history?'),
        content: Text(
          'This will permanently delete all $count '
          '${count == 1 ? 'entry' : 'entries'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(historyRepositoryProvider).deleteAll();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
      );
    }
  }

  Future<void> _confirmAndExport() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export history?'),
        content: const Text(
          'The exported JSON file contains everything that was checked, '
          'in readable form.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Export'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final allEntries = await ref
          .read(historyRepositoryProvider)
          .watchAll()
          .first;
      final nowUtc = DateTime.now().toUtc();
      final bytes = encodeHistoryExportBytes(
        entries: allEntries,
        exportedAtUtc: nowUtc,
      );
      await ref
          .read(exporterProvider)
          .exportHistory(filename: exportFilename(nowUtc), bytes: bytes);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not export history.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(historyRepositoryProvider);

    return StreamBuilder<List<HistoryEntry>>(
      key: ValueKey(_retryToken),
      stream: repo.watchAll(query: _query),
      builder: (context, snapshot) {
        final entries = snapshot.data;
        final hasEntries = entries != null && entries.isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('History'),
            actions: [
              IconButton(
                icon: const Icon(Icons.share),
                tooltip: 'Export history',
                onPressed: hasEntries ? _confirmAndExport : null,
              ),
              IconButton(
                icon: const Icon(Icons.delete_sweep),
                tooltip: 'Delete all',
                onPressed: hasEntries
                    ? () => _confirmDeleteAll(entries.length)
                    : null,
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.maxContentWidth,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          labelText: 'Search history',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  tooltip: 'Clear search',
                                  onPressed: _clearSearch,
                                )
                              : null,
                        ),
                      ),
                    ),
                    Expanded(child: _buildBody(context, snapshot)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<List<HistoryEntry>> snapshot,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: scheme.error),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppMessages.textFor(AppMessages.eDb),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => setState(() => _retryToken++),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final entries = snapshot.data ?? const <HistoryEntry>[];
    if (entries.isEmpty) {
      if (_query.trim().isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off,
                  size: 48,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No checks matching "${_query.trim()}"',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton(
                  onPressed: _clearSearch,
                  child: const Text('Clear search'),
                ),
              ],
            ),
          ),
        );
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history, size: 48, color: scheme.onSurfaceVariant),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No checks yet',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _historyEnabled
                    ? 'Links, QR codes, and UPI IDs you check will appear here.'
                    : 'History saving is turned off.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Check a link or QR'),
              ),
              if (!_historyEnabled) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => context.push('/settings'),
                  child: const Text('Settings'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final now = DateTime.now();
    final items = <_HistoryListItem>[];
    String? lastDayKey;
    for (final entry in entries) {
      final dt = DateTime.fromMillisecondsSinceEpoch(entry.createdAtMs);
      final dayLabel = _formatDayHeader(dt, now);
      if (dayLabel != lastDayKey) {
        items.add(_HistoryListItem.header(dayLabel));
        lastDayKey = dayLabel;
      }
      items.add(_HistoryListItem.entry(entry));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        if (item.header != null) {
          return Padding(
            padding: EdgeInsets.only(
              top: index == 0 ? AppSpacing.xs : AppSpacing.lg,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              item.header!,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          );
        }
        final entry = item.entry!;
        final target = entry.report.displayTarget ?? entry.report.input;
        final dt = DateTime.fromMillisecondsSinceEpoch(entry.createdAtMs);
        final (IconData icon, String verdictLabel, Color color) = _verdictInfo(
          entry.report,
          scheme,
        );
        final sourceLabel = _formatSource(entry.source);
        final whenLabel = _formatWhen(dt, now);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Dismissible(
            key: ValueKey(entry.id),
            direction: DismissDirection.endToStart,
            background: Container(
              decoration: BoxDecoration(
                color: scheme.error,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Icon(Icons.delete, color: scheme.onError),
            ),
            onDismissed: (_) => _deleteEntry(entry),
            child: Card(
              child: ListTile(
                leading: Icon(icon, color: color),
                title: Text(
                  target,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('$verdictLabel · $sourceLabel · $whenLabel'),
                onTap: () => context.push('/verdict/${entry.id}'),
                trailing: PopupMenuButton<String>(
                  tooltip: 'More options',
                  onSelected: (value) {
                    if (value == 'delete') {
                      _deleteEntry(entry);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  (IconData, String, Color) _verdictInfo(
    CheckReport report,
    ColorScheme scheme,
  ) => switch (report.verdict) {
    Verdict.noFlags => (
      Icons.check_circle_outline,
      report.findings.any((f) => f.severity != Severity.info)
          ? 'Only minor points'
          : 'No warning signs',
      scheme.primary,
    ),
    Verdict.caution => (
      Icons.warning_amber_rounded,
      'Caution',
      scheme.tertiary,
    ),
    Verdict.dangerous => (Icons.dangerous_outlined, 'Dangerous', scheme.error),
  };

  String _formatSource(String source) => switch (source) {
    'paste' => 'Pasted',
    'scan' => 'Scanned',
    'share_text' || 'share_image' => 'Shared',
    _ => source,
  };

  String _formatDayHeader(DateTime dt, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    if (dt.year == now.year) {
      return '${dt.day} $month';
    }
    return '${dt.day} $month ${dt.year}';
  }

  String _formatWhen(DateTime dt, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(date).inDays;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (diff == 0) return 'today $hh:$mm';
    if (diff == 1) return 'yesterday';
    return _formatDayHeader(dt, now);
  }
}

class _HistoryListItem {
  const _HistoryListItem.header(this.header) : entry = null;
  const _HistoryListItem.entry(this.entry) : header = null;

  final String? header;
  final HistoryEntry? entry;
}
