import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_service.dart';
import '../models/client.dart';
import '../models/job.dart';
import '../models/payment.dart';

final databaseServiceProvider = Provider((ref) => DatabaseService.instance);

final searchQueryProvider = StateProvider<String>((ref) => '');

final clientsProvider = FutureProvider<List<Client>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  final query = ref.watch(searchQueryProvider);
  return db.getClients(query: query.isEmpty ? null : query);
});

final jobsProvider = FutureProvider.family<List<Job>, String?>((ref, clientId) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getJobs(clientId: clientId);
});

final allJobsProvider = FutureProvider<List<Job>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getJobs();
});

final paymentsProvider = FutureProvider.family<List<Payment>, String?>((ref, jobId) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getPayments(jobId: jobId);
});

final statsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  final balance = await db.getTotalOutstandingBalance();
  final paidThisMonth = await db.getTotalPaidThisMonth();
  final jobsCount = await db.getJobsCount();
  final clientsCount = await db.getClientsCount();
  
  return {
    'balance': balance,
    'paidThisMonth': paidThisMonth,
    'jobsCount': jobsCount,
    'clientsCount': clientsCount,
  };
});

final recentActivityProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getRecentActivity();
});

final clientStatsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getClientsWithStats();
});

final overdueJobsProvider = FutureProvider<List<Job>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getOverdueJobs();
});

final revenueHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getRevenueHistory();
});

final bottomNavIndexProvider = StateProvider<int>((ref) => 0);
