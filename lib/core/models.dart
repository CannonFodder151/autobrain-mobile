/// Typed models mirroring the backend API schemas.
///
/// Per-domain model files live in `models/` and are wired in here with `part`
/// directives, so the single `library models` scope keeps all existing
/// `import 'package:autobrain/core/models.dart'` call sites unchanged.
library models;

import 'dart:convert';

part 'models/fuel_history.dart';
part 'models/vehicle.dart';
part 'models/service.dart';
part 'models/service_plan.dart';
part 'models/fuel.dart';
part 'models/diagnostic.dart';
part 'models/trip.dart';
part 'models/obd.dart';
part 'models/coverage.dart';
part 'models/modification.dart';
part 'models/part.dart';
part 'models/receipt.dart';
part 'models/valuation.dart';
part 'models/analytics.dart';
part 'models/insights_pack.dart';
part 'models/timeline.dart';
part 'models/electricity.dart';
part 'models/shop_mechanic.dart';
part 'models/vass.dart';
part 'models/household.dart';
