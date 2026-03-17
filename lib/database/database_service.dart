import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/client.dart';
import '../models/job.dart';
import '../models/payment.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('nx_ledger.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE clients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE jobs (
        id TEXT PRIMARY KEY,
        client_id TEXT NOT NULL,
        title TEXT NOT NULL,
        total_fee REAL NOT NULL,
        created_at TEXT NOT NULL,
        due_date TEXT,
        notes TEXT,
        FOREIGN KEY (client_id) REFERENCES clients (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        job_id TEXT NOT NULL,
        amount REAL NOT NULL,
        channel TEXT NOT NULL,
        transaction_code TEXT,
        payment_date TEXT NOT NULL,
        FOREIGN KEY (job_id) REFERENCES jobs (id) ON DELETE CASCADE
      )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add due_date and notes columns to jobs table
      try {
        await db.execute('ALTER TABLE jobs ADD COLUMN due_date TEXT');
        await db.execute('ALTER TABLE jobs ADD COLUMN notes TEXT');
      } catch (e) {
        print('Migration error: $e');
      }
    }
  }

  // Client CRUD
  Future<String> createClient(Client client) async {
    final db = await instance.database;
    await db.insert('clients', client.toMap());
    return client.id;
  }

  Future<List<Client>> getClients({String? query}) async {
    final db = await instance.database;
    String? where = query != null ? 'name LIKE ? OR phone LIKE ? OR email LIKE ?' : null;
    List<Object?>? whereArgs = query != null ? ['%$query%', '%$query%', '%$query%'] : null;
    
    final result = await db.query('clients', where: where, whereArgs: whereArgs, orderBy: 'name ASC');
    return result.map((json) => Client.fromMap(json)).toList();
  }

  Future<Client?> getClient(String id) async {
    final db = await instance.database;
    final maps = await db.query(
      'clients',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Client.fromMap(maps.first);
    } else {
      return null;
    }
  }

  Future<int> updateClient(Client client) async {
    final db = await instance.database;
    return await db.update(
      'clients',
      client.toMap(),
      where: 'id = ?',
      whereArgs: [client.id],
    );
  }

  Future<int> deleteClient(String id) async {
    final db = await instance.database;
    return await db.delete(
      'clients',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Job CRUD
  Future<String> createJob(Job job) async {
    final db = await instance.database;
    await db.insert('jobs', job.toMap());
    return job.id;
  }

  Future<List<Job>> getJobs({String? clientId, String? query}) async {
    final db = await instance.database;
    
    // Optimized query using subquery for total_paid
    String sql = '''
      SELECT j.*, (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE job_id = j.id) as total_paid
      FROM jobs j
    ''';
    
    List<String> whereClauses = [];
    List<Object?> whereArgs = [];
    
    if (clientId != null) {
      whereClauses.add('j.client_id = ?');
      whereArgs.add(clientId);
    }
    
    if (query != null) {
      whereClauses.add('j.title LIKE ?');
      whereArgs.add('%$query%');
    }
    
    if (whereClauses.isNotEmpty) {
      sql += ' WHERE ' + whereClauses.join(' AND ');
    }
    
    sql += ' ORDER BY j.created_at DESC';

    final result = await db.rawQuery(sql, whereArgs);
    return result.map((json) => Job.fromMap(json, totalPaid: (json['total_paid'] as num).toDouble())).toList();
  }

  Future<Job?> getJob(String id) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT j.*, (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE job_id = j.id) as total_paid
      FROM jobs j
      WHERE j.id = ?
    ''', [id]);

    if (result.isNotEmpty) {
      final json = result.first;
      return Job.fromMap(json, totalPaid: (json['total_paid'] as num).toDouble());
    } else {
      return null;
    }
  }

  Future<int> updateJob(Job job) async {
    final db = await instance.database;
    return await db.update(
      'jobs',
      job.toMap(),
      where: 'id = ?',
      whereArgs: [job.id],
    );
  }

  Future<int> deleteJob(String id) async {
    final db = await instance.database;
    return await db.delete(
      'jobs',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Payment CRUD
  Future<String> createPayment(Payment payment) async {
    final db = await instance.database;
    await db.insert('payments', payment.toMap());
    return payment.id;
  }

  Future<List<Payment>> getPayments({String? jobId}) async {
    final db = await instance.database;
    String? where = jobId != null ? 'job_id = ?' : null;
    List<Object?>? whereArgs = jobId != null ? [jobId] : null;

    final result = await db.query('payments', where: where, whereArgs: whereArgs, orderBy: 'payment_date DESC');
    return result.map((json) => Payment.fromMap(json)).toList();
  }

  Future<int> updatePayment(Payment payment) async {
    final db = await instance.database;
    return await db.update(
      'payments',
      payment.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
  }

  Future<int> deletePayment(String id) async {
    final db = await instance.database;
    return await db.delete(
      'payments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<double> getTotalPaidForJob(String jobId) async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery(
        'SELECT SUM(amount) as total FROM payments WHERE job_id = ?',
        [jobId],
      );
      final total = result.first['total'];
      return total != null ? (total as num).toDouble() : 0.0;
    } catch (e) {
      print('Database error: $e');
      return 0.0;
    }
  }

  // Financial Stats
  Future<double> getTotalOutstandingBalance() async {
    try {
      final db = await instance.database;
      final jobsResult = await db.rawQuery('SELECT SUM(total_fee) as total FROM jobs');
      final paymentsResult = await db.rawQuery('SELECT SUM(amount) as total FROM payments');
      
      final totalFee = (jobsResult.first['total'] as num?)?.toDouble() ?? 0.0;
      final totalPaid = (paymentsResult.first['total'] as num?)?.toDouble() ?? 0.0;
      
      return totalFee - totalPaid;
    } catch (e) {
      print('Database error in getTotalOutstandingBalance: $e');
      return 0.0;
    }
  }

  Future<double> getTotalPaidThisMonth() async {
    final db = await instance.database;
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1).toIso8601String();
    
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM payments WHERE payment_date >= ?',
      [firstDayOfMonth],
    );
    final total = result.first['total'];
    return total != null ? (total as num).toDouble() : 0.0;
  }

  Future<List<Map<String, dynamic>>> getRevenueHistory() async {
    final db = await instance.database;
    final now = DateTime.now();
    List<Map<String, dynamic>> history = [];

    // Get last 6 months including current
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final start = DateTime(month.year, month.month, 1).toIso8601String();
      final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59).toIso8601String();
      
      final paymentsResult = await db.rawQuery(
        'SELECT SUM(amount) as total FROM payments WHERE payment_date >= ? AND payment_date <= ?',
        [start, end],
      );
      final revenue = (paymentsResult.first['total'] as num?)?.toDouble() ?? 0.0;
      
      final jobsResult = await db.rawQuery(
        'SELECT SUM(total_fee) as total FROM jobs WHERE created_at >= ? AND created_at <= ?',
        [start, end],
      );
      final incurred = (jobsResult.first['total'] as num?)?.toDouble() ?? 0.0;

      history.add({
        'month': month,
        'revenue': revenue,
        'incurred': incurred,
      });
    }
    return history;
  }

  Future<int> getJobsCount() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM jobs');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<int> getClientsCount() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM clients');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getRecentActivity() async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT j.*, c.name as client_name, (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE job_id = j.id) as total_paid
      FROM jobs j
      JOIN clients c ON j.client_id = c.id
      ORDER BY j.created_at DESC
      LIMIT 20
    ''');
    
    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<List<Map<String, dynamic>>> getClientsWithStats() async {
    final db = await instance.database;
    
    // Highly optimized query using subqueries and LEFT JOINs to get all client info and stats in one go
    // This avoids the loop that was fetching jobs for each client
    final sql = '''
      SELECT 
        c.*,
        COUNT(j.id) as jobCount,
        COALESCE(SUM(j.total_fee), 0) as totalValue,
        (COALESCE(SUM(j.total_fee), 0) - COALESCE((SELECT SUM(p.amount) FROM payments p JOIN jobs j2 ON p.job_id = j2.id WHERE j2.client_id = c.id), 0)) as outstandingBalance
      FROM clients c
      LEFT JOIN jobs j ON c.id = j.client_id
      GROUP BY c.id
      ORDER BY c.name ASC
    ''';
    
    final result = await db.rawQuery(sql);
    
    return result.map((row) {
      final clientMap = {
        'id': row['id'],
        'name': row['name'],
        'phone': row['phone'],
        'email': row['email'],
        'created_at': row['created_at'],
      };
      
      return {
        'client': Client.fromMap(clientMap),
        'jobCount': row['jobCount'],
        'outstandingBalance': (row['outstandingBalance'] as num).toDouble(),
        'totalValue': (row['totalValue'] as num).toDouble(),
      };
    }).toList();
  }

  Future<List<Job>> getOverdueJobs() async {
    final db = await instance.database;
    final now = DateTime.now().toIso8601String();
    
    final sql = '''
      SELECT j.*, (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE job_id = j.id) as total_paid
      FROM jobs j
      WHERE j.due_date IS NOT NULL AND j.due_date < ?
      HAVING (j.total_fee - total_paid) > 0
      ORDER BY j.due_date ASC
    ''';
    
    // SQLite doesn't always support HAVING on non-aliased aggregations in older versions, 
    // but the subquery in SELECT usually works. We can use a subquery/CTE for safety if needed.
    // Standard SQLite approach for alias filtering:
    final sqlStandard = '''
      SELECT * FROM (
        SELECT j.*, (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE job_id = j.id) as total_paid
        FROM jobs j
        WHERE j.due_date IS NOT NULL AND j.due_date < ?
      ) WHERE (total_fee - total_paid) > 0
      ORDER BY due_date ASC
    ''';

    final result = await db.rawQuery(sqlStandard, [now]);
    return result.map((json) => Job.fromMap(json, totalPaid: (json['total_paid'] as num).toDouble())).toList();
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
