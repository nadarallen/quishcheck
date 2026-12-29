import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../data/repositories/lists_repository.dart';
import '../../l10n/messages.dart';
import '../../platform/guarded_launcher.dart';
import '../check/check_controller.dart';
import '../expand/confirm_expand_dialog.dart';
import '../expand/expand_providers.dart';
import '../expand/expand_result_view.dart';
import '../expand/models.dart';
import 'confirm_open_dialog.dart';

/// Route arguments for `/verdict` carrying the report and input source.
class VerdictRouteArgs {
  const VerdictRouteArgs({
    required this.report,
    this.source = 'paste',
    this.truncated = false,
  });

  final CheckReport report;
  final String source;
  final bool truncated;
}

/// Displays the [CheckReport] verdict, target, findings, and safe actions.
class VerdictPage extends ConsumerStatefulWidget {
  const VerdictPage({
    required this.report,
    this.source = 'paste',
    this.saveToHistory = true,
    this.truncated = false,
    super.key,
  });

  final CheckReport report;
  final String source;
  final bool saveToHistory;
  final bool truncated;

  @override
  ConsumerState<VerdictPage> createState() => _VerdictPageState();
}

class _VerdictPageState extends ConsumerState<VerdictPage> {
  late CheckReport _report;
  bool _savedHistory = false;
  int? _savedHistoryId;
  bool _expansionEnabled = false;
  bool _expanding = false;
  CancelToken? _cancelToken;
  ExpansionResult? _expansionResult;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
    // Save to history once per check, never on rebuild or when viewing history.
    if (widget.saveToHistory) {
      Future.microtask(_saveHistoryOnce);
    }
    Future.microtask(_loadExpansionSetting);
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _loadExpansionSetting() async {
    final enabled = await ref
        .read(settingsRepositoryProvider)
        .getExpansionEnabled();
    if (!mounted) {
      return;
    }
    setState(() {
      _expansionEnabled = enabled;
    });
  }

  Future<void> _saveHistoryOnce() async {
    if (_savedHistory || !mounted) {
      return;
    }
    _savedHistory = true;
    try {
      final id = await ref
          .read(historyRepositoryProvider)
          .save(
            report: _report,
            source: widget.source,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          );
      if (mounted) {
        _savedHistoryId = id;
      }
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
      );
    }
  }

  Uri? get _openableUri {
    if (_report.kind != PayloadKind.url) {
      return null;
    }
    final uri = Uri.tryParse(_report.input);
    if (uri == null) {
      return null;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return null;
    }
    if (!uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  String? get _listTarget {
    final domain = _report.registrableDomain;
    if (domain != null && domain.isNotEmpty) {
      return domain;
    }
    final vpa = _report.upi?.payeeVpa;
    if (vpa != null && vpa.isNotEmpty) {
      return vpa;
    }
    return null;
  }

  List<Finding> get _sortedFindings {
    final copy = List<Finding>.of(_report.findings);
    copy.sort((a, b) {
      final sev = b.severity.index.compareTo(a.severity.index);
      if (sev != 0) {
        return sev;
      }
      return b.weight.compareTo(a.weight);
    });
    return copy;
  }

  Future<void> _copyInput() async {
    await Clipboard.setData(ClipboardData(text: _report.input));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  Future<void> _expandRedirects(Uri uri) async {
    if (_expanding) {
      return;
    }
    final token = await ConfirmExpandDialog.show(
      context,
      uri: uri,
      readableHost: _report.displayTarget,
    );
    if (token == null || !mounted || _expanding) {
      return;
    }

    setState(() {
      _expanding = true;
    });

    final bool enabled;
    try {
      enabled = await ref
          .read(settingsRepositoryProvider)
          .getExpansionEnabled();
    } on Object {
      if (mounted) {
        setState(() {
          _expanding = false;
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    if (!enabled) {
      setState(() {
        _expanding = false;
        _expansionEnabled = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppMessages.textFor(AppMessages.eExpandDisabled)),
        ),
      );
      return;
    }

    final cancelToken = CancelToken();
    setState(() {
      _cancelToken = cancelToken;
    });

    ExpansionResult? result;
    try {
      final service = ref.read(expansionServiceFactoryProvider)(() => enabled);
      result = await service.expand(uri, token, cancel: cancelToken);
      if (!mounted) {
        return;
      }
      setState(() {
        _expansionResult = result;
      });
    } on ExpansionDisabled {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppMessages.textFor(AppMessages.eExpandDisabled)),
        ),
      );
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppMessages.textFor(AppMessages.eExpandHttpError)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _expanding = false;
          _cancelToken = null;
        });
      }
    }

    final historyId = _savedHistoryId;
    if (result != null && historyId != null && mounted) {
      try {
        await ref
            .read(historyRepositoryProvider)
            .updateExpansionJson(historyId, jsonEncode(result.toJson()));
      } on Object {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
        );
      }
    }
  }

  Future<void> _openInBrowser(Uri uri) async {
    final confirmation = await ConfirmOpenDialog.show(
      context,
      uri: uri,
      isDangerous: _report.verdict == Verdict.dangerous,
      registrableDomain: _report.registrableDomain,
    );
    if (confirmation == null || !mounted) {
      return;
    }
    final launched = await ref.read(guardedLauncherProvider).open(confirmation);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open link.')));
    }
  }

  Future<void> _addToList(ListKind kind, String target) async {
    if (kind == ListKind.allow && _report.verdict == Verdict.dangerous) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Allow dangerous target?'),
          content: Text(
            'This target was flagged as dangerous. Add $target to your allow list?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Allow'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }

    try {
      await ref
          .read(listsRepositoryProvider)
          .add(
            kind,
            target,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          );
      final currentLists = ref.read(userListsProvider);
      final allow = Set<String>.of(currentLists.allow);
      final deny = Set<String>.of(currentLists.deny);
      if (kind == ListKind.allow) {
        deny.remove(target);
        allow.add(target);
      } else {
        allow.remove(target);
        deny.add(target);
      }
      final updated = QuishEngine(
        lists: UserLists(allow: allow, deny: deny),
      ).analyze(_report.input);
      if (!mounted) {
        return;
      }
      setState(() {
        _report = updated;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppMessages.textFor(AppMessages.eDb))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final openUri = _openableUri;
    final listTarget = _listTarget;
    final findings = _sortedFindings;
    final displayTarget = _report.displayTarget ?? _report.input;
    final isDangerous = _report.verdict == Verdict.dangerous;

    final summaryColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerdictBanner(
          verdict: _report.verdict,
          score: _report.score,
          hasRiskFindings: _report.findings.any(
            (f) => f.severity != Severity.info,
          ),
        ),
        if (widget.truncated) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Shared text was truncated at 4,096 characters; the end of a link may be missing.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checked target',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: _HighlightedTarget(
                    target: displayTarget,
                    registrableDomain: _report.registrableDomain,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (isDangerous)
              FilledButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Go back'),
              ),
            Semantics(
              button: true,
              label: 'Copy $displayTarget',
              child: isDangerous
                  ? OutlinedButton.icon(
                      onPressed: _copyInput,
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy'),
                    )
                  : FilledButton.tonalIcon(
                      onPressed: _copyInput,
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy'),
                    ),
            ),
            if (openUri != null)
              Semantics(
                button: true,
                label: 'Open $displayTarget in browser',
                child: isDangerous
                    ? OutlinedButton.icon(
                        onPressed: () => _openInBrowser(openUri),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open in browser'),
                      )
                    : FilledButton.icon(
                        onPressed: () => _openInBrowser(openUri),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open in browser'),
                      ),
              ),
            if (openUri != null && _expansionEnabled)
              Semantics(
                button: true,
                label: 'Expand redirects for $displayTarget',
                child: OutlinedButton.icon(
                  onPressed: _expanding
                      ? null
                      : () => _expandRedirects(openUri),
                  icon: const Icon(Icons.alt_route),
                  label: const Text('Expand redirects'),
                ),
              ),
          ],
        ),
        if (listTarget != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _RememberSection(
            target: listTarget,
            onAllow: () => _addToList(ListKind.allow, listTarget),
            onDeny: () => _addToList(ListKind.deny, listTarget),
          ),
        ],
        if (_expanding) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(child: Text('Expanding redirects…')),
              TextButton(
                onPressed: () => _cancelToken?.cancel(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
        if (_expansionResult != null) ...[
          const SizedBox(height: AppSpacing.lg),
          ExpandResultView(
            result: _expansionResult!,
            initialVerdict: _report.verdict,
          ),
        ],
      ],
    );

    final findingsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Findings (${findings.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (findings.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Text(
                      'No specific warning signs were found. This does not '
                      'guarantee the link or message is safe.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final finding in findings) ...[
            _FindingTile(finding: finding),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Verdict')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 840) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: summaryColumn),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(child: findingsColumn),
                      ],
                    ),
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppTheme.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      summaryColumn,
                      const SizedBox(height: AppSpacing.xl),
                      findingsColumn,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VerdictBanner extends StatelessWidget {
  const _VerdictBanner({
    required this.verdict,
    required this.score,
    required this.hasRiskFindings,
  });

  final Verdict verdict;
  final int score;
  final bool hasRiskFindings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (
      IconData icon,
      String label,
      String guidance,
      Color bg,
      Color fg,
    ) = switch (verdict) {
      Verdict.noFlags => (
        Icons.check_circle_outline,
        'No warning signs found',
        hasRiskFindings
            ? 'Only minor points, listed below. Still verify who sent this before trusting it.'
            : 'Still verify who sent this before trusting it.',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      Verdict.caution => (
        Icons.warning_amber_rounded,
        'Caution',
        'Review the reasons below carefully before opening or paying.',
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      Verdict.dangerous => (
        Icons.dangerous_outlined,
        'Dangerous',
        'Do not open this link or pay unless you are certain it is safe.',
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 32),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: fg, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  guidance,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightedTarget extends StatelessWidget {
  const _HighlightedTarget({
    required this.target,
    this.registrableDomain,
    this.style,
  });

  final String target;
  final String? registrableDomain;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final reg = registrableDomain;
    if (reg == null || reg.isEmpty) {
      return Text(target, style: style, softWrap: true);
    }
    final idx = target.toLowerCase().lastIndexOf(reg.toLowerCase());
    if (idx < 0) {
      return Text(target, style: style, softWrap: true);
    }
    final prefix = target.substring(0, idx);
    final match = target.substring(idx, idx + reg.length);
    final suffix = target.substring(idx + reg.length);

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (prefix.isNotEmpty) TextSpan(text: prefix),
          TextSpan(
            text: match,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (suffix.isNotEmpty) TextSpan(text: suffix),
        ],
      ),
      softWrap: true,
    );
  }
}

class _FindingTile extends StatelessWidget {
  const _FindingTile({required this.finding});

  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (
      IconData icon,
      String label,
      Color color,
    ) = switch (finding.severity) {
      Severity.critical => (Icons.dangerous, 'Critical risk', scheme.error),
      Severity.high => (Icons.error_outline, 'High risk', scheme.error),
      Severity.medium => (
        Icons.warning_amber_rounded,
        'Medium risk',
        scheme.tertiary,
      ),
      Severity.low => (Icons.info_outline, 'Low risk', scheme.primary),
      Severity.info => (Icons.info_outline, 'Info', scheme.primary),
    };

    return Card(
      child: ExpansionTile(
        leading: Icon(icon, color: color),
        title: Text(finding.title),
        subtitle: Text(label),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(finding.explanation),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Weight: ${finding.weight}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (finding.evidence != null && finding.evidence!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                'Evidence: ${finding.evidence}',
                style: theme.textTheme.bodySmall,
                softWrap: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RememberSection extends StatelessWidget {
  const _RememberSection({
    required this.target,
    required this.onAllow,
    required this.onDeny,
  });

  final String target;
  final VoidCallback onAllow;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
    );
    final allowButton = Semantics(
      button: true,
      label: 'Add $target to allow list',
      child: OutlinedButton.icon(
        style: buttonStyle,
        onPressed: onAllow,
        icon: const Icon(Icons.check),
        label: const Text('Always allow'),
      ),
    );
    final denyButton = Semantics(
      button: true,
      label: 'Add $target to deny list',
      child: OutlinedButton.icon(
        style: buttonStyle,
        onPressed: onDeny,
        icon: const Icon(Icons.block),
        label: const Text('Always flag'),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Remember $target', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Always allow drops minor findings for it. Always flag marks it as dangerous.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final sideBySide = constraints.maxWidth >= 360 && textScale <= 1.2;
            if (sideBySide) {
              return Row(
                children: [
                  Expanded(child: allowButton),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: denyButton),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                allowButton,
                const SizedBox(height: AppSpacing.sm),
                denyButton,
              ],
            );
          },
        ),
      ],
    );
  }
}
