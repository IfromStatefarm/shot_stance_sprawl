import 'package:cloud_firestore/cloud_firestore.dart';

class TeamLicensePlan {
  final String productId;
  final int capacity;
  final int annualUsd;
  const TeamLicensePlan(this.productId, this.capacity, this.annualUsd);

  String get annualPrice => '\$$annualUsd';
  String get perWrestlerPrice =>
      '\$${(annualUsd / capacity).toStringAsFixed(2)}';

  static const all = [
    TeamLicensePlan('snap_go_team_15_annual', 15, 199),
    TeamLicensePlan('snap_go_team_30_annual', 30, 349),
    TeamLicensePlan('snap_go_team_50_annual', 50, 499),
    TeamLicensePlan('snap_go_team_100_annual', 100, 799),
  ];
}

class TeamLicense {
  final bool verifiedActive;
  final int capacity;
  final String productId;
  final String status;
  final DateTime? expiresAt;
  const TeamLicense(
      {required this.verifiedActive,
      required this.capacity,
      required this.productId,
      required this.status,
      required this.expiresAt});

  bool get isActive =>
      verifiedActive && (expiresAt?.isAfter(DateTime.now()) ?? false);

  factory TeamLicense.fromMap(Map<String, dynamic> map) {
    final expiry = map['expiresAt'];
    return TeamLicense(
      verifiedActive: map['active'] == true,
      capacity: (map['capacity'] as num?)?.toInt() ?? 0,
      productId: map['productId'] as String? ?? '',
      status: map['status'] as String? ?? 'inactive',
      expiresAt: expiry is Timestamp
          ? expiry.toDate()
          : expiry is DateTime
              ? expiry
              : expiry is String
                  ? DateTime.tryParse(expiry)
                  : null,
    );
  }
}
