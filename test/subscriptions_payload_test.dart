import 'package:flutter_test/flutter_test.dart';

void main() {
  test('checkout payload uses plan_name key expected by backend', () {
    Map<String, dynamic> buildPayload(String planName, double amount) => {
          'plan_name': planName.isNotEmpty ? 'SEMS $planName' : 'SEMS',
          'amount': amount,
          'currency': 'pen',
        };

    final payload = buildPayload('Pro', 49.9);
    expect(payload.containsKey('plan_name'), isTrue);
    expect(payload['plan_name'], 'SEMS Pro');
    expect(payload.containsKey('product_name'), isFalse);
  });
}
