import 'package:flutter_application_1/core/config/api.dart';
import 'package:flutter_application_1/features/subscriptions/domain/entities/billing.dart';
import 'package:flutter_application_1/features/auth/data/repositories/auth_repository_impl.dart';

class SubscriptionsRepositoryImpl {
  static const String _basePlan = '/api/v1/subscription-plans';
  static const String _baseSub = '/api/v1/subscriptions';

  static Future<List<SubscriptionPlan>> getPlans() async {
    final response = await api.get(_basePlan);
    final data = response.data as List;
    return data.map((json) {
      return SubscriptionPlan(
        id: (json['PlanID'] ?? json['plan_id'] ?? '').toString(),
        name: (json['Name'] ?? json['name'] ?? '').toString(),
        price: (json['Price'] as num?)?.toDouble() ?? double.tryParse(json['Price']?.toString() ?? '0') ?? 0.0,
        period: (json['BillingPeriod'] ?? json['billing_period'] ?? 'mes').toString(),
        features: planFeatures(json['PlanFeatures'] as List?),
        recommended: (json['Name'] ?? json['name'] ?? '').toString().toLowerCase().contains('pro'),
      );
    }).toList();
  }

  /// Suscripcion vigente: la pagada si hay una, si no la prueba (en curso o
  /// vencida). Antes la prueba se mostraba como "activa" y sin fecha de fin.
  /// Caracteristicas visibles de un plan, como en la web: con su cupo cuando lo
  /// tiene, y sin el identificador de precio de Stripe, que es interno.
  static List<String> planFeatures(List? crudas) => (crudas ?? [])
      .where((f) => f['FeatureCode']?.toString() != 'STRIPE_PRICE_ID')
      .map((f) {
        final nombre = f['FeatureName']?.toString() ?? '';
        final valor = f['FeatureValue']?.toString() ?? '';
        if (nombre.isEmpty) return valor;
        return valor.isEmpty || valor == 'enabled' || valor == 'true' ? nombre : '$nombre: $valor';
      })
      .where((t) => t.isNotEmpty)
      .toList();

  static Future<Subscription?> getActiveSubscription() async {
    final user = await AuthRepositoryImpl.getMe();
    try {
      final response = await api.get('$_baseSub/users/${user.id}');
      final data = response.data as List;
      String estado(dynamic s) => (s['Status'] ?? s['status'])?.toString().toUpperCase() ?? '';
      final sub = data.where((s) => estado(s) == 'ACTIVE').firstOrNull ??
          data.where((s) => estado(s) == 'TRIAL' || estado(s) == 'EXPIRED').firstOrNull;
      if (sub == null) return null;

      final plans = await getPlans();
      final planId = (sub['PlanID'] ?? sub['plan_id'])?.toString() ?? '';
      final plan = plans.where((p) => p.id == planId).firstOrNull;
      final fin = (sub['EndDate'] ?? sub['end_date'])?.toString();
      final status = switch (estado(sub)) {
        'TRIAL' => SubscriptionStatus.trial,
        'EXPIRED' => SubscriptionStatus.expired,
        _ => SubscriptionStatus.active,
      };
      return Subscription(
        id: (sub['SubscriptionID'] ?? sub['subscription_id'])?.toString() ?? '',
        planId: planId,
        planName: plan?.name ?? 'Plan Comercial',
        status: status,
        renewalDate: (fin ?? '').length >= 10 ? fin!.substring(0, 10) : (fin ?? ''),
        price: plan?.price ?? 0.0,
        period: plan?.period ?? 'mes',
        trialDaysLeft: status == SubscriptionStatus.trial ? trialDaysLeft(fin, DateTime.now()) : null,
      );
    } catch (e) {
      return null;
    }
  }

  /// Dias de prueba que quedan, redondeando hacia arriba: con medio dia por
  /// delante todavia queda "1 dia", no "0".
  static int? trialDaysLeft(String? finIso, DateTime ahora) {
    final fin = finIso == null ? null : DateTime.tryParse(finIso);
    if (fin == null) return null;
    final horas = fin.difference(ahora).inMinutes / 60.0;
    return horas <= 0 ? 0 : (horas / 24).ceil();
  }

  static Future<List<PaymentMethod>> getPaymentMethods() async {
    final user = await AuthRepositoryImpl.getMe();
    try {
      final response = await api.get('/api/v1/payment-methods/user/${user.id}');
      final data = response.data as List;
      return data.map((pm) => PaymentMethod(
        id: (pm['payment_method_id'] ?? pm['method_id'] ?? pm['id'])?.toString() ?? '',
        brand: pm['brand']?.toString() ?? pm['type']?.toString() ?? 'Card',
        last4: pm['last4']?.toString() ?? '4242',
        expMonth: int.tryParse(pm['exp_month']?.toString() ?? '12') ?? 12,
        expYear: int.tryParse(pm['exp_year']?.toString() ?? '2028') ?? 2028,
        primary: pm['is_default'] == true,
      )).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<List<Invoice>> getInvoices() async {
    final user = await AuthRepositoryImpl.getMe();
    try {
      final response = await api.get('/api/v1/payments/user/${user.id}');
      final data = response.data as List;
      return data.map((inv) => Invoice(
        id: (inv['payment_id'] ?? inv['paymentId'] ?? inv['id'])?.toString() ?? '',
        amount: (inv['amount'] as num?)?.toDouble() ?? 0.0,
        status: inv['status']?.toString() ?? 'PAID',
        date: (inv['created_at'] ?? inv['createdAt'])?.toString() ?? DateTime.now().toIso8601String(),
        description: 'Pago de suscripción SEMS',
      )).toList();
    } catch (e) {
      return [];
    }
  }

  /// Pagina a la que vuelve Stripe al terminar el pago. Es la de la web: el
  /// webhook activa el plan en el servidor, y la app lo ve al refrescar.
  static const String _webSubscriptionUrl =
      'https://sems-web-application-fyld.vercel.app/subscription';

  /// Cambia de plan.
  ///
  /// Bajar a un plan mas barato desde uno pagado se hace directo. Subir de
  /// plan, o salir de la prueba gratis, pasa por el pago: antes la app
  /// registraba una tarjeta inventada y un pago simulado y cambiaba el plan
  /// sin cobrar, y el servidor ya no lo permite.
  ///
  /// Devuelve la URL de pago que hay que abrir, o null si el cambio ya se hizo.
  static Future<String?> changePlan(SubscriptionPlan nuevo, Subscription? actual) async {
    final user = await AuthRepositoryImpl.getMe();
    final esBajada = actual != null &&
        actual.status == SubscriptionStatus.active &&
        nuevo.price < actual.price;
    if (esBajada) {
      await api.patch('$_baseSub/${actual.id}/change-plan', data: {'new_plan_id': nuevo.id});
      return null;
    }

    final response = await api.post('/api/v1/payments/checkout-session', data: {
      'user_id': user.id,
      'plan_id': nuevo.id,
      if (actual != null && actual.id.isNotEmpty) 'subscription_id': actual.id,
      'success_url': '$_webSubscriptionUrl?paid=1',
      'cancel_url': _webSubscriptionUrl,
    });
    final data = response.data as Map<String, dynamic>?;
    final url = data?['url']?.toString() ?? data?['checkout_url']?.toString();
    if (url == null || url.isEmpty) {
      throw StateError('checkout session without url');
    }
    return url;
  }
}
