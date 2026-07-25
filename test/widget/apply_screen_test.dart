import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:careerhub/models/auth_state.dart';
import 'package:careerhub/models/user.dart';
import 'package:careerhub/providers/auth_notifier.dart';
import 'package:careerhub/screens/apply_screen.dart';

const _testEmail = 'test@example.com';

// Subclass-override pattern: hardcode build() to return a known
// Authenticated state synchronously, so ApplyScreen's ref.read(authProvider)
// resolves to a controlled user without touching secure storage, JWTs,
// or biometrics.
class FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return const Authenticated(
      user: User(id: '1', email: _testEmail, displayName: 'Test User'),
    );
  }
}

Future<Widget> _buildSubject() async {
  final container = ProviderContainer(
    overrides: [authProvider.overrideWith(FakeAuthNotifier.new)],
  );
  // ApplyScreen reads authProvider with ref.read (one-time), not
  // ref.watch — so if the provider is still AsyncLoading on the first
  // build, userEmail is locked in as null forever. Awaiting the future
  // here ensures authProvider has already resolved before the widget
  // tree is ever pumped, matching how a real user only reaches this
  // screen after login has long since settled.
  await container.read(authProvider.future);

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

    testWidgets('portfolio URL left empty passes validation', (tester) async {
      await tester.pumpWidget(await _buildSubject());
      await tester.pumpAndSettle();

      await _tapSubmit(tester);

      expect(find.text('Enter a valid URL.'), findsNothing);
    });

    testWidgets('portfolio URL with an invalid value shows a URL error',
            (tester) async {
          await tester.pumpWidget(await _buildSubject());
          await tester.pumpAndSettle();

          await _enterTextInField(tester, 'Portfolio URL (optional)', 'not-a-url');
          await _tapSubmit(tester);

          expect(find.text('Enter a valid URL.'), findsOneWidget);
        });
  });
}
