import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/core/presentation/nexa_empty_view.dart';
import 'package:nexa/core/presentation/nexa_error_view.dart';
import 'package:nexa/core/presentation/nexa_loading_view.dart';

void main() {
  testWidgets('les états transversaux sont rendus', (tester) async {
    const states = [
      NexaLoadingView(),
      NexaEmptyView(title: 'Vide', message: 'Aucune donnée'),
      NexaErrorView(),
    ];

    for (final state in states) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: state)));
      expect(state, isNotNull);
    }

    expect(find.text('Impossible de continuer'), findsOneWidget);
  });
}
