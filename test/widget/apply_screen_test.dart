import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:careerhub/models/auth_state.dart';
import 'package:careerhub/models/user.dart';
import 'package:careerhub/models/job.dart';
import 'package:careerhub/providers/auth_notifier.dart';
import 'package:careerhub/providers/jobs_notifier.dart';
import 'package:careerhub/screens/apply_screen.dart';

const _testEmail = 'test@example.com';

class FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return const Authenticated(
      user: User(
        id: '1',
        email: _testEmail,
        fullName: 'Test User',
        role: 'candidate',
      ),
    );
  }
}

// Same subclass-override pattern as FakeAuthNotifier: ApplyScreen watches
// jobsProvider to resolve jobId -> Job, so the provider must resolve
// synchronously to a list containing a job with id 'job-1' — otherwise
// the screen sits on jobsAsync.when(loading: ...) forever and none of
// _ApplyForm's fields ever get built.
class FakeJobsNotifier extends JobsNotifier {
  @override
  Future<List<Job>> build() async {
    return [
      Job(
        id: 'job-1',
        title: 'Test Job',
        company: 'Test Co',
        location: 'Remote',
        employmentType: 'Full-time',
        isOpen: true,
      ),
    ];
  }
}

Future<Widget> _buildSubject() async {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(FakeAuthNotifier.new),
      jobsProvider.overrideWith(FakeJobsNotifier.new),
    ],
  );
  await container.read(authProvider.future);
  await container.read(jobsProvider.future);

  return UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      home: ApplyScreen(jobId: 'job-1'),
    ),
  );
}

/// Finds the editable TextField that belongs to a given field label,
/// by walking up from the label Text to its nearest TextField ancestor.
Finder _fieldByLabel(String label) {
  return find.ancestor(
    of: find.text(label),
    matching: find.byType(TextField),
  );
}

/// The form is long enough that Submit sits below the default 800x600
/// test viewport, inside a SingleChildScrollView. tester.tap() computes
/// a tap offset from the widget's actual position, so tapping an
/// off-screen button silently misses — ensureVisible() scrolls it into
/// view first, the same way a real user would scroll down to reach it.
Future<void> _tapSubmit(WidgetTester tester) async {
  final submitButton = find.widgetWithText(FilledButton, 'Submit application');
  await tester.ensureVisible(submitButton);
  await tester.pumpAndSettle();
  await tester.tap(submitButton);
  await tester.pumpAndSettle();
}

Future<void> _enterTextInField(
    WidgetTester tester,
    String label,
    String text,
    ) async {
  final field = _fieldByLabel(label);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  group('ApplyScreen form validation', () {
    testWidgets('email field is pre-populated from the authenticated user',
            (tester) async {
          await tester.pumpWidget(await _buildSubject());
          await tester.pumpAndSettle();

          expect(find.text(_testEmail), findsOneWidget);
        });

    testWidgets('submitting an empty form shows required errors',
            (tester) async {
          await tester.pumpWidget(await _buildSubject());
          await tester.pumpAndSettle();

          await _tapSubmit(tester);

          expect(find.text('This field is required.'), findsWidgets);
        });

    testWidgets('cover letter shorter than 50 characters shows a length error',
            (tester) async {
          await tester.pumpWidget(await _buildSubject());
          await tester.pumpAndSettle();

          await _enterTextInField(tester, 'Cover letter', 'Too short');
          await _tapSubmit(tester);

          expect(
            find.text('Cover letter must be at least 50 characters.'),
            findsOneWidget,
          );
        });

    testWidgets('linkedin URL left empty passes validation', (tester) async {
      await tester.pumpWidget(await _buildSubject());
      await tester.pumpAndSettle();

      await _tapSubmit(tester);

      expect(find.text('Enter a valid URL.'), findsNothing);
    });

    testWidgets('linkedin URL with an invalid value shows a URL error',
            (tester) async {
          await tester.pumpWidget(await _buildSubject());
          await tester.pumpAndSettle();

          await _enterTextInField(tester, 'LinkedIn URL (optional)', 'not-a-url');
          await _tapSubmit(tester);

          expect(find.text('Enter a valid URL.'), findsOneWidget);
        });
  });
}
