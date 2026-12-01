import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/subscriptions/data/repositories/subscriptions_repository_impl.dart';

void main() {
  group('trialDaysLeft', () {
    final ahora = DateTime.utc(2026, 12, 1, 12);

    test('cuenta los dias que quedan redondeando hacia arriba', () {
      expect(SubscriptionsRepositoryImpl.trialDaysLeft('2026-12-31T00:00:00Z', ahora), 30);
      expect(SubscriptionsRepositoryImpl.trialDaysLeft('2026-12-01T18:00:00Z', ahora), 1);
    });

    test('una prueba vencida tiene cero dias, no negativos', () {
      expect(SubscriptionsRepositoryImpl.trialDaysLeft('2026-11-30T00:00:00Z', ahora), 0);
    });

    test('sin fecha no se inventa un numero', () {
      expect(SubscriptionsRepositoryImpl.trialDaysLeft(null, ahora), isNull);
      expect(SubscriptionsRepositoryImpl.trialDaysLeft('no-es-fecha', ahora), isNull);
    });
  });

  group('planFeatures', () {
    test('muestra el cupo y oculta el precio de Stripe', () {
      final f = SubscriptionsRepositoryImpl.planFeatures([
        {'FeatureCode': 'SITES_LIMIT', 'FeatureName': 'Locales incluidos', 'FeatureValue': '5'},
        {'FeatureCode': 'PDF_REPORTS', 'FeatureName': 'Reportes en PDF', 'FeatureValue': 'enabled'},
        {'FeatureCode': 'STRIPE_PRICE_ID', 'FeatureName': 'Stripe', 'FeatureValue': 'price_123'},
      ]);
      expect(f, ['Locales incluidos: 5', 'Reportes en PDF']);
    });
  });
}
