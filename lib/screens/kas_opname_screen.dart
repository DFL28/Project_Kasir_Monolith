import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/financial_provider.dart';

class KasOpnameScreen extends StatefulWidget {
  final String shiftId;

  const KasOpnameScreen({super.key, required this.shiftId});

  @override
  State<KasOpnameScreen> createState() => _KasOpnameScreenState();
}

class _KasOpnameScreenState extends State<KasOpnameScreen> {
  // Denominations for Indonesian Rupiah
  final List<int> _denominations = [100000, 50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100];
  final Map<int, int> _counts = {};

  @override
  void initState() {
    super.initState();
    for (var denom in _denominations) {
      _counts[denom] = 0;
    }
  }

  double get _totalAmount {
    return _counts.entries.fold<double>(0, (sum, e) => sum + (e.key * e.value));
  }

  @override
  Widget build(BuildContext context) {
    final financial = Provider.of<FinancialProvider>(context);
    final shift = financial.getShiftById(widget.shiftId);
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    if (shift == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kas Opname')),
        body: const Center(child: Text('Shift tidak ditemukan')),
      );
    }

    final difference = _totalAmount - shift.closingCash;
    final isShortage = difference < 0;
    final isOverage = difference > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kas Opname'),
        backgroundColor: isShortage
            ? Colors.red.shade50
            : isOverage
                ? Colors.green.shade50
                : null,
      ),
      body: Column(
        children: [
          // Summary Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isShortage
                  ? Colors.red.withValues(alpha: 0.1)
                  : isOverage
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isShortage
                    ? Colors.red
                    : isOverage
                        ? Colors.green
                        : Colors.grey.shade300,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kas Menurut Catatan', style: TextStyle(color: Colors.grey)),
                    Text(currencyFormatter.format(shift.closingCash), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kas Hasil Penghitungan', style: TextStyle(color: Colors.grey)),
                    Text(currencyFormatter.format(_totalAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isShortage ? 'Kekurangan' : isOverage ? 'Kelebihan' : 'Sesuai',
                      style: TextStyle(
                        color: isShortage ? Colors.red : isOverage ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${isShortage ? '-' : '+'}${currencyFormatter.format(difference.abs())}',
                      style: TextStyle(
                        color: isShortage ? Colors.red : isOverage ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Denominations Input
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _denominations.length,
              separatorBuilder: (context, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final denom = _denominations[index];
                final count = _counts[denom] ?? 0;
                final subtotal = denom * count;

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Denomination label
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currencyFormatter.format(denom),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                'Lembar/Koin',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Counter
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () {
                                setState(() {
                                  if (_counts[denom]! > 0) {
                                    _counts[denom] = _counts[denom]! - 1;
                                  }
                                });
                              },
                            ),
                            SizedBox(
                              width: 50,
                              child: TextField(
                                textAlign: TextAlign.center,
                                keyboardType: TextInputType.number,
                                controller: TextEditingController(text: count.toString()),
                                onChanged: (value) {
                                  setState(() {
                                    _counts[denom] = int.tryParse(value) ?? 0;
                                  });
                                },
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () {
                                setState(() {
                                  _counts[denom] = _counts[denom]! + 1;
                                });
                              },
                            ),
                          ],
                        ),
                        // Subtotal
                        SizedBox(
                          width: 100,
                          child: Text(
                            currencyFormatter.format(subtotal),
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Action Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Hitung:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(
                        currencyFormatter.format(_totalAmount),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: difference == 0 ? Colors.green : Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: difference == 0 ? Colors.green : Colors.blue,
                      ),
                      icon: const Icon(Icons.check_circle),
                      label: Text(difference == 0 ? 'Kas Sesuai - Selesai' : 'Konfirmasi Opname'),
                      onPressed: () => _confirmOpname(context, shift, currencyFormatter),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmOpname(BuildContext context, dynamic shift, NumberFormat currencyFormatter) {
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hasil Opname'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kas Menurut Catatan: ${currencyFormatter.format(shift.closingCash)}'),
            Text('Kas Hasil Opname: ${currencyFormatter.format(_totalAmount)}'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _totalAmount >= shift.closingCash ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _totalAmount >= shift.closingCash ? 'Kelebihan Kas' : 'Kekurangan Kas',
                    style: TextStyle(
                      color: _totalAmount >= shift.closingCash ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${_totalAmount >= shift.closingCash ? '+' : '-'}${currencyFormatter.format((_totalAmount - shift.closingCash).abs())}',
                    style: TextStyle(
                      color: _totalAmount >= shift.closingCash ? Colors.green : Colors.red,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Tambahan',
                hintText: 'Jelaskan penyebab selisih jika ada...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Konfirmasi'),
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(ctx); // Close kas opname
              Navigator.pop(ctx); // Close shift detail

              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text('Kas Opname berhasil disimpan'),
                  backgroundColor: Colors.green,
                ),
              );

              // Save opname results as notes
              final financial = Provider.of<FinancialProvider>(context, listen: false);
              final String opnameNotes = "Hasil Opname: ${currencyFormatter.format(_totalAmount)}\n"
                                        "Selisih: ${currencyFormatter.format(_totalAmount - shift.closingCash)}\n"
                                        "Catatan: ${notesCtrl.text}";
              financial.updateShiftNotes(widget.shiftId, opnameNotes);
            },
          ),
        ],
      ),
    );
  }
}
