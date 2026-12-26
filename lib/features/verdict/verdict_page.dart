import 'package:flutter/material.dart';
import 'package:quish_engine/quish_engine.dart';

/// Minimal verdict screen for M3-01; replaced in M3-03.
class VerdictPage extends StatelessWidget {
  const VerdictPage({required this.report, super.key});

  final CheckReport report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verdict')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  report.verdict.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (report.displayTarget != null) ...[
                  const SizedBox(height: 8),
                  Text(report.displayTarget!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
