import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models.dart';
import '../../core/active_vehicle_provider.dart';

class VehicleSwitcher extends StatelessWidget {
  const VehicleSwitcher({super.key, this.onManage});

  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ActiveVehicleProvider>();
    final active = p.active;
    return PopupMenuButton<Vehicle>(
      tooltip: 'Switch vehicle',
      onSelected: (v) => p.setActive(v),
      itemBuilder: (ctx) => [
        for (final v in p.vehicles)
          PopupMenuItem<Vehicle>(
            value: v,
            child: Row(
              children: [
                if (active?.id == v.id)
                  const Icon(Icons.check, size: 16)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(v.dropdownLabel),
              ],
            ),
          ),
        const PopupMenuDivider(),
        PopupMenuItem<Vehicle>(
          enabled: false,
          child: TextButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.add),
            label: const Text('Manage vehicles'),
          ),
        ),
      ],
      child: Chip(
        avatar: const Icon(Icons.directions_car, size: 16),
        label: Text(active?.dropdownLabel ?? 'No vehicle'),
      ),
    );
  }
}
"