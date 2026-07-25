import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:careerhub/models/job.dart';
import 'package:careerhub/widgets/job_card.dart';

// Two fixtures with distinct values across every field the card renders,
// so tests can prove the widget is displaying real data, not hardcoded
// strings.
final _openJob = Job(
  id: '1',
  title: 'Flutter Developer',
  company: 'Acme Corp',
  location: 'Cape Town',
  salary: 45000,
  employmentType: 'Full-time',
  isOpen: true,
);

final _closedJob = Job(
  id: '2',
  title: 'Backend Engineer',
  company: 'Widgets Inc',
  location: 'Remote',
  salary: 60000,
  employmentType: 'Contract',
  isOpen: false,
);

Widget _buildSubject(Job job) {
  return MaterialApp(
    home: Scaffold(
      body: JobCard(job: job),
    ),
  );
}

void main() {
  group('JobCard', () {
    testWidgets('renders title, company, and status chip', (tester) async {
      await tester.pumpWidget(_buildSubject(_openJob));

      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('Acme Corp'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a different fixture renders different values, not hardcoded strings',
            (tester) async {
          await tester.pumpWidget(_buildSubject(_closedJob));

          expect(find.text('Flutter Developer'), findsNothing);
          expect(find.text('Acme Corp'), findsNothing);
          expect(find.text('Backend Engineer'), findsOneWidget);
          expect(find.text('Widgets Inc'), findsOneWidget);
        });

    testWidgets('status badge reflects isOpen, not a static label',
            (tester) async {
          await tester.pumpWidget(_buildSubject(_openJob));
          expect(find.text('Open'), findsOneWidget);
          expect(find.text('Closed'), findsNothing);

          await tester.pumpWidget(_buildSubject(_closedJob));
          expect(find.text('Closed'), findsOneWidget);
          expect(find.text('Open'), findsNothing);
        });
  });
}
