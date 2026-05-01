import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/financial_provider.dart';
import '../providers/auth_provider.dart';
import '../models/cashier_shift.dart';
import 'kas_opname_screen.dart';

class ShiftManagementScreen extends StatefulWidget {
  const ShiftManagementScreen({super.key});

  @override
  State<ShiftManagementScreen> createState() => _ShiftManagementScreenState();
}

class _ShiftManagementScreenState extends State<ShiftManagementScreen> {
  String _filterStatus = 'all'; // all, open, closed

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Shift Kasir'),
        actions: [
          if (auth.activeShift == null && !auth.isKaryawan)
            IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () => _showStartShiftDialog(context, auth),
              tooltip: 'Mulai Shift',
            ),
        ],
      ),
      body: Consumer2<FinancialProvider, AuthProvider>(
        builder: (context, financial, auth, child) {
          final shifts = financial.shifts
              .where((s) {
                if (auth.isOwner) return true;
                return s.branchId == auth.userBranchId;
              })
              .where((s) {
                if (_filterStatus == 'all') return true;
                return s.status == _filterStatus;
              })
              .toList()
            ..sort((a, b) => b.startTime.compareTo(a.startTime));

          return Column(
            children: [
              // Active Shift Banner
              if (auth.activeShift != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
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
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                                  'Shift Sedang Berjalan',
                                  style: TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                Text(
                                  'Dimulai: ${DateFormat('dd MMM yyyy, HH:mm').format(auth.activeShift!.startTime)}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle, size: 8, color: Colors.green),
                                SizedBox(width: 4),
                                Text('AKTIF', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white24),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(context, 'Kas Awal', currencyFormatter.format(auth.activeShift!.openingCash)),
                          _buildStatItem(context, 'Penjualan', currencyFormatter.format(auth.activeShift!.totalSales)),
                          _buildStatItem(context, 'Pengeluaran', currencyFormatter.format(auth.activeShift!.totalExpenses)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                            padding: const EdgeInsets.all(12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.close),
                          label: const Text('Tutup Shift'),
                          onPressed: () => _showEndShiftDialog(context, auth, financial),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Filter Chips
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Text('Filter: ', style: TextStyle(color: Colors.grey)),
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('Semua'),
                          selected: _filterStatus == 'all',
                          onSelected: (v) => setState(() => _filterStatus = 'all'),
                        ),
                        FilterChip(
                          label: const Text('Aktif'),
                          selected: _filterStatus == 'open',
                          onSelected: (v) => setState(() => _filterStatus = 'open'),
                        ),
                        FilterChip(
                          label: const Text('Selesai'),
                          selected: _filterStatus == 'closed',
                          onSelected: (v) => setState(() => _filterStatus = 'closed'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Shift List
              Expanded(
                child: shifts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.swap_horiz, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada riwayat shift',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                            ),
                            if (auth.activeShift == null && !auth.isKaryawan) ...[
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Mulai Shift Baru'),
                                onPressed: () => _showStartShiftDialog(context, auth),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: shifts.length,
                        separatorBuilder: (context, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final shift = shifts[index];
                          return _buildShiftCard(context, shift, currencyFormatter, auth);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildShiftCard(BuildContext context, CashierShift shift, NumberFormat currencyFormatter, AuthProvider auth) {
    final isClosed = shift.status == 'closed';
    final isShortage = shift.cashDifference < 0;
    final isOverage = shift.cashDifference > 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showShiftDetail(context, shift, currencyFormatter),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: isClosed
                        ? Theme.of(context).colorScheme.secondaryContainer
                        : Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      isClosed ? Icons.check_circle : Icons.access_time,
                      color: isClosed
                          ? Theme.of(context).colorScheme.onSecondaryContainer
                          : Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shift.userName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          DateFormat('dd MMM yyyy, HH:mm').format(shift.startTime),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isClosed
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isClosed ? 'SELESAI' : 'AKTIF',
                      style: TextStyle(
                        color: isClosed ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kas Awal', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      Text(currencyFormatter.format(shift.openingCash), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Penjualan', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      Text(currencyFormatter.format(shift.totalSales), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selisih', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      Text(
                        '${isShortage ? '-' : '+'}${currencyFormatter.format(shift.cashDifference.abs())}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isShortage ? Colors.red : isOverage ? Colors.green : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStartShiftDialog(BuildContext context, AuthProvider auth) {
    final openingCashCtrl = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mulai Shift Baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masukkan jumlah kas awal untuk shift ini:'),
            const SizedBox(height: 16),
            TextField(
              controller: openingCashCtrl,
              decoration: const InputDecoration(
                labelText: 'Kas Awal (Rp)',
                prefixIcon: Icon(Icons.money),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Mulai Shift'),
            onPressed: () {
              final openingCash = double.tryParse(openingCashCtrl.text) ?? 0;

              final financial = Provider.of<FinancialProvider>(context, listen: false);
              final shift = CashierShift(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                userId: auth.currentUser?.id ?? 'unknown',
                userName: auth.currentUser?.name ?? 'Kasir',
                branchId: auth.userBranchId ?? 'Pusat',
                startTime: DateTime.now(),
                openingCash: openingCash,
                closingCash: openingCash,
                expectedCash: openingCash,
                totalSales: 0,
                totalExpenses: 0,
                status: 'active',
              );

              financial.startShift(shift);
              auth.setActiveShift(shift);

              Navigator.pop(ctx);
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Shift berhasil dimulai'), backgroundColor: Colors.green),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showEndShiftDialog(BuildContext context, AuthProvider auth, FinancialProvider financial) {
    final shift = auth.activeShift;
    if (shift == null) return;

    final closingCashCtrl = TextEditingController(text: shift.expectedCash.toString());
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final closingCash = double.tryParse(closingCashCtrl.text) ?? 0;
          final difference = closingCash - shift.expectedCash;

          return AlertDialog(
            title: const Text('Tutup Shift'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryRow('Kas Awal', NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(shift.openingCash)),
                  _buildSummaryRow('Total Penjualan', NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(shift.totalSales)),
                  _buildSummaryRow('Total Pengeluaran', NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(shift.totalExpenses)),
                  _buildSummaryRow('Kas yang Diharapkan', NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(shift.expectedCash)),
                  const Divider(),
                  TextField(
                    controller: closingCashCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kas Aktual di Laci (Rp)',
                      prefixIcon: Icon(Icons.money),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  if (closingCashCtrl.text.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: difference >= 0 ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            difference >= 0 ? 'Kelebihan Kas' : 'Kekurangan Kas',
                            style: TextStyle(
                              color: difference >= 0 ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${difference >= 0 ? '+' : '-'}${NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(difference.abs())}',
                            style: TextStyle(
                              color: difference >= 0 ? Colors.green : Colors.red,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Contoh: Ada kelebihan kas Rp 50.000',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Tutup Shift'),
                onPressed: () {
                  final closingCash = double.tryParse(closingCashCtrl.text) ?? 0;

                  financial.endShift(
                    shift.id,
                    closingCash: closingCash,
                    totalSales: shift.totalSales,
                    totalExpenses: shift.totalExpenses,
                    notes: notesCtrl.text,
                  );
                  auth.setActiveShift(null);

                  Navigator.pop(ctx);

                  // Navigate to Kas Opname
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => KasOpnameScreen(shiftId: shift.id),
                    ),
                  );

                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Shift berhasil ditutup'), backgroundColor: Colors.green),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showShiftDetail(BuildContext context, CashierShift shift, NumberFormat currencyFormatter) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        maxChildSize: 0.9,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Detail Shift',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const Divider(),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow('Kasir', shift.userName),
                      _buildDetailRow('Cabang', shift.branchId),
                      _buildDetailRow('Waktu Mulai', DateFormat('dd MMM yyyy, HH:mm').format(shift.startTime)),
                      if (shift.endTime != null)
                        _buildDetailRow('Waktu Selesai', DateFormat('dd MMM yyyy, HH:mm').format(shift.endTime!)),
                      const Divider(height: 24),
                      _buildDetailRow('Kas Awal', currencyFormatter.format(shift.openingCash)),
                      _buildDetailRow('Total Penjualan', currencyFormatter.format(shift.totalSales)),
                      _buildDetailRow('Total Pengeluaran', currencyFormatter.format(shift.totalExpenses)),
                      _buildDetailRow('Kas yang Diharapkan', currencyFormatter.format(shift.expectedCash)),
                      _buildDetailRow('Kas Aktual', currencyFormatter.format(shift.closingCash)),
                      const Divider(height: 24),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: shift.cashDifference >= 0 ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              shift.cashDifference >= 0 ? 'Kelebihan Kas' : 'Kekurangan Kas',
                              style: TextStyle(
                                color: shift.cashDifference >= 0 ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${shift.cashDifference >= 0 ? '+' : '-'}${currencyFormatter.format(shift.cashDifference.abs())}',
                              style: TextStyle(
                                color: shift.cashDifference >= 0 ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (shift.notes != null && shift.notes!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Catatan:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(shift.notes!),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
