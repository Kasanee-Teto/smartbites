import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'avatar accepts a bundled photo and falls back for missing images',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfileAvatar(assetPath: 'assets/images/logos/logo.png'),
        ),
      );
      await tester.pumpAndSettle();
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/logos/logo.png',
      );
      expect(image.fit, BoxFit.cover);
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfileAvatar(assetPath: 'assets/images/missing-avatar.png'),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.text('R'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        const MaterialApp(home: ProfileAvatar(name: '  Sari ')),
      );
      await tester.pumpAndSettle();
      expect(find.text('S'), findsOneWidget);
    },
  );
}
