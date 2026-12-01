import 'package:flutter_application_1/core/config/api.dart';
import 'package:flutter_application_1/features/monitoring/domain/entities/energy.dart';
import 'package:flutter_application_1/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_application_1/features/devices/data/repositories/devices_repository_impl.dart';
import 'package:flutter_application_1/features/devices/domain/entities/device.dart';

class EnergyRepositoryImpl {
  static const String _metersBase = '/api/v1/energy-meters';
  static const String _consumptionsBase = '/api/v1/device-consumptions';
  static const String _readingsBase = '/api/v1/energy-readings';

  static String? peruCalendarDay(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) return null;
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) return null;
    final peruTime = parsed.toUtc().subtract(const Duration(hours: 5));
    final y = peruTime.year.toString().padLeft(4, '0');
    final m = peruTime.month.toString().padLeft(2, '0');
    final d = peruTime.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<List<EnergyMeter>> getMeters() async {
    try {
      final user = await AuthRepositoryImpl.getMe();
      final res = await api.get('$_metersBase/user/${user.id}');
      // Ultima potencia medida por medidor. Antes se mostraba max_power_watts,
      // que es la capacidad del equipo en W, rotulada como si fuera energia.
      final ultima = <String, double>{};
      try {
        final lecturas = await api.get('$_readingsBase/user/${user.id}', queryParameters: {'limit': 100});
        final ordenadas = (lecturas.data as List).cast<Map>().toList()
          ..sort((a, b) => (b['timestamp']?.toString() ?? '').compareTo(a['timestamp']?.toString() ?? ''));
        for (final l in ordenadas) {
          final id = l['meter_id']?.toString();
          if (id != null && !ultima.containsKey(id)) {
            ultima[id] = ((l['power_watts'] as num?)?.toDouble() ?? 0) / 1000;
          }
        }
      } catch (_) {
        // Sin lecturas el medidor se lista igual, con 0 kW.
      }
      var data = (res.data as List).map((m) {
        final brand = m['brand']?.toString() ?? 'SEMS';
        final model = m['model']?.toString() ?? m['meter_serial']?.toString() ?? 'Meter';
        final statusStr = m['status']?.toString().toUpperCase() ?? '';
        final isActive = statusStr == 'ACTIVE' || statusStr == '0';
        return EnergyMeter(
          meterId: m['id']?.toString() ?? '',
          name: '$brand $model',
          active: isActive,
          lastReadingKw: ultima[m['id']?.toString()] ?? 0.0,
        );
      }).toList();
      if (data.isNotEmpty) return data;
      throw Exception();
    } catch (_) {
      final devices = await DevicesRepositoryImpl.getDevices();
      final activeDevices = devices.where((d) => d.status == DeviceStatus.active).toList();
      if (activeDevices.isEmpty) return [];

      return [
        EnergyMeter(meterId: 'mock-meter', name: 'SEMS SmartMeter Commercial', active: true, lastReadingKw: activeDevices.length * 20.0),
      ];
    }
  }

  static Future<List<DeviceConsumption>> getConsumptionBreakdown(String start, String end) async {
    try {
      final user = await AuthRepositoryImpl.getMe();
      final res = await api.get('$_consumptionsBase/user/${user.id}');
      final List allConsumptions = res.data as List;
      if (allConsumptions.isEmpty) throw Exception();
      
      double totalAllKwh = 0.0;
      for (var d in allConsumptions) {
        totalAllKwh += (d['total_kwh'] as num?)?.toDouble() ?? 0.0;
      }
      return allConsumptions.map((d) {
        double kwh = (d['total_kwh'] as num?)?.toDouble() ?? 0.0;
        return DeviceConsumption(
          deviceId: d['device_id']?.toString() ?? '',
          deviceName: d['device_name']?.toString() ?? 'Equipo',
          kwh: kwh,
          cost: (d['cost_estimate_soles'] as num?)?.toDouble() ?? (kwh * 0.78),
          pct: totalAllKwh > 0 ? ((kwh / totalAllKwh) * 100).round() : 0,
        );
      }).toList();
    } catch (_) {
      final devices = await DevicesRepositoryImpl.getDevices();
      final activeDevices = devices.where((d) => d.status == DeviceStatus.active).toList();
      if (activeDevices.isEmpty) return [];

      double totalAllKwh = 0.0;
      List<DeviceConsumption> breakdown = [];
      
      for (int i = 0; i < activeDevices.length; i++) {
        double kwh = 20.0 - (i * 2.5);
        if (kwh < 2.0) kwh = 2.0;
        totalAllKwh += kwh;
        breakdown.add(DeviceConsumption(
          deviceId: activeDevices[i].deviceId,
          deviceName: activeDevices[i].deviceName,
          kwh: kwh,
          cost: kwh * 0.78,
          pct: 0,
        ));
      }

      return breakdown.map((d) => DeviceConsumption(
        deviceId: d.deviceId,
        deviceName: d.deviceName,
        kwh: d.kwh,
        cost: d.cost,
        pct: totalAllKwh > 0 ? ((d.kwh / totalAllKwh) * 100).round() : 0,
      )).toList();
    }
  }

  static Future<ConsumptionSummary> getSummaries() async {
    try {
      final user = await AuthRepositoryImpl.getMe();
      final res = await api.get('$_readingsBase/user/${user.id}', queryParameters: {'limit': 100});
      final list = res.data as List;
      if (list.isEmpty) throw Exception();
      
      double totalKwh = 0.0;
      double totalCost = 0.0;
      for (var r in list) {
        totalKwh += (r['energy_kwh'] as num?)?.toDouble() ?? 0.0;
        totalCost += EnergyReading.parseEstimatedCost(Map<String, dynamic>.from(r as Map));
      }
      
      return ConsumptionSummary(
        weekly: [
           PeriodSummary(key: 'w1', label: 'Sem 1', kwh: totalKwh * 0.25, cost: totalCost * 0.25),
           PeriodSummary(key: 'w2', label: 'Sem 2', kwh: totalKwh * 0.25, cost: totalCost * 0.25),
           PeriodSummary(key: 'w3', label: 'Sem 3', kwh: totalKwh * 0.25, cost: totalCost * 0.25),
           PeriodSummary(key: 'w4', label: 'Sem 4', kwh: totalKwh * 0.25, cost: totalCost * 0.25),
        ],
        monthly: [
           PeriodSummary(key: 'm1', label: 'Actual', kwh: totalKwh, cost: totalCost),
        ],
      );
    } catch (_) {
      final devices = await DevicesRepositoryImpl.getDevices();
      final activeDevices = devices.where((d) => d.status == DeviceStatus.active).toList();
      if (activeDevices.isEmpty) {
        return const ConsumptionSummary(
          weekly: [
             PeriodSummary(key: 'w1', label: 'Sem 1', kwh: 0, cost: 0),
             PeriodSummary(key: 'w2', label: 'Sem 2', kwh: 0, cost: 0),
             PeriodSummary(key: 'w3', label: 'Sem 3', kwh: 0, cost: 0),
             PeriodSummary(key: 'w4', label: 'Sem 4', kwh: 0, cost: 0),
          ],
          monthly: [
             PeriodSummary(key: 'm1', label: 'Actual', kwh: 0, cost: 0),
          ],
        );
      }

      double totalMonthKwh = activeDevices.length * 20.0;
      double weekAvg = totalMonthKwh / 4;

      return ConsumptionSummary(
        weekly: [
           PeriodSummary(key: 'w1', label: 'Sem 1', kwh: weekAvg * 0.8, cost: weekAvg * 0.8 * 0.78),
           PeriodSummary(key: 'w2', label: 'Sem 2', kwh: weekAvg * 1.1, cost: weekAvg * 1.1 * 0.78),
           PeriodSummary(key: 'w3', label: 'Sem 3', kwh: weekAvg * 0.9, cost: weekAvg * 0.9 * 0.78),
           PeriodSummary(key: 'w4', label: 'Sem 4', kwh: weekAvg * 1.2, cost: weekAvg * 1.2 * 0.78),
        ],
        monthly: [
           PeriodSummary(key: 'm1', label: 'Actual', kwh: totalMonthKwh, cost: totalMonthKwh * 0.78),
        ],
      );
    }
  }

  static Future<void> deactivateMeter(String meterId) async {
    await api.patch('$_metersBase/$meterId/deactivate');
  }
}
