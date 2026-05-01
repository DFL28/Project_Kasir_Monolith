import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/analytics_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/financial_provider.dart';
import 'package:intl/intl.dart';
import 'financial_report_screen.dart';
import 'expense_screen.dart';
import 'shift_management_screen.dart';
import 'backup_restore_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _selectedBranch;

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsProvider>(context);
    final inventory = Provider.of<InventoryProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final financial = Provider.of<FinancialProvider>(context);
    final isDesktop = MediaQuery.of(context).size.width > 800;
    final currencyFormatter = NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp',
      decimalDigits: 0,
    );

    // Determine which transactions to show
    final List txList;
    if (auth.isOwner) {
      txList = analytics.getTransactionsForBranch(_selectedBranch);
    } else {
      txList = analytics.getTransactionsForUser(
        auth.userBranchId,
        auth.isOwner,
      );
    }

    // Calculate financials from filtered list
    double filteredRevenue = 0;
    double filteredCapital = 0;
    double filteredAnnualRevenue = 0;
    double filteredAnnualCapital = 0;
    final now = DateTime.now();
    for (var tx in txList) {
      final rev = tx.subtotalAmount - tx.discountAmount;
      filteredRevenue += rev;
      filteredCapital += tx.totalCapital;
      if (tx.date.year == now.year) {
        filteredAnnualRevenue += rev;
        filteredAnnualCapital += tx.totalCapital;
      }
    }
    final filteredNetProfit = filteredRevenue - filteredCapital;
    final filteredAnnualNetProfit =
        filteredAnnualRevenue - filteredAnnualCapital;

    final displayProducts = inventory.getDisplayProducts(
      auth.userBranchId,
      auth.isOwner,
    );
    final lowStockCount = displayProducts.where((p) => p.stock < 5).length;

    // Get today's financial summary
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59);
    final todaySummary = financial.getFinancialSummary(
      start: todayStart,
      end: todayEnd,
      branchId: auth.isOwner ? null : auth.userBranchId,
    );

    // Get active shift info
    final activeShift = auth.activeShift;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.backup),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupRestoreScreen()),
            ),
            tooltip: 'Backup & Restore',
          ),
          if (auth.isOwner) ...[
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DropdownButton<String>(
                value: _selectedBranch,
                hint: const Text(
                  'Semua Cabang',
                  style: TextStyle(fontSize: 14),
                ),
                underline: const SizedBox(),
                items: [
                  const DropdownMenuItem(
                    value: 'ALL',
                    child: Text('Semua Cabang'),
                  ),
                  ...inventory.getAllBranches().map(
                    (b) => DropdownMenuItem(value: b, child: Text(b)),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedBranch = (val == 'ALL') ? null : val;
                  });
                },
              ),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Low Stock Alert
            if (lowStockCount > 0)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Perhatian: $lowStockCount item menipis (stok < 5)! Segera restock.',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Active Shift Banner
            if (activeShift != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.secondary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.access_time, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shift Aktif',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            activeShift.userName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: Colors.green),
                          SizedBox(width: 4),
                          Text(
                            'AKTIF',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Filter Chip
            if (auth.isOwner && _selectedBranch != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Chip(
                  label: Text('Filter: $_selectedBranch'),
                  onDeleted: () => setState(() => _selectedBranch = null),
                ),
              ),

            // Today's Summary
            Text(
              'Ringkasan Hari Ini',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: isDesktop ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildSummaryCard(
                  context,
                  'Penjualan',
                  currencyFormatter.format(todaySummary['totalRevenue']),
                  Icons.trending_up,
                  Colors.green,
                ),
                _buildSummaryCard(
                  context,
                  'Pengeluaran',
                  currencyFormatter.format(todaySummary['totalExpenses']),
                  Icons.trending_down,
                  Colors.red,
                ),
                _buildSummaryCard(
                  context,
                  'Laba Bersih',
                  currencyFormatter.format(todaySummary['netProfit']),
                  Icons.account_balance_wallet,
                  Colors.blue,
                ),
                _buildSummaryCard(
                  context,
                  'Transaksi',
                  '${todaySummary['totalTransactions']}',
                  Icons.receipt_long,
                  Colors.orange,
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Total Summary
            Text(
              'Ringkasan Total',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: isDesktop ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildSummaryCard(
                  context,
                  'Total Transaksi',
                  '${txList.length}',
                  Icons.receipt_long,
                  Colors.blue,
                ),
                _buildSummaryCard(
                  context,
                  'Kotor (Omzet)',
                  currencyFormatter.format(filteredRevenue),
                  Icons.monetization_on,
                  Colors.green,
                ),
                if (auth.isOwner)
                  _buildSummaryCard(
                    context,
                    'Modal Barang',
                    currencyFormatter.format(filteredCapital),
                    Icons.inventory_2,
                    Colors.orange,
                  ),
                if (auth.isOwner)
                  _buildSummaryCard(
                    context,
                    'Penghasilan Bersih',
                    currencyFormatter.format(filteredNetProfit),
                    Icons.account_balance_wallet,
                    Colors.teal,
                  ),
              ],
            ),

            // Annual Summary (Owner only)
            if (auth.isOwner) ...[
              const SizedBox(height: 32),
              Text(
                'Penghasilan Tahunan Ini',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: isDesktop ? 2 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: isDesktop ? 3 : 2,
                children: [
                  _buildSummaryCard(
                    context,
                    'Omzet Tahunan',
                    currencyFormatter.format(filteredAnnualRevenue),
                    Icons.calendar_month,
                    Colors.purple,
                  ),
                  _buildSummaryCard(
                    context,
                    'Laba Bersih Tahunan',
                    currencyFormatter.format(filteredAnnualNetProfit),
                    Icons.star,
                    Colors.amber,
                  ),
                ],
              ),
            ],

            // Quick Actions
            const SizedBox(height: 32),
            Text(
              'Aksi Cepat',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildQuickActionCard(
                  context,
                  'Laporan Keuangan',
                  Icons.account_balance,
                  Colors.blue,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FinancialReportScreen(),
                      ),
                    );
                  },
                ),
                _buildQuickActionCard(
                  context,
                  'Catat Pengeluaran',
                  Icons.add_circle_outline,
                  Colors.red,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpenseScreen()),
                    );
                  },
                ),
                _buildQuickActionCard(
                  context,
                  'Kelola Shift',
                  Icons.swap_horiz,
                  Colors.orange,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ShiftManagementScreen(),
                      ),
                    );
                  },
                ),
                _buildQuickActionCard(
                  context,
                  'Backup Data',
                  Icons.backup,
                  Colors.green,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BackupRestoreScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: isDesktop ? 200 : (MediaQuery.of(context).size.width - 44) / 2,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  bool get isDesktop => MediaQuery.of(context).size.width > 800;
}
