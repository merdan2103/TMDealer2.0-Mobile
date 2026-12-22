import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';

void main() {
  test('profile parses address, avatar and computes completion', () {
    final user = CurrentUser.fromJson({
      'id': 1,
      'phone': '+99365000000',
      'first_name': 'Test',
      'last_name': 'User',
      'email': 'test@example.com',
      'email_verified': true,
      'avatar_data': 'data:image/jpeg;base64,AA==',
      'address': {'country': 'TM', 'city': 'Ashgabat', 'line': 'Main 1'},
    });
    expect(user.emailVerified, isTrue);
    expect(user.address['city'], 'Ashgabat');
    expect(user.avatarData, startsWith('data:image'));
    expect(user.completionPercent, 100);
  });

  test('profile keeps pending email separate from confirmed email', () {
    final user = CurrentUser.fromJson({
      'id': 1, 'phone': '+99365000000', 'email': 'old@example.com',
      'email_verified': true, 'pending_email': 'new@example.com',
    });
    expect(user.email, 'old@example.com');
    expect(user.pendingEmail, 'new@example.com');
    expect(user.emailStatus, 'verified');
  });
}
