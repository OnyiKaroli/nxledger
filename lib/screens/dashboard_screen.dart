import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/database_providers.dart';
import '../widgets/job_list_item.dart';
import '../models/job.dart';
import 'add_client_screen.dart';
import 'add_job_screen.dart';
import 'add_payment_screen.dart';
import '../widgets/analytics/revenue_chart.dart';
import '../widgets/analytics/top_clients_list.dart';
import '../providers/settings_provider.dart';
import '../widgets/skeleton_loader.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(statsProvider);
    final activityAsync = ref.watch(recentActivityProvider);
    final settings = ref.watch(settingsProvider);
    
    final currencyFormat = NumberFormat.currency(symbol: '${settings.currency} ', decimalDigits: 2);
    final dateFormat = DateFormat('EEEE, d MMMM');
    final now = DateTime.now();
    
    String greeting() {
      final hour = now.hour;
      if (hour < 12) return 'Good Morning';
      if (hour < 17) return 'Good Afternoon';
      return 'Good Evening';
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(statsProvider);
            ref.invalidate(recentActivityProvider);
            ref.invalidate(allJobsProvider);
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting(),
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0),
                            const SizedBox(height: 4),
                            Text(
                              'Finance Overview',
                              style: GoogleFonts.outfit(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                                letterSpacing: -0.5,
                              ),
                            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ref.read(bottomNavIndexProvider.notifier).state = 2;
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                            child: Icon(Icons.person_rounded, color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                      ).animate().fadeIn(delay: 300.ms).scale(),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: statsAsync.when(
                  data: (stats) {
                    final balance = stats['balance'] as double;
                    final paidThisMonth = stats['paidThisMonth'] as double;
                    final totalFee = balance + paidThisMonth;
                    
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          // Financial Overview Chart
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF1E3A8A), // Dark Blue
                                  Color(0xFF0F766E), // Dark Teal
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Total Outstanding',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withOpacity(0.9),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          currencyFormat.format(balance),
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 32,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: -1,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (totalFee > 0)
                                      SizedBox(
                                        width: 100,
                                        height: 100,
                                        child: PieChart(
                                          PieChartData(
                                            sectionsSpace: 2,
                                            centerSpaceRadius: 30,
                                            sections: [
                                              PieChartSectionData(
                                                value: paidThisMonth,
                                                color: const Color(0xFF10B981),
                                                radius: 20,
                                                showTitle: false,
                                              ),
                                              PieChartSectionData(
                                                value: balance,
                                                color: Colors.white.withOpacity(0.3),
                                                radius: 20,
                                                showTitle: false,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildMiniStat(
                                        'Paid This Month',
                                        currencyFormat.format(paidThisMonth),
                                        const Color(0xFF10B981),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildMiniStat(
                                        'Completion',
                                        totalFee > 0 ? '${((paidThisMonth / totalFee) * 100).toStringAsFixed(0)}%' : '0%',
                                        Colors.white.withOpacity(0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
                          const SizedBox(height: 20),
                          // Compact Stats Grid
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    ref.read(bottomNavIndexProvider.notifier).state = 1;
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: _buildCompactCard(
                                    context,
                                    'Active Jobs',
                                    stats['jobsCount'].toString(),
                                    Icons.assignment_rounded,
                                    const Color(0xFF3B82F6),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    ref.read(bottomNavIndexProvider.notifier).state = 1;
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: _buildCompactCard(
                                    context,
                                    'Total Clients',
                                    stats['clientsCount'].toString(),
                                    Icons.group_rounded,
                                    const Color(0xFFF59E0B),
                                  ),
                                ),
                              ),
                            ],
                          ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),
                        ],
                      ),
                    );
                  },
                  loading: () => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SkeletonLoader(width: double.infinity, height: 180, borderRadius: 28),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(child: const SkeletonLoader(width: double.infinity, height: 80, borderRadius: 20)),
                            const SizedBox(width: 12),
                            Expanded(child: const SkeletonLoader(width: double.infinity, height: 80, borderRadius: 20)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  error: (err, stack) => Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(child: Text('Error: $err')),
                  ),
                ),
              ),
              // Overdue Jobs Section
              Consumer(
                builder: (context, ref, child) {
                  final overdueAsync = ref.watch(overdueJobsProvider);
                  
                  return overdueAsync.when(
                    data: (overdueJobs) {
                      if (overdueJobs.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
                      
                      return SliverToBoxAdapter(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.warning_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Overdue Payments',
                                          style: GoogleFonts.outfit(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: -0.3,
                                            color: const Color(0xFFEF4444),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${overdueJobs.length} ${overdueJobs.length == 1 ? 'job needs' : 'jobs need'} attention',
                                          style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...overdueJobs.take(3).map((job) {
                              return Consumer(
                                builder: (context, ref, child) {
                                  final clientAsync = ref.watch(clientsProvider);
                                  return clientAsync.when(
                                    data: (clients) {
                                      final client = clients.firstWhere(
                                        (c) => c.id == job.clientId,
                                        orElse: () => clients.first,
                                      );
                                      return JobListItem(job: job, clientName: client.name);
                                    },
                                    loading: () => const SizedBox.shrink(),
                                    error: (e, s) => const SizedBox.shrink(),
                                  );
                                },
                              );
                            }),
                            if (overdueJobs.length > 3)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                                child: Text(
                                  '+ ${overdueJobs.length - 3} more overdue',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                    loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                    error: (e, s) => const SliverToBoxAdapter(child: SizedBox.shrink()),
                  );
                },
              ),
              // Revenue History Chart
              Consumer(
                builder: (context, ref, child) {
                  final revenueAsync = ref.watch(revenueHistoryProvider);
                  return revenueAsync.when(
                    data: (data) {
                      if (data.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: RevenueChart(data: data),
                        ),
                      );
                    },
                    loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                    error: (e, s) => const SliverToBoxAdapter(child: SizedBox.shrink()),
                  );
                },
              ),
              // Top Clients List
              Consumer(
                builder: (context, ref, child) {
                  final clientsAsync = ref.watch(clientStatsProvider);
                  return clientsAsync.when(
                    data: (stats) {
                      if (stats.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
                      
                      final sorted = List<Map<String, dynamic>>.from(stats);
                      sorted.sort((a, b) {
                        final valA = (a['totalValue'] as num?)?.toDouble() ?? 0.0;
                        final valB = (b['totalValue'] as num?)?.toDouble() ?? 0.0;
                        return valB.compareTo(valA);
                      });
                      
                      return SliverToBoxAdapter(
                        child: TopClientsList(clients: sorted.take(5).toList()),
                      );
                    },
                    loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                    error: (e, s) => const SliverToBoxAdapter(child: SizedBox.shrink()),
                  );
                },
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent Activity',
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Latest updates from your ledger',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              activityAsync.when(
                data: (activities) => activities.isEmpty
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.inbox_rounded, size: 48, color: Colors.grey[400]),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Your ledger is empty',
                                style: GoogleFonts.outfit(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final map = activities[index];
                            final job = Job.fromMap(map, totalPaid: map['total_paid']);
                            return JobListItem(
                              job: job,
                              clientName: map['client_name'],
                            );
                          },
                          childCount: activities.length > 10 ? 10 : activities.length,
                        ),
                      ),
                loading: () => SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => SkeletonLoader.listTile(),
                    childCount: 3,
                  ),
                ),
                error: (err, stack) => SliverToBoxAdapter(
                  child: Center(child: Text('Error: $err')),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
      ),

    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withOpacity(0.8),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}
