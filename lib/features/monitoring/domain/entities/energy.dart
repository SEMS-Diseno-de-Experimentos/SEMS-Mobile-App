/// Daily energy reading.
class EnergyReading {
  final String date; // YYYY-MM-DD
  final double kwh;
  final double cost;
  const EnergyReading({required this.date, required this.kwh, required this.cost});

  static double parseEstimatedCost(Map<String, dynamic> json, {double fallbackTariff = 0.78}) {
    final rawCost = json['estimated_cost'] ?? json['cost_estimate_soles'] ?? json['estimated_amount'];
    if (rawCost is num) return rawCost.toDouble();
    final kwh = (json['energy_kwh'] as num?)?.toDouble() ?? 0.0;
    return kwh * fallbackTariff;
  }
}

/// Consumption breakdown per device.
class DeviceConsumption {
  final String deviceId;
  final String deviceName;
  final double kwh;
  final double cost;
  final int pct;
  const DeviceConsumption({
    required this.deviceId,
    required this.deviceName,
    required this.kwh,
    required this.cost,
    required this.pct,
  });
}

/// Energy meter.
class EnergyMeter {
  final String meterId;
  final String name;
  final bool active;
  /// Potencia de la ultima lectura, en kW.
  final double lastReadingKw;
  const EnergyMeter({
    required this.meterId,
    required this.name,
    required this.active,
    required this.lastReadingKw,
  });
}

/// Period comparison.
class PeriodComparison {
  final double currentKwh;
  final double previousKwh;
  final double currentCost;
  final double previousCost;
  final double deltaPct;
  const PeriodComparison({
    required this.currentKwh,
    required this.previousKwh,
    required this.currentCost,
    required this.previousCost,
    required this.deltaPct,
  });
}

/// Period summary (weekly/monthly).
class PeriodSummary {
  final String key;
  final String label;
  final double kwh;
  final double cost;
  const PeriodSummary({
    required this.key,
    required this.label,
    required this.kwh,
    required this.cost,
  });
}

class ConsumptionSummary {
  final List<PeriodSummary> weekly;
  final List<PeriodSummary> monthly;
  const ConsumptionSummary({required this.weekly, required this.monthly});
}
