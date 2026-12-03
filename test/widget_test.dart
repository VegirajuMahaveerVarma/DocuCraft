import 'package:docucraft/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('app displays DocuCraft home screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: DocuCraftApp()),
    );

    expect(find.text('DocuCraft'), findsOneWidget);
    expect(find.text('Scan document'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recent documents'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent documents'), findsOneWidget);
  });
}
