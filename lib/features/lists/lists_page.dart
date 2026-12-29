import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../data/repositories/lists_repository.dart';
import '../check/check_controller.dart';

/// Manage user allow and deny lists.
class ListsPage extends ConsumerStatefulWidget {
  const ListsPage({super.key});

  @override
  ConsumerState<ListsPage> createState() => _ListsPageState();
}

class _ListsPageState extends ConsumerState<ListsPage> {
  final _inputController = TextEditingController();
  ListKind _selectedKind = ListKind.allow;
  String? _errorText;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _addEntry() async {
    final normalized = normalizeListValue(_inputController.text);
    if (normalized == null) {
      setState(() {
        _errorText = 'Enter a valid domain, URL, or UPI ID';
      });
      return;
    }

    await ref
        .read(listsRepositoryProvider)
        .add(
          _selectedKind,
          normalized,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        );
    if (!mounted) {
      return;
    }
    setState(() {
      _inputController.clear();
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listsAsync = ref.watch(userListsStreamProvider);
    final currentLists = listsAsync.value ?? UserLists.empty;
    final rawInput = _inputController.text;
    final preview = rawInput.trim().isEmpty
        ? null
        : normalizeListValue(rawInput);

    final oppositeSet = _selectedKind == ListKind.allow
        ? currentLists.deny
        : currentLists.allow;
    final onOppositeList = preview != null && oppositeSet.contains(preview);

    final entries =
        (_selectedKind == ListKind.allow
                ? currentLists.allow
                : currentLists.deny)
            .toList()
          ..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Allow & deny lists')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SegmentedButton<ListKind>(
                  segments: const [
                    ButtonSegment(
                      value: ListKind.allow,
                      label: Text('Allow list'),
                    ),
                    ButtonSegment(
                      value: ListKind.deny,
                      label: Text('Deny list'),
                    ),
                  ],
                  selected: {_selectedKind},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _selectedKind = selection.first;
                      _errorText = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  _selectedKind == ListKind.allow
                      ? 'Allow list hides only warnings marked as suppressible. '
                            'Hard rules (such as dangerous schemes, userinfo, bidi, '
                            'APK, or mixed-script IDN) still show.'
                      : 'Deny list marks matching domains or UPI IDs as critical.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Adding a value that is on the other list moves it here.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _inputController,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Domain, URL, or UPI ID',
                    errorText: _errorText,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) {
                    setState(() {
                      _errorText = null;
                    });
                  },
                  onSubmitted: (_) => _addEntry(),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    onOppositeList
                        ? 'Will be stored as: $preview (moves from ${_selectedKind == ListKind.allow ? 'deny' : 'allow'} list)'
                        : 'Will be stored as: $preview',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _addEntry,
                  child: Text(
                    _selectedKind == ListKind.allow
                        ? 'Add to allow list'
                        : 'Add to deny list',
                  ),
                ),
                const SizedBox(height: 24),
                if (listsAsync.isLoading && !listsAsync.hasValue)
                  const Center(child: CircularProgressIndicator())
                else if (entries.isEmpty)
                  Text(
                    'No entries in this list yet.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final value in entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(value),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove',
                        onPressed: () => ref
                            .read(listsRepositoryProvider)
                            .remove(_selectedKind, value),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
