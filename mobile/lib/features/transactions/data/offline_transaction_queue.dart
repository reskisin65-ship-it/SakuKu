// ignore_for_file: prefer_initializing_formals

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'offline_transaction.dart';

typedef DatabaseOpener = Future<Database> Function(String path);

class OfflineTransactionQueue {
  OfflineTransactionQueue({
    DatabaseOpener? opener,
    String databasePath = 'sakuku_offline.db',
  }) : _opener = opener,
       _databasePath = databasePath;

  final DatabaseOpener? _opener;
  final String _databasePath;
  Database? _database;

  Future<bool> enqueue(Map<String, dynamic> payload) async {
    final clientUuid = payload['client_uuid'];
    if (clientUuid is! String || clientUuid.isEmpty) {
      throw ArgumentError('client_uuid wajib diisi.');
    }

    final database = await _open();
    final inserted = await database.insert('transaction_queue', {
      'client_uuid': clientUuid,
      'payload': jsonEncode(payload),
      'status': 'pending',
      'attempt_count': 0,
      'last_error': null,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return inserted > 0;
  }

  Future<List<OfflineTransaction>> getAll() async {
    final database = await _open();
    final rows = await database.query(
      'transaction_queue',
      orderBy: 'created_at ASC',
    );
    return rows.map(OfflineTransaction.fromRow).toList();
  }

  Future<List<OfflineTransaction>> getPending() async {
    final database = await _open();
    final rows = await database.query(
      'transaction_queue',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );
    return rows.map(OfflineTransaction.fromRow).toList();
  }

  Future<int> count() async {
    final database = await _open();
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM transaction_queue',
    );
    return result.first['count'] as int;
  }

  Future<void> markNetworkFailure(String clientUuid, String error) async {
    final database = await _open();
    await database.rawUpdate(
      '''
        UPDATE transaction_queue
        SET status = ?, attempt_count = attempt_count + 1, last_error = ?
        WHERE client_uuid = ?
      ''',
      ['pending', error, clientUuid],
    );
  }

  Future<void> markRejected(String clientUuid, String reason) async {
    final database = await _open();
    await database.update(
      'transaction_queue',
      {'status': 'rejected', 'last_error': reason},
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<void> retry(String clientUuid) async {
    final database = await _open();
    await database.update(
      'transaction_queue',
      {'status': 'pending', 'last_error': null},
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<void> retryRejected() async {
    final database = await _open();
    await database.update(
      'transaction_queue',
      {'status': 'pending', 'last_error': null},
      where: 'status = ?',
      whereArgs: ['rejected'],
    );
  }

  Future<void> delete(String clientUuid) async {
    final database = await _open();
    await database.delete(
      'transaction_queue',
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<Database> _open() async {
    if (_database != null) {
      return _database!;
    }

    final database = _opener == null
        ? await openDatabase(
            _databasePath,
            version: 1,
            onCreate: (database, _) async {
              await database.execute('''
                CREATE TABLE transaction_queue (
                  client_uuid TEXT PRIMARY KEY,
                  payload TEXT NOT NULL,
                  status TEXT NOT NULL,
                  attempt_count INTEGER NOT NULL DEFAULT 0,
                  last_error TEXT,
                  created_at TEXT NOT NULL
                )
              ''');
            },
          )
        : await _opener(_databasePath);

    if (_opener != null) {
      await database.execute('''
        CREATE TABLE IF NOT EXISTS transaction_queue (
          client_uuid TEXT PRIMARY KEY,
          payload TEXT NOT NULL,
          status TEXT NOT NULL,
          attempt_count INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          created_at TEXT NOT NULL
        )
      ''');
    }

    _database = database;
    return database;
  }
}
