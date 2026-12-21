import 'dart:convert';

class OfflineTransaction {
  OfflineTransaction({
    required this.clientUuid,
    required this.payload,
    required this.status,
    required this.attemptCount,
    required this.lastError,
    required this.createdAt,
  });

  final String clientUuid;
  final Map<String, dynamic> payload;
  final String status;
  final int attemptCount;
  final String? lastError;
  final DateTime createdAt;

  factory OfflineTransaction.fromRow(Map<String, Object?> row) {
    return OfflineTransaction(
      clientUuid: row['client_uuid'] as String,
      payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
      status: row['status'] as String,
      attemptCount: row['attempt_count'] as int,
      lastError: row['last_error'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
