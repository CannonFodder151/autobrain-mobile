import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';
import '../core/auth_state.dart';
import '../core/api_client.dart';

class ActiveVehicleProvider extends ChangeNotifier {
  ActiveVehicleProvider({required this.auth});
  final AuthState auth;
  ApiClient get api => auth.api;

  List<Vehicle> vehicles = const [];
  Vehicle? active;
  bool loading = false;

  static const _key = 'active_vehicle_id';

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      vehicles = await api.get('/vehicles').then((d) =>
          (d as List).map((e) => Vehicle.fromJson(e as Map<String, dynamic>)).toList());
    } catch (_) {
      vehicles = const [];
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    active = (saved != null)
        ? vehicles.where((v) => v.id == saved).firstOrNull
        : (vehicles.isNotEmpty ? vehicles.first : null);
    if (active == null && vehicles.isNotEmpty) active = vehicles.first;
    loading = false;
    notifyListeners();
  }

  Future<void> setActive(Vehicle v) async {
    active = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, v.id);
    notifyListeners();
  }

  Future<void> remove(Vehicle v) async {
    vehicles = vehicles.where((x) => x.id != v.id).toList();
    if (active?.id == v.id) {
      active = vehicles.isNotEmpty ? vehicles.first : null;
      if (active != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, active!.id);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_key);
      }
    }
    notifyListeners();
  }
}

