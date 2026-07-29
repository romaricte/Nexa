import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/design_system/components/nexa_button.dart';

void main() {
  testWidgets('NexaButton transmet son action', (tester) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NexaButton(label: 'Continuer', onPressed: () => pressed = true),
        ),
      ),
    );

    await tester.tap(find.text('Continuer'));

    expect(pressed, isTrue);
  });
}
