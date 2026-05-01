import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/analytics_provider.dart';
import '../providers/auth_provider.dart';
import '../models/transaction.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

  void _showTransactionDetail(BuildContext context, SalesTransaction tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Detail Transaksi', style: Theme.of(context).textTheme.titleLarge),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  Text('ID: ${tx.id}', style: const TextStyle(color: Colors.grey)),
                  Text('Waktu: ${DateFormat('dd MMM yyyy HH:mm').format(tx.date)}', style: const TextStyle(color: Colors.grey)),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      controller: controller,
                      itemCount: tx.items.length,
                      itemBuilder: (context, index) {
                        final item = tx.items[index];
                        return ListTile(
                          title: Text(item.product.name),
                          subtitle: Text('${item.quantity} x ${currencyFormatter.format(item.product.price)}'),
                          trailing: Text(currencyFormatter.format(item.product.price * item.quantity)),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal'),
                      Text(currencyFormatter.format(tx.subtotalAmount)),
                    ],
                  ),
                  if (tx.discountAmount > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Diskon'),
                        Text('- ${currencyFormatter.format(tx.discountAmount)}', style: const TextStyle(color: Colors.red)),
                      ],
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('PPN'),
                      Text(currencyFormatter.format(tx.taxAmount)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Pembayaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(currencyFormatter.format(tx.totalAmount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Transaksi')),
      body: Consumer<AnalyticsProvider>(
        builder: (context, analytics, child) {
          final transactions = analytics.getTransactionsForUser(auth.userBranchId, auth.isOwner).reversed.toList();
          final int dailyCount = transactions.where((tx) => 
            tx.date.year == DateTime.now().year && 
            tx.date.month == DateTime.now().month && 
            tx.date.day == DateTime.now().day
          ).length;

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Text(
                  'Jumlah Transaksi Hari Ini: $dailyCount',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                child: transactions.isEmpty 
                  ? const Center(child: Text('Belum ada transaksi sama sekali.'))
                  : ListView.builder(
                      itemCount: transactions.length,
                      padding: const EdgeInsets.all(16),
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              child: const Icon(Icons.receipt_long),
                            ),
                            title: Text(currencyFormatter.format(tx.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(DateFormat('dd MMM yyyy, HH:mm').format(tx.date)),
                            trailing: auth.isKaryawan ? null : const Icon(Icons.chevron_right),
                            onTap: auth.isKaryawan ? null : () => _showTransactionDetail(context, tx),
                          ),
                        );
                      },
                    ),
              ),
            ],
          );
        },
      ),
    );
  }
}
