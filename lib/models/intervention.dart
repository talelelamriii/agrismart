import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

class Intervention {
  final String id;
  final String parcelleId;
  final TypeIntervention type;
  final DateTime date;
  final double volumeM3;
  final double? dureeH;
  final double doseKg;

  const Intervention({
    this.id = '',
    required this.parcelleId,
    required this.type,
    required this.date,
    this.volumeM3 = 0,
    this.dureeH,
    this.doseKg = 0,
  });

  factory Intervention.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Intervention(
      id: doc.id,
      parcelleId: m['parcelleId'] as String,
      type: TypeIntervention.values.byName(m['type'] as String),
      date: (m['date'] as Timestamp).toDate(),
      volumeM3: (m['volumeM3'] as num?)?.toDouble() ?? 0,
      dureeH: (m['dureeH'] as num?)?.toDouble(),
      doseKg: (m['doseKg'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'parcelleId': parcelleId,
        'type': type.name,
        'date': Timestamp.fromDate(date),
        'volumeM3': volumeM3,
        'dureeH': dureeH,
        'doseKg': doseKg,
      };
}
