// test/widget_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:c17_mobile/core/auth/auth_provider.dart';
import 'package:c17_mobile/main.dart';

class MockAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return const AuthUnauthenticated();
  }
}

void main() {
  testWidgets('App smoke test initializes C17App', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(MockAuthNotifier.new),
        ],
        child: const C17App(),
      ),
    );
    expect(find.byType(C17App), findsOneWidget);
    // Allow any one-shot delayed animation timers to fire
    await tester.pump(const Duration(milliseconds: 700));
    // Clear widget tree to stop infinite repeat animation controllers
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
