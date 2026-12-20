import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tmdealer_mobile/app/app.dart';

void main() {
  testWidgets('TMDealer Mobile shell starts successfully', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TMDealerApp()));
    await tester.pumpAndSettle();

    expect(find.text('Вход в TMDealer'), findsOneWidget);
    expect(find.text('Номер телефона'), findsOneWidget);
    expect(find.text('Получить код'), findsOneWidget);
    expect(find.byType(PopupMenuButton<Locale>), findsOneWidget);
  });
}
