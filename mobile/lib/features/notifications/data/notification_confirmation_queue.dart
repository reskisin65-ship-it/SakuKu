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

  Future<void> markIgnored(BankNotificationCandidate candidate) async {
    final database = await _open();
    await database.insert('notification_confirmation_queue', {
      ...candidate.toRow(),
      'status': 'ignored',
      'created_at': _now(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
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
            version: 2,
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
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  String _now() => DateTime.now().toIso8601String();
}
