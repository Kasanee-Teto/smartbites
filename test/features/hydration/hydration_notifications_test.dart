import 'package:budget_bites/features/hydration/services/hydration_notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'native facade keeps alert sound and unsupported browser delivery',
    () async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
              calls.add(call);
              return null;
            });
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      expect(supportsBrowserReminders, isFalse);
      expect(await requestDrinkNotification(), 'unsupported');
      prepareDrinkSound();
      playDrinkSound(alarm: false);
      playDrinkSound(alarm: true);
      showDrinkNotification();
      clearDrinkNotification();
      var snoozed = false;
      listenForDrinkSnooze((_) => snoozed = true)();
      await Future<void>.delayed(Duration.zero);

      expect(snoozed, isFalse);
      expect(calls, hasLength(2));
      for (final call in calls) {
        expect(call.method, 'SystemSound.play');
        expect(call.arguments, 'SystemSoundType.alert');
      }
    },
  );
}
