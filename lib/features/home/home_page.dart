import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../data/repositories/history_repository.dart';
import '../check/check_controller.dart';
import '../verdict/verdict_page.dart';

/// Home screen with QR scan, paste-to-check flow, and recent checks.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const int _maxInputLength = 4096;
  static const int _counterThreshold = 200;

  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _historyEnabled = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    Future.microtask(_loadHistorySetting);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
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
      // Keep default if settings cannot be read on home.
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted || text == null || text.isEmpty) {
      return;
    }
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final report = await ref
        .read(checkControllerProvider.notifier)
        .check(_controller.text);
    if (!mounted) {
      return;
    }
    await context.push(
      '/verdict',
      extra: VerdictRouteArgs(report: report, source: 'paste'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final historyRepo = ref.watch(historyRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('quishcheck'),
        actions: [
          IconButton(
            icon: const Icon(Icons.rule),
            tooltip: 'Allow & deny lists',
            onPressed: () => context.push('/lists'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.maxContentWidth,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Check before you open',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Everything runs offline on this phone.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton.icon(
                      onPressed: () => context.push('/scan'),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TextFormField(
                      controller: _controller,
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: _maxInputLength,
                      maxLines: 4,
                      minLines: 2,
                      buildCounter:
                          (
                            context, {
                            required currentLength,
                            required isFocused,
                            required maxLength,
                          }) {
                            if (maxLength == null ||
                                currentLength < maxLength - _counterThreshold) {
                              return null;
                            }
                            return Text('$currentLength / $maxLength');
                          },
                      decoration: InputDecoration(
                        labelText: 'Paste link, UPI ID, or text',
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_controller.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: 'Clear text',
                                onPressed: _controller.clear,
                              ),
                            IconButton(
                              icon: const Icon(Icons.content_paste),
                              tooltip: 'Paste from clipboard',
                              onPressed: _pasteFromClipboard,
                            ),
                          ],
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a link, UPI ID, or text to check';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.tonal(
                      onPressed: _submit,
                      child: const Text('Check text or link'),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    if (_historyEnabled)
                      StreamBuilder<List<HistoryEntry>>(
                        stream: historyRepo.watchAll(),
                        builder: (context, snapshot) {
                          final entries = snapshot.data;
                          if (entries != null && entries.isNotEmpty) {
                            return _RecentChecksSection(
                              entries: entries.take(3).toList(),
                            );
                          }
                          return const _WhatWeCheckSection();
                        },
                      )
                    else
                      const _WhatWeCheckSection(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhatWeCheckSection extends StatelessWidget {
  const _WhatWeCheckSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What quishcheck looks for',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            _CheckItemRow(
              icon: Icons.link_off,
              color: scheme.primary,
              text: 'Fake, misspelled, or lookalike website links',
            ),
            const SizedBox(height: AppSpacing.sm),
            _CheckItemRow(
              icon: Icons.warning_amber_rounded,
              color: scheme.primary,
              text: 'Hidden redirects, app downloads, and risky schemes',
            ),
            const SizedBox(height: AppSpacing.sm),
            _CheckItemRow(
              icon: Icons.payments_outlined,
              color: scheme.primary,
              text: 'Suspicious UPI payment IDs and unknown handles',
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckItemRow extends StatelessWidget {
  const _CheckItemRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _RecentChecksSection extends StatelessWidget {
  const _RecentChecksSection({required this.entries});

  final List<HistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent checks', style: theme.textTheme.titleSmall),
            TextButton(
              onPressed: () => context.push('/history'),
              child: const Text('History'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final entry in entries) ...[
          Card(
            child: ListTile(
              leading: Icon(
                _verdictIcon(entry.report.verdict),
                color: _verdictColor(entry.report.verdict, scheme),
              ),
              title: Text(
                entry.report.displayTarget ?? entry.report.input,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(_verdictSubtitle(entry.report)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/verdict/${entry.id}'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  IconData _verdictIcon(Verdict verdict) => switch (verdict) {
    Verdict.noFlags => Icons.check_circle_outline,
    Verdict.caution => Icons.warning_amber_rounded,
    Verdict.dangerous => Icons.dangerous_outlined,
  };

  Color _verdictColor(Verdict verdict, ColorScheme scheme) => switch (verdict) {
    Verdict.noFlags => scheme.primary,
    Verdict.caution => scheme.tertiary,
    Verdict.dangerous => scheme.error,
  };

  String _verdictSubtitle(CheckReport report) {
    if (report.verdict == Verdict.noFlags &&
        report.findings.any((f) => f.severity != Severity.info)) {
      return 'Only minor points found';
    }
    return _verdictLabel(report.verdict);
  }

  String _verdictLabel(Verdict verdict) => switch (verdict) {
    Verdict.noFlags => 'No warning signs found',
    Verdict.caution => 'Caution',
    Verdict.dangerous => 'Dangerous',
  };
}
