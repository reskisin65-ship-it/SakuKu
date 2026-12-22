// ignore_for_file: prefer_initializing_formals

import 'package:sqflite/sqflite.dart';

import 'bank_notification_models.dart';

typedef NotificationDatabaseOpener = Future<Database> Function(String path);

class NotificationConfirmationQueue {
  NotificationConfirmationQueue({
    NotificationDatabaseOpener? opener,
    String databasePath = 'sakuku_notification_confirmations.db',
  }) : _opener = opener,
       _databasePath = databasePath;

  final NotificationDatabaseOpener? _opener;
  final String _databasePath;
  Database? _database;

  Future<bool> enqueuePending(BankNotificationCandidate candidate) async {
    final database = await _open();
    final inserted = await database.insert('notification_confirmation_queue', {
      ...candidate.toRow(),
      'status': 'pending',
      'created_at': _now(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return inserted > 0;
  }

  Future<List<BankNotificationCandidate>> getPending() async {
    final database = await _open();
    final rows = await database.query(
      'notification_confirmation_queue',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );
    return rows.map(BankNotificationCandidate.fromRow).toList();
  }

  Future<BankNotificationCandidate?> getByIdentity(String identity) async {
    final database = await _open();
    final rows = await database.query(
      'notification_confirmation_queue',
      where: 'identity = ?',
      whereArgs: [identity],
      limit: 1,
    );
    return rows.isEmpty ? null : BankNotificationCandidate.fromRow(rows.single);
  }

  Future<BankNotificationCandidate?> getPendingByIdentity(
    String identity,
  ) async {
    final database = await _open();
    final rows = await database.query(
      'notification_confirmation_queue',
      where: "identity = ? AND status = 'pending'",
      whereArgs: [identity],
      limit: 1,
    );
    return rows.isEmpty ? null : BankNotificationCandidate.fromRow(rows.single);
  }

  Future<List<BankNotificationCandidate>> getUnmatchedPending() async {
    final database = await _open();
    final rows = await database.query(
      'notification_confirmation_queue',
      where: "status = 'pending' AND transaction_type != 'transfer'",
      orderBy: 'post_time ASC',
    );
    return rows.map(BankNotificationCandidate.fromRow).toList();
  }

  Future<List<BankNotificationCandidate>> getNotificationReady(
    int nowMilliseconds,
  ) async {
    final database = await _open();
    final rows = await database.query(
      'notification_confirmation_queue',
      where:
          "status = 'pending' AND notification_sent = 0 "
          'AND (hold_until IS NULL OR hold_until <= ?)',
      whereArgs: [nowMilliseconds],
      orderBy: 'created_at ASC',
    );
    return rows.map(BankNotificationCandidate.fromRow).toList();
  }

  Future<bool> pairTransfer(
    BankNotificationCandidate transfer,
    String incomingIdentity,
  ) async {
    final database = await _open();
    return database.transaction((transaction) async {
      final outgoingUpdated = await transaction.update(
        'notification_confirmation_queue',
        transfer.toRow(),
        where: "identity = ? AND status = 'pending'",
        whereArgs: [transfer.identity],
      );
      if (outgoingUpdated != 1) {
        return false;
      }
      final incomingUpdated = await transaction.update(
        'notification_confirmation_queue',
        {'status': 'paired', 'paired_identity': transfer.identity},
        where: "identity = ? AND status = 'pending'",
        whereArgs: [incomingIdentity],
      );
      if (incomingUpdated != 1) {
        throw StateError('Pasangan notifikasi tidak lagi menunggu.');
      }
      return true;
    });
  }

  Future<void> markNotificationSent(String identity) async {
    final database = await _open();
    await database.update(
      'notification_confirmation_queue',
      {'notification_sent': 1},
      where: "identity = ? AND status = 'pending'",
      whereArgs: [identity],
    );
  }

  Future<void> markConfirmed(BankNotificationCandidate candidate) async {
    final database = await _open();
    await database.transaction((transaction) async {
      await transaction.update(
        'notification_confirmation_queue',
        {'status': 'confirmed'},
        where: 'identity = ?',
        whereArgs: [candidate.identity],
      );
      final pairedIdentity = candidate.pairedIdentity;
      if (pairedIdentity != null) {
        await transaction.update(
          'notification_confirmation_queue',
          {'status': 'confirmed'},
          where: 'identity = ?',
          whereArgs: [pairedIdentity],
        );
      }
    });
  }

  Future<void> resetProcessing(String identity) async {
    final database = await _open();
    await database.update(
      'notification_confirmation_queue',
      {'status': 'pending'},
      where: "identity = ? AND status = 'processing'",
      whereArgs: [identity],
    );
  }

  Future<bool> markProcessing(String identity) async {
    final database = await _open();
    final updated = await database.update(
      'notification_confirmation_queue',
      {'status': 'processing'},
      where: "identity = ? AND status = 'pending'",
      whereArgs: [identity],
    );
    return updated == 1;
  }

  Future<void> restoreProcessing() async {
    final database = await _open();
    await database.update('notification_confirmation_queue', {
      'status': 'pending',
    }, where: "status = 'processing'");
  }

  Future<bool> markIgnored(BankNotificationCandidate candidate) async {
    final database = await _open();
    return database.transaction((transaction) async {
      final updated = await transaction.update(
        'notification_confirmation_queue',
        {'status': 'ignored'},
        where: "identity = ? AND status = 'pending'",
        whereArgs: [candidate.identity],
      );
      if (updated != 1) {
        return false;
      }
      final pairedIdentity = candidate.pairedIdentity;
      if (pairedIdentity != null) {
        await transaction.update(
          'notification_confirmation_queue',
          {'status': 'ignored'},
          where: "identity = ? AND status = 'paired'",
          whereArgs: [pairedIdentity],
        );
      }
      return true;
    });
  }

  Future<void> remove(String identity) async {
    final database = await _open();
    await database.delete(
      'notification_confirmation_queue',
      where: 'identity = ?',
      whereArgs: [identity],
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
            version: 3,
            onCreate: (database, _) => _createTable(database),
            onUpgrade: (database, oldVersion, _) async {
              if (oldVersion < 2) {
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN source_label TEXT NOT NULL DEFAULT ''
                ''');
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN transaction_type TEXT NOT NULL
                  DEFAULT 'pengeluaran'
                ''');
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN transaction_date INTEGER NOT NULL DEFAULT 0
                ''');
                await database.execute('''
                  UPDATE notification_confirmation_queue
                  SET transaction_date = post_time
                  WHERE transaction_date = 0
                ''');
              }
              if (oldVersion < 3) {
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN category_id INTEGER',
                );
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN transfer_to_wallet_id INTEGER',
                );
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN transfer_to_wallet_name TEXT',
                );
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN transfer_amount REAL',
                );
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN admin_fee_amount REAL NOT NULL DEFAULT 0
                ''');
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN paired_identity TEXT',
                );
                await database.execute(
                  'ALTER TABLE notification_confirmation_queue ADD COLUMN hold_until INTEGER',
                );
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN notification_sent INTEGER NOT NULL DEFAULT 0
                ''');
                await database.execute('''
                  ALTER TABLE notification_confirmation_queue
                  ADD COLUMN auto_record INTEGER NOT NULL DEFAULT 0
                ''');
              }
            },
          )
        : await _opener(_databasePath);
    if (_opener != null) {
      await _createTable(database);
    }
    _database = database;
    return database;
  }

  Future<void> _createTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS notification_confirmation_queue (
        identity TEXT PRIMARY KEY,
        source_id TEXT NOT NULL,
        source_label TEXT NOT NULL,
        post_time INTEGER NOT NULL,
        transaction_date INTEGER NOT NULL,
        amount REAL NOT NULL,
        merchant TEXT,
        suggested_category TEXT NOT NULL,
        transaction_type TEXT NOT NULL,
        wallet_id INTEGER,
        category_id INTEGER,
        transfer_to_wallet_id INTEGER,
        transfer_to_wallet_name TEXT,
        transfer_amount REAL,
        admin_fee_amount REAL NOT NULL DEFAULT 0,
        paired_identity TEXT,
        hold_until INTEGER,
        notification_sent INTEGER NOT NULL DEFAULT 0,
        auto_record INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  String _now() => DateTime.now().toIso8601String();
}
