import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_searchDebounce, () {
      if (!mounted) return;
      setState(() => _query = value);
    });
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
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    labelText: 'Search history',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(child: _buildBody(snapshot)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<List<HistoryEntry>> snapshot) {
    if (snapshot.hasError) {
      return Center(child: Text(AppMessages.textFor(AppMessages.eDb)));
    }
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final entries = snapshot.data ?? const <HistoryEntry>[];
    if (entries.isEmpty) {
      if (_query.trim().isNotEmpty) {
        return const Center(child: Text('No matching checks'));
      }
      return const Center(child: Text('No checks yet'));
    }

    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final target = entry.report.displayTarget ?? entry.report.input;
        final verdictLabel = entry.report.verdict.name.toUpperCase();
        return Dismissible(
          key: ValueKey(entry.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Theme.of(context).colorScheme.error,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.onError,
            ),
          ),
          onDismissed: (_) => _deleteEntry(entry),
          child: ListTile(
            title: Text(target, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('$verdictLabel · ${entry.source}'),
            onTap: () => context.push('/verdict/${entry.id}'),
            trailing: PopupMenuButton<String>(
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
        );
      },
    );
  }
}
