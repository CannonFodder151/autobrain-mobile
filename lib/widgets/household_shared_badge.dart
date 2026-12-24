import 'package:flutter/material.dart';

/// Badge shown on a vehicle row/card when the viewer accesses it through a
/// household (read-only) rather than owning it outright.
class HouseholdSharedBadge extends StatelessWidget {
  const HouseholdSharedBadge({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withOpacity(0.45), width: 1),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.group, size: 12, color: Colors.blueAccent),
          SizedBox(width: 4),
          Text('Shared',
              style: TextStyle(fontSize: 10, color: Colors.blueAccent,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
