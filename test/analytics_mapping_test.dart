import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Analytics API contract mapping', () {
    test('recommendation applied state reads status and applied_at', () {
      bool isApplied(Map<String, dynamic> r) =>
          r['status']?.toString().toUpperCase() == 'APPLIED' || r['applied_at'] != null;

      expect(isApplied({'status': 'applied'}), isTrue);
      expect(isApplied({'status': 'pending', 'applied_at': '2026-11-24T10:00:00Z'}), isTrue);
      expect(isApplied({'status': 'pending'}), isFalse);
    });

    test('bill prediction confidence derives from error_margin_percentage', () {
      double calcConfidence(num marginPct) => (1.0 - (marginPct.toDouble() / 100.0)).clamp(0.0, 1.0);

      expect(calcConfidence(12), closeTo(0.88, 0.001));
      expect(calcConfidence(0), 1.0);
      expect(calcConfidence(120), 0.0);
    });
  });
}
