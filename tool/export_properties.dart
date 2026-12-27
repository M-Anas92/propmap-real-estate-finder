// Writes the 12 starter listings to build/seed/properties.json, so that
// tool/seed_firestore.js can upload them to Firestore.
//
// Run from the project folder:   dart run tool/export_properties.dart
import 'dart:convert';
import 'dart:io';

import 'package:propmap/data/sample_properties.dart';

void main() {
  final now = DateTime.now().toUtc();
  final listings = [
    for (final p in sampleProperties)
      {
        'id': p.id,
        ...p.toMap(listedAt: now.subtract(Duration(days: p.listedDaysAgo))),
      }..update('listedAt', (value) => (value as DateTime).toIso8601String()),
  ];
  final file = File('build/seed/properties.json')..createSync(recursive: true);
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(listings));
  stdout.writeln('Wrote ${listings.length} listings to ${file.path}');
}
