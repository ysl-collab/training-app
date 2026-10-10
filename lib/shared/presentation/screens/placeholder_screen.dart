import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// This barrel file exports placeholder screens to ensure compilation
// Implement full screens in corresponding feature directories

// ─── Placeholder for screens not yet implemented ───────────────────────────

/// Generic placeholder screen for future implementation
class PlaceholderScreen extends StatelessWidget {
  final String title;
  final String? description;

  const PlaceholderScreen({
    super.key,
    required this.title,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  border:
                      Border.all(color: theme.colorScheme.primary, width: 2.5),
                ),
                child: const Center(
                  child: Text('🚧', style: TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 24),
              Text(title, style: theme.textTheme.headlineSmall),
              if (description != null) ...[
                const SizedBox(height: 8),
                Text(description!,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center),
              ],
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: const Text('НАЗАД'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
