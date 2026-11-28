import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/monitoring/domain/entities/energy.dart';
import 'package:flutter_application_1/features/monitoring/data/repositories/energy_repository_impl.dart';

void main() {
  group('Energy Sprint 4 helpers', () {
    test('peruCalendarDay converts UTC midnight to previous Peru day', () {
      // 2026-11-25 00:30 UTC is 2026-11-24 19:30 in Peru (UTC-5)
      expect(EnergyRepositoryImpl.peruCalendarDay('2026-11-25T00:30:00Z'), '2026-11-24');
      expect(EnergyRepositoryImpl.peruCalendarDay('invalid-date'), isNull);
      expect(EnergyRepositoryImpl.peruCalendarDay(''), isNull);
    });

    test('parseEstimatedCost prefers API estimated_cost over fallback', () {
      expect(EnergyReading.parseEstimatedCost({'energy_kwh': 10.0, 'estimated_cost': 9.5}), 9.5);
      expect(EnergyReading.parseEstimatedCost({'energy_kwh': 10.0}), closeTo(7.8, 0.001));
    });
  });
}
