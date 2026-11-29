import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:together/app/app.dart';
import 'package:together/app/router.dart';
import 'package:together/features/home/presentation/app_shell.dart';

void main() {
  setUp(() => appRouter.go('/welcome'));

  testWidgets('welcome renders brand and demo entry', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TogetherApp()));
    await tester.pumpAndSettle();
    expect(find.text('together.'), findsOneWidget);
    expect(find.text('Başlayalım'), findsOneWidget);
  });

  testWidgets('onboarding opens language selection before login', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TogetherApp()));
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();
    expect(find.text('Dilini seç'), findsOneWidget);
    expect(find.text('Türkçe'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
  });

  testWidgets('language back button returns safely to welcome', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TogetherApp()));
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Başlayalım'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auth callback deep link is handled by the router', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TogetherApp()));
    appRouter.go(
      'together://login-callback/?error=access_denied&error_code=otp_expired',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app shell has unique floating action button hero tags', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AppShell())),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
