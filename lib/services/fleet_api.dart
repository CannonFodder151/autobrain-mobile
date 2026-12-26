import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';

class FleetVehicle {
  final String id;
  final String name;
  final String? driver;
  final String status; // online/offline/moving/idle/alert
  final double? lat;
  final double? lng;
  final double? speedKph;
  final double? headingDeg;
  final DateTime? lastSeen;
  const FleetVehicle({
    required this.id,
    required this.name,
    this.driver,
    required this.status,
    this.lat,
    this.lng,
    this.speedKph,
    this.headingDeg,
    this.lastSeen,
  });
  factory FleetVehicle.fromJson(Map<String, dynamic> j) => FleetVehicle(
        id: j['id'].toString(),
        name: (j['name'] ?? j['nickname'] ?? 'Vehicle').toString(),
        driver: j['driver']?.toString(),
        status: (j['status'] ?? 'offline').toString(),
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        speedKph: (j['speed_kph'] as num?)?.toDouble(),
        headingDeg: (j['heading_deg'] as num?)?.toDouble(),
        lastSeen: j['last_seen'] != null ? DateTime.tryParse(j['last_seen'].toString()) : null,
      );
}

class FleetAlert {
  final String id;
  final String vehicleId;
  final String? vehicleName;
  final String severity; // info/warn/critical
  final String message;
  final DateTime? createdAt;
  final bool acked;
  const FleetAlert({
    required this.id,
    required this.vehicleId,
    this.vehicleName,
    required this.severity,
    required this.message,
    this.createdAt,
    this.acked = false,
  });
  factory FleetAlert.fromJson(Map<String, dynamic> j) => FleetAlert(
        id: j['id'].toString(),
        vehicleId: (j['vehicle_id'] ?? j['vehicleId']).toString(),
        vehicleName: (j['vehicle_name'] ?? j['vehicleName'])?.toString(),
        severity: (j['severity'] ?? 'info').toString(),
        message: (j['message'] ?? '').toString(),
        createdAt: j['created_at'] != null ? DateTime.tryParse(j['created_at'].toString()) : null,
        acked: j['acked'] == true,
      );
}

class FleetApi {
  final ApiClient api;
  FleetApi(this.api);

  Future<List<FleetVehicle>> listVehicles() async {
    final res = await api.get('/fleet/vehicles');
    final list = res is List ? res : (res is Map ? (res['vehicles'] ?? res['data'] ?? []) : []);
    return (list as List).map((e) => FleetVehicle.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<FleetVehicle> getVehicle(String id) async {
    final res = await api.get('/fleet/vehicles/$id');
    return FleetVehicle.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<List<FleetAlert>> listAlerts() async {
    final res = await api.get('/fleet/alerts');
    final list = res is List ? res : (res is Map ? (res['alerts'] ?? res['data'] ?? []) : []);
    return (list as List).map((e) => FleetAlert.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> ackAlert(String id) async {
    await api.post('/fleet/alerts/$id/ack', <String, dynamic>{});
  }
}
