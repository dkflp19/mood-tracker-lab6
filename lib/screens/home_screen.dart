import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/api_exceptions.dart';
import '../state/mood_entries_notifier.dart';
import '../widgets/load_error_view.dart';
import '../widgets/mood_card.dart';
import '../widgets/mood_summary.dart';

/// The history: a summary and every entry, newest first.
///
/// Tapping an entry opens its detail screen; the button opens the form for a
/// new entry. Refresh in the app bar loads the list again; the last list
/// stays on screen while it loads and if it fails.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(moodEntriesProvider);
    // The last list, if the state still carries one (during a reload or after
    // a failed one). After a new login the provider is new, so this is null.
    final list = entries.value;
    void refresh() => ref.read(moodEntriesProvider.notifier).refresh();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mood Tracker'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/new'),
        icon: const Icon(Icons.add),
        label: const Text('New entry'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: list == null
                // No list yet: the first load, or a first load that failed.
                ? switch (entries) {
                    AsyncError(:final error) =>
                      LoadErrorView(error: error, onRetry: refresh),
                    _ => LoadingView(retrying: entries.retrying),
                  }
                // A list: keep it on screen whatever happens next.
                : Column(
                    children: [
                      if (entries.isLoading) const LinearProgressIndicator(),
                      if (entries.hasError &&
                          !entries.isLoading &&
                          entries.error is! UnauthorizedException)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Could not refresh. '
                                  '${describeFailure(entries.error!)}',
                                ),
                              ),
                              TextButton(
                                onPressed: refresh,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: list.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No entries yet. Tap New entry to add your '
                                  'first one.',
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView(
                                // Extra space at the bottom, so the button
                                // never hides the last card.
                                padding:
                                    const EdgeInsets.fromLTRB(16, 16, 16, 88),
                                children: [
                                  MoodSummary(entries: list),
                                  const SizedBox(height: 24),
                                  Text(
                                    'History',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  for (final entry in list)
                                    MoodCard(
                                      entry: entry,
                                      onTap: () =>
                                          context.go('/entries/${entry.id}'),
                                    ),
                                ],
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
