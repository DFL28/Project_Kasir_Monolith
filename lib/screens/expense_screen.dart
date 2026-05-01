import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../providers/financial_provider.dart';
import '../providers/auth_provider.dart';
import '../models/expense.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  String _selectedCategory = Expense.categories.first;
  String _selectedPaymentMethod = 'cash';
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengeluaran'),
        actions: [
          if (auth.isOwner || auth.isManager)
            IconButton(
              icon: const Icon(Icons.history),
              onPressed: () => _showExpenseHistory(context),
              tooltip: 'Riwayat Pengeluaran',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catat Pengeluaran Baru',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),

                    // Title
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Judul Pengeluaran',
                          hintText: 'Contoh: Beli perlengkapan kebersihan',
                          prefixIcon: Icon(Icons.title),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Amount
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Jumlah (Rp)',
                          hintText: '0',
                          prefixIcon: Icon(Icons.money),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    const SizedBox(height: 16),

                    // Category
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        prefixIcon: Icon(Icons.category),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      ),
                      items: Expense.categories.map((category) {
                        return DropdownMenuItem(value: category, child: Text(category));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Payment Method
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPaymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Metode Pembayaran',
                        prefixIcon: Icon(Icons.payment),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('Tunai')),
                        DropdownMenuItem(value: 'transfer', child: Text('Transfer Bank')),
                        DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedPaymentMethod = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Date
                    InkWell(
                      onTap: _selectDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tanggal',
                          prefixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(DateFormat('dd MMMM yyyy').format(_selectedDate)),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Description
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Keterangan (Opsional)',
                          hintText: 'Deskripsi tambahan...',
                          prefixIcon: Icon(Icons.description),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        maxLines: 3,
                      ),
                    const SizedBox(height: 24),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.save),
                        label: const Text('Simpan Pengeluaran', style: TextStyle(fontSize: 16)),
                        onPressed: () => _saveExpense(context, auth),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Recent Expenses
            const SizedBox(height: 24),
            Text(
              'Pengeluaran Terakhir',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Consumer<FinancialProvider>(
              builder: (context, financial, child) {
                final recentExpenses = financial.expenses
                    .where((e) => e.branchId == auth.userBranchId || auth.isOwner)
                    .toList()
                  ..sort((a, b) => b.date.compareTo(a.date));

                if (recentExpenses.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text('Belum ada pengeluaran', style: TextStyle(color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentExpenses.length > 5 ? 5 : recentExpenses.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final expense = recentExpenses[index];
                    return Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.errorContainer,
                          child: Icon(Icons.arrow_upward, color: Theme.of(context).colorScheme.onErrorContainer),
                        ),
                        title: Text(expense.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${expense.category} • ${DateFormat('dd MMM yyyy').format(expense.date)}',
                        ),
                        trailing: Text(
                          '-${currencyFormatter.format(expense.amount)}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        onTap: () => _showExpenseDetail(context, expense),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _saveExpense(BuildContext context, AuthProvider auth) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Pengeluaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Judul Pengeluaran'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              decoration: const InputDecoration(labelText: 'Jumlah (Rp)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Keterangan'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Judul dan jumlah harus diisi'), backgroundColor: Colors.red),
                );
                return;
              }

              final amount = double.tryParse(amountCtrl.text);
              if (amount == null || amount <= 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Jumlah harus lebih dari 0'), backgroundColor: Colors.red),
                );
                return;
              }

              final financial = Provider.of<FinancialProvider>(context, listen: false);
              financial.addExpense(Expense(
                id: const Uuid().v4(),
                title: titleCtrl.text,
                category: _selectedCategory,
                amount: amount,
                date: _selectedDate,
                description: descCtrl.text,
                branchId: auth.userBranchId ?? 'Pusat',
                userId: auth.currentUser?.id ?? 'unknown',
                paymentMethod: _selectedPaymentMethod,
              ));

              Navigator.pop(ctx);
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Pengeluaran berhasil disimpan'), backgroundColor: Colors.green),
              );

              // Clear form
              titleCtrl.clear();
              amountCtrl.clear();
              descCtrl.clear();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showExpenseHistory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, controller) => Consumer2<FinancialProvider, AuthProvider>(
          builder: (context, financial, auth, child) {
            final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
            final expenses = financial.expenses
                .where((e) => e.branchId == auth.userBranchId || auth.isOwner)
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Riwayat Pengeluaran',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: expenses.isEmpty
                      ? const Center(child: Text('Belum ada riwayat pengeluaran'))
                      : ListView.separated(
                          controller: controller,
                          itemCount: expenses.length,
                          separatorBuilder: (context, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final expense = expenses[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.errorContainer,
                                child: Icon(Icons.receipt, color: Theme.of(context).colorScheme.onErrorContainer),
                              ),
                              title: Text(expense.title),
                              subtitle: Text(
                                '${expense.category} • ${DateFormat('dd MMM yyyy').format(expense.date)}',
                              ),
                              trailing: Text(
                                '-${currencyFormatter.format(expense.amount)}',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onTap: () => _showExpenseDetail(context, expense),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showExpenseDetail(BuildContext context, Expense expense) {
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detail Pengeluaran',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _buildDetailRow('Judul', expense.title),
            _buildDetailRow('Kategori', expense.category),
            _buildDetailRow('Jumlah', currencyFormatter.format(expense.amount)),
            _buildDetailRow('Tanggal', DateFormat('dd MMMM yyyy').format(expense.date)),
            _buildDetailRow('Metode Pembayaran', expense.paymentMethod.toUpperCase()),
            if (expense.description.isNotEmpty) _buildDetailRow('Keterangan', expense.description),
            _buildDetailRow('Cabang', expense.branchId),
            const SizedBox(height: 16),
            if (auth.isOwner || auth.isManager)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Hapus Pengeluaran', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: () {
                    Provider.of<FinancialProvider>(context, listen: false).deleteExpense(expense.id);
                    Navigator.pop(ctx);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pengeluaran dihapus'), backgroundColor: Colors.green),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
