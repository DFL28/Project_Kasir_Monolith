import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/inventory_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/analytics_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../models/transaction.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _barcodeCtrl = TextEditingController();
  final FocusNode _barcodeFocus = FocusNode();

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _barcodeFocus.dispose();
    super.dispose();
  }

  void _onBarcodeScanned(String value) {
    if (value.trim().isEmpty) return;
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final product = inventory.findByBarcodeOrId(value.trim(), auth.userBranchId, auth.isOwner);
    if (product != null) {
      Provider.of<CartProvider>(context, listen: false).addItem(product);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${product.name} ditambahkan'), duration: const Duration(milliseconds: 500)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk tidak ditemukan!'), backgroundColor: Colors.red, duration: Duration(milliseconds: 1000)));
    }
    _barcodeCtrl.clear();
    _barcodeFocus.requestFocus();
  }

  Future<void> _printReceipt(SalesTransaction tx, double cash, double change) async {
    final pdf = pw.Document();
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(child: pw.Text('TOKO BAJU SERBA', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
              pw.SizedBox(height: 4),
              pw.Center(child: pw.Text('Telp: 08123456789', style: const pw.TextStyle(fontSize: 8))),
              pw.SizedBox(height: 8),
              pw.Text('Waktu: ${DateFormat('dd-MM-yyyy HH:mm').format(tx.date)}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('ID: ${tx.id}', style: const pw.TextStyle(fontSize: 8)),
              pw.Divider(),
              ...tx.items.map((item) {
                return pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(item.product.name, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('${item.quantity} x ${currencyFormatter.format(item.product.price)}', style: const pw.TextStyle(fontSize: 8)),
                        pw.Text(currencyFormatter.format(item.product.price * item.quantity), style: const pw.TextStyle(fontSize: 8)),
                      ],
                    ),
                  ],
                );
              }),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Subtotal', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(currencyFormatter.format(tx.subtotalAmount), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              if (tx.discountAmount > 0)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Diskon', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text('-${currencyFormatter.format(tx.discountAmount)}', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('PPN Pajak', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(currencyFormatter.format(tx.taxAmount), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  pw.Text(currencyFormatter.format(tx.totalAmount), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TUNAI', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(currencyFormatter.format(cash), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('KEMBALI', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(currencyFormatter.format(change), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Center(child: pw.Text('Terima Kasih!', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  void _showCheckoutDialog(BuildContext context, CartProvider cart, AnalyticsProvider analytics, InventoryProvider inventory, SettingsProvider settings) {
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
    final cashCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final cash = double.tryParse(cashCtrl.text) ?? 0;
          final returning = cash - cart.totalAmount(settings.taxRate);
          return AlertDialog(
            title: const Text('Pembayaran'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Total Bayar: ${currencyFormatter.format(cart.totalAmount(settings.taxRate))}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: cashCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Uang Tunai (Rp)', prefixIcon: Icon(Icons.money)),
                  onChanged: (v) => setState((){}),
                ),
                if (cash > 0) ...[
                  const SizedBox(height: 16),
                  Text(returning >= 0 ? 'Kembalian: ${currencyFormatter.format(returning)}' : 'Uang Kurang: ${currencyFormatter.format(returning.abs())}', style: TextStyle(color: returning >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                ]
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
              FilledButton(
                onPressed: cash >= cart.totalAmount(settings.taxRate) ? () {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  final tx = SalesTransaction(
                    branchId: auth.userBranchId ?? 'Pusat',
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    date: DateTime.now(),
                    items: cart.items.values.toList(),
                    subtotalAmount: cart.subtotalAmount,
                    taxAmount: cart.taxAmount(settings.taxRate),
                    discountAmount: cart.discountAmount,
                    totalAmount: cart.totalAmount(settings.taxRate),
                  );
                  
                  // Reduce stock globally
                  for (var item in tx.items) {
                    inventory.reduceStock(item.product.id, item.quantity);
                  }
                  
                  analytics.addTransaction(tx);
                  cart.clear();
                  Navigator.pop(ctx);
                  
                  showDialog(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      title: const Text('Transaksi Berhasil!'),
                      content: Text('Kembalian: ${currencyFormatter.format(returning)}\n\nApakah anda ingin mencetak struk?'),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(dialogCtx);
                            if (MediaQuery.of(context).size.width <= 800) {
                              Navigator.pop(context);
                            }
                          },
                          child: const Text('Tutup'),
                        ),
                        FilledButton.icon(
                          icon: const Icon(Icons.print),
                          label: const Text('Cetak Struk'),
                          onPressed: () {
                            Navigator.pop(dialogCtx);
                            if (MediaQuery.of(context).size.width <= 800) {
                              Navigator.pop(context);
                            }
                            _printReceipt(tx, cash, returning);
                          },
                        ),
                      ],
                    ),
                  );
                } : null,
                child: const Text('Bayar'),
              ),
            ]
          );
        }
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(title: const Text('Point of Sale')),
      body: isDesktop
          ? Row(
              children: [
                Expanded(flex: 2, child: _buildProductList()),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(flex: 1, child: _buildCartPanel(context)),
              ],
            )
          : _buildProductList(),
      floatingActionButton: isDesktop
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => DraggableScrollableSheet(
                    initialChildSize: 0.8,
                    maxChildSize: 0.9,
                    builder: (_, controller) => Container(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: _buildCartPanel(context),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.shopping_cart),
              label: Consumer<CartProvider>(
                builder: (context, cart, child) => Text('${cart.items.length} Items'),
              ),
            ),
    );
  }

  Widget _buildProductList() {
    final auth = Provider.of<AuthProvider>(context);
    return Consumer<InventoryProvider>(
      builder: (context, inventory, child) {
        final products = inventory.getDisplayProducts(auth.userBranchId, auth.isOwner);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _barcodeCtrl,
                focusNode: _barcodeFocus,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Scan Barcode atau masukkan ID Produk...',
                  prefixIcon: const Icon(Icons.qr_code_scanner),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                ),
                onSubmitted: _onBarcodeScanned,
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            childAspectRatio: 0.8,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Provider.of<CartProvider>(context, listen: false).addItem(product);
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: (kIsWeb || product.imageUrl.startsWith('http'))
                                ? Image.network(
                                    product.imageUrl,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Icon(Icons.checkroom, size: 48, color: Theme.of(context).colorScheme.primary),
                                  )
                                : Image.file(
                                    File(product.imageUrl),
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Icon(Icons.checkroom, size: 48, color: Theme.of(context).colorScheme.primary),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1),
                      Text('Stok: ${product.stock}', style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(currencyFormatter.format(product.price), style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCartPanel(BuildContext context) {
    return Consumer3<CartProvider, AnalyticsProvider, SettingsProvider>(
      builder: (context, cart, analytics, settings, child) {
        final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Keranjang', style: Theme.of(context).textTheme.titleLarge),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: cart.clear,
                  )
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: cart.items.isEmpty
                  ? const Center(child: Text('Keranjang kosong'))
                  : ListView.builder(
                      itemCount: cart.items.length,
                      itemBuilder: (context, index) {
                        final currItem = cart.items.values.toList()[index];
                        return ListTile(
                          title: Text(currItem.product.name),
                          subtitle: Text(currencyFormatter.format(currItem.product.price)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => cart.removeItem(currItem.product.id),
                              ),
                              Text('${currItem.quantity}'),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => cart.addItem(currItem.product),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:', style: TextStyle(color: Colors.grey)),
                      Text(currencyFormatter.format(cart.subtotalAmount), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () {
                           showDialog(context: context, builder: (ctx) {
                             final discCtrl = TextEditingController(text: cart.discountAmount.toInt().toString());
                             return AlertDialog(
                               title: const Text('Input Diskon Transaksi'),
                               content: TextField(
                                 controller: discCtrl,
                                 keyboardType: TextInputType.number,
                                 decoration: const InputDecoration(labelText: 'Nominal Diskon (Rp)'),
                               ),
                               actions: [
                                 TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text('Batal')),
                                 FilledButton(onPressed: (){
                                   final val = double.tryParse(discCtrl.text) ?? 0;
                                   cart.setDiscount(val);
                                   Navigator.pop(ctx);
                                 }, child: const Text('Ok'))
                               ],
                             );
                           });
                        },
                        child: Text('Diskon: (Tap untuk ubah)', style: TextStyle(color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline)),
                      ),
                      Text('- ${currencyFormatter.format(cart.discountAmount)}', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pajak PPN (${(settings.taxRate * 100).toStringAsFixed(0)}%):', style: const TextStyle(color: Colors.grey)),
                      Text(currencyFormatter.format(cart.taxAmount(settings.taxRate)), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Bayar:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(currencyFormatter.format(cart.totalAmount(settings.taxRate)), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                      onPressed: cart.items.isEmpty
                          ? null
                          : () {
                              final inventory = Provider.of<InventoryProvider>(context, listen: false);
                              _showCheckoutDialog(context, cart, analytics, inventory, settings);
                            },
                      child: const Text('Checkout', style: TextStyle(fontSize: 16)),
                    ),
                  )
                ],
              ),
            )
          ],
        );
      },
    );
  }
}
