import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile edits preserve the avatar and an empty path clears it', () {
    final profile = mockUserProfile.copyWith(
      avatarAsset: 'assets/images/rani.png',
    );
    final updated = profile.copyWith(weeklyBudget: 100000);
    expect(updated.avatarAsset, 'assets/images/rani.png');
    expect(updated.waterTargetMl, profile.waterTargetMl);
    expect(updated.copyWith(avatarAsset: '').avatarAsset, isEmpty);
    expect(mockUserProfile.avatarAsset, 'assets/images/pfp/pfp.png');
  });
}
