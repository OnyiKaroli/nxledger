import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_service.dart';
import 'package:intl/intl.dart';

class ExportService {
  static Future<void> exportToCSV() async {
    final db = DatabaseService.instance;
    final clients = await db.getClients();
    final jobs = await db.getJobs();
    
    List<List<dynamic>> rows = [];
    
    // Header
    rows.add([
      'Client Name',
      'Phone',
      'Email',
      'Job Title',
      'Total Fee',
      'Total Paid',
      'Balance',
      'Due Date',
      'Status',
      'Created At'
    ]);
    
    for (final job in jobs) {
      final client = clients.firstWhere((c) => c.id == job.clientId);
      rows.add([
        client.name,
        client.phone ?? '',
        client.email ?? '',
        job.title,
        job.totalFee,
        job.totalPaid,
        job.balance,
        job.dueDate != null ? DateFormat('yyyy-MM-dd').format(job.dueDate!) : '',
        job.status.name,
        DateFormat('yyyy-MM-dd').format(job.createdAt)
      ]);
    }
    
    String csvData = const ListToCsvConverter().convert(rows);
    
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/nx_ledger_export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csvData);
    
    await Share.shareXFiles([XFile(path)], text: 'Nx Ledger Data Export');
  }
}
