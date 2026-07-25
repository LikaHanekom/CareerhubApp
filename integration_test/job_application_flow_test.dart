// integration_test/job_application_flow_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:patrol/patrol.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:careerhub/main.dart' as app;

// ---------------------------------------------------------------------
// Replace with real seed credentials from your backend's seed data.
// Never commit real production credentials.
// ---------------------------------------------------------------------
const _testUsername = 'alika'; // TODO: replace with your seeded test username
const _testPassword = 'REPLACE_WITH_REAL_SEED_PASSWORD';

void main() {
  patrolTest(
    'complete job application flow: login, browse, apply, submit',
        ($) async {
      // Step 1 — Cold launch, no token stored, redirect to /login.
      await $.pumpWidgetAndSettle(const app.CareerHubApp());

      expect($('CareerHub'), findsWidgets);
      expect($('Sign in to continue'), findsOneWidget);

      // Step 2 — Login. Username first TextField, password second.
      await $(TextField).at(0).enterText(_testUsername);
      await $(TextField).at(1).enterText(_testPassword);

      await $(FilledButton).tap();
      await $.pumpAndSettle();

      // Step 3 — OS permission dialog guard.
      if (await $.native.isPermissionDialogVisible()) {
        await $.native.grantPermissionWhenInUse();
        await $.pumpAndSettle();
      }

      // Step 4 — Jobs screen confirmed, at least one job card visible.
      expect($('CareerHub'), findsWidgets);
      expect($(Card), findsWidgets);

      // Step 5 — Job detail.
      await $(Card).at(0).tap();
      await $.pumpAndSettle();

      expect($('Job Details'), findsOneWidget);

      // Step 6 — Navigate to apply.
      await $('Apply now').tap();
      await $.pumpAndSettle();

      // Step 7 — Apply screen loaded.
      expect($(FormBuilderTextField), findsWidgets);

      // Step 8 — Fill the form.
      await $(FormBuilderTextField).at(0).enterText('Patrol Test User');

      await $(#cover_letter).enterText(
        'I am extremely interested in this position and believe my '
            'background and experience make me a strong candidate for '
            'this role at your company.',
      );

      await $(#years_experience).enterText('4');

      await $(#start_date).tap();
      await $.pumpAndSettle();
      await $('OK').tap();
      await $.pumpAndSettle();

      // Portfolio URL left blank deliberately (optional field).

      await $(Checkbox).tap();

      // Step 9 — Submit.
      await $('Submit').tap();
      await $.pumpAndSettle();

      // Step 10 — Confirmation SnackBar.
      expect($('Application submitted!'), findsOneWidget);
    },
  );
}