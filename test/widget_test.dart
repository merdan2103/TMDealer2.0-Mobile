import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tmdealer_mobile/app/app.dart';

void main() {
  testWidgets('TMDealer Mobile shell starts successfully', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TMDealerApp()));
    await tester.pumpAndSettle();

    expect(find.text('TMDealer 2.0'), findsOneWidget);
    expect(
      find.text('Технический каркас готов. Пользовательские экраны появятся после утверждения API-контракта.'),
      findsOneWidget,
    );
    expect(find.byType(PopupMenuButton<Locale>), findsOneWidget);
  });
}
