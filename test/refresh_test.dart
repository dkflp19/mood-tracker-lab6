import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood_tracker/data/fake_mood_server.dart';
import 'package:mood_tracker/data/lab_refresh_fixture.dart';
import 'package:mood_tracker/state/api_client_provider.dart';
import 'package:mood_tracker/state/mood_entries_notifier.dart';
import 'package:mood_tracker/state/session_notifier.dart';

void main() {
  test('a second refresh while one runs sends no second request', () async {
    final fixture = LabRefreshFixture(delay: const Duration(milliseconds: 20));
    final container = ProviderContainer.test(
      overrides: [
        httpClientProvider.overrideWithValue(fixture.client),
        sessionProvider.overrideWithBuild(
          (ref, notifier) => const Session.signedIn(FakeMoodServer.accessToken),
        ),
      ],
    );
    container.listen(moodEntriesProvider, (previous, next) {}); // keep it alive
    await container.read(moodEntriesProvider.future); // the first load
    expect(fixture.listRequests, 1);

    final notifier = container.read(moodEntriesProvider.notifier);
    notifier.refresh();
    // Reading the state runs the reload now, so the second tap really
    // arrives while a request is pending (as it would in the app).
    expect(container.read(moodEntriesProvider).isLoading, isTrue);
    notifier.refresh(); // the second tap

    final entries = await container.read(moodEntriesProvider.future);
    expect(fixture.listRequests, 2); // more without the guard
    expect(entries, hasLength(6));
  });
}
