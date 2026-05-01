import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../models/expense.dart';

class FinancialReportDetailScreen extends StatelessWidget {
  final String title;
  final List<SalesTransaction>? transactions;
  final List<Expense>? expenses;

  const FinancialReportDetailScreen({
    super.key,
    required this.title,
    this.transactions,
    this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (transactions != null) ...[
            Text('Transaksi Penjualan', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...transactions!.map((tx) => ListTile(
              title: Text('ID: ${tx.id}'),
              subtitle: Text(DateFormat('dd MMM yyyy HH:mm').format(tx.date)),
              trailing: Text(currencyFormatter.format(tx.totalAmount)),
            )),
          ],
          if (expenses != null) ...[
            if (transactions != null) const Divider(height: 32),
            Text('Daftar Pengeluaran', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...expenses!.map((ex) => ListTile(
              title: Text(ex.title),
              subtitle: Text(ex.category),
              trailing: Text(currencyFormatter.format(ex.amount), style: const TextStyle(color: Colors.red)),
            )),
          ],
          if ((transactions == null || transactions!.isEmpty) && (expenses == null || expenses!.isEmpty))
            const Center(child: Text('Tidak ada data untuk periode ini')),
        ],
      ),
    );
  }
}
