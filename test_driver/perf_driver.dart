// Cihazdaki ölçümlerin sürücüsü: her traceAction'ın zaman çizelgesini
// build/<anahtar>.timeline_summary.json olarak, diğer raporları
// build/device_perf.json olarak yazar.
//   flutter drive --profile -d <cihaz> \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/device_perf_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) return;
    final rest = <String, Object?>{};
    for (final e in data.entries) {
      final v = e.value;
      if (v is Map<String, dynamic> && v.containsKey('traceEvents')) {
        final summary = driver.TimelineSummary.summarize(
          driver.Timeline.fromJson(v),
        );
        await summary.writeTimelineToFile(
          e.key,
          pretty: true,
          includeSummary: true,
        );
      } else {
        rest[e.key] = v;
      }
    }
    await File(
      'build/device_perf.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(rest));
  },
);
