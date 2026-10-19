import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medishop/features/home/presentation/home_screen.dart';
import 'package:medishop/features/shop/presentation/products_screen.dart';

class _TestHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _TestHttpOverrides();

  testWidgets('Home builds without LateInitializationError and renders content',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3500));
    final exception = tester.takeException();

    expect(exception, isNull);
    // Static sections render regardless of network state.
    expect(find.text('Shop by category'), findsOneWidget);

    // Scroll down to bring featured products into viewport
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pump();

    expect(find.text('Featured products'), findsOneWidget);
    expect(find.text('Turmeric Herbal Capsules'), findsOneWidget);

    // Cleanup timers/animations
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Shop builds without LateInitializationError and renders content',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProductsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3500));
    final exception = tester.takeException();

    expect(exception, isNull);
    // Static sections render regardless of network state.
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Herbal Care'), findsOneWidget);

    // With the backend unreachable in tests, the offline fallback catalog must
    // render instead of an empty / error page.
    expect(find.text('Turmeric Herbal Capsules'), findsOneWidget);
    expect(find.text('Neem & Tulsi Face Wash'), findsOneWidget);

    // Cleanup timers/animations
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(seconds: 1));
  });
}
