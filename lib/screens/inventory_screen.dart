import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';
import '../models/product.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {

  void _showProductDialog(BuildContext context, InventoryProvider inventory, AuthProvider auth, {Product? product}) {
    final nameCtrl = TextEditingController(text: product?.name);
    final priceCtrl = TextEditingController(text: product?.price.toInt().toString());
    final capitalCtrl = TextEditingController(text: product?.capitalPrice.toInt().toString() ?? '0');
    final stockCtrl = TextEditingController(text: product?.stock.toString());
    final barcodeCtrl = TextEditingController(text: product?.barcode ?? '');
    final sizeCtrl = TextEditingController(text: product?.size ?? '');
    String currentImagePath = product?.imageUrl ?? '';
    String selectedBranch = product?.branchId ?? auth.userBranchId ?? 'Pusat';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Produk')),
                  const SizedBox(height: 8),
                  if (auth.isOwner) ...[
                    TextField(controller: capitalCtrl, decoration: const InputDecoration(labelText: 'Modal Barang / Harga Beli (Rp)'), keyboardType: TextInputType.number),
                    const SizedBox(height: 8),
                  ],
                  TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)'), keyboardType: TextInputType.number),
                  const SizedBox(height: 8),
                  TextField(controller: stockCtrl, decoration: const InputDecoration(labelText: 'Stok'), keyboardType: TextInputType.number),
                  const SizedBox(height: 8),
                  TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Barcode (Opsional)')),
                  const SizedBox(height: 8),
                  TextField(controller: sizeCtrl, decoration: const InputDecoration(labelText: 'Ukuran (S/M/L) (Opsional)')),
                  const SizedBox(height: 12),
                  // Branch selection — Owner can choose, others auto-set
                  if (auth.isOwner) ...[
                    DropdownButtonFormField<String>(
                      value: selectedBranch,
                      decoration: const InputDecoration(labelText: 'Cabang'),
                      items: inventory.getAllBranches().map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => selectedBranch = val);
                      },
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    Text('Cabang: $selectedBranch', style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton.icon(
                    icon: const Icon(Icons.image),
                    label: const Text('Pilih Foto (Galeri/Folder)'),
                    onPressed: () async {
                      final ImagePicker picker = ImagePicker();
                      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        setState(() {
                          currentImagePath = image.path;
                        });
                      }
                    },
                  ),
                  if (currentImagePath.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      currentImagePath.startsWith('http') ? 'URL Gambar Tersimpan' : 'File Lokal Tersimpan!',
                      style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (product != null)
                TextButton(
                  onPressed: () {
                    inventory.removeProduct(product.id);
                    Navigator.pop(ctx);
                  },
                  child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
              FilledButton(
                onPressed: () {
                  final price = double.tryParse(priceCtrl.text) ?? 0;
                  final capitalPrice = auth.isOwner ? (double.tryParse(capitalCtrl.text) ?? 0) : (product?.capitalPrice ?? 0);
                  final stock = int.tryParse(stockCtrl.text) ?? 0;
                  final imageUrl = currentImagePath.isEmpty ? 'https://via.placeholder.com/150' : currentImagePath;

                  if (product == null) {
                    inventory.addProduct(Product(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      name: nameCtrl.text.isEmpty ? 'Produk Baru' : nameCtrl.text,
                      price: price,
                      capitalPrice: capitalPrice,
                      stock: stock,
                      size: sizeCtrl.text.isNotEmpty ? sizeCtrl.text.trim() : null,
                      imageUrl: imageUrl,
                      barcode: barcodeCtrl.text.trim(),
                      branchId: selectedBranch,
                    ));
                  } else {
                    inventory.updateProduct(
                      product.id,
                      name: nameCtrl.text,
                      price: price,
                      capitalPrice: capitalPrice,
                      stock: stock,
                      size: sizeCtrl.text.isNotEmpty ? sizeCtrl.text.trim() : null,
                      imageUrl: imageUrl,
                      barcode: barcodeCtrl.text.trim(),
                      branchId: selectedBranch,
                    );
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
    final auth = Provider.of<AuthProvider>(context);
    final inventory = Provider.of<InventoryProvider>(context);
    final displayProducts = inventory.getDisplayProducts(auth.userBranchId, auth.isOwner);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Inventaris'),
        actions: [
          // Owner: dropdown filter cabang
          if (auth.isOwner)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButton<String>(
                value: inventory.selectedBranchId,
                hint: const Text('Semua Cabang', style: TextStyle(fontSize: 14)),
                underline: const SizedBox(),
                items: [
                  const DropdownMenuItem(value: 'ALL', child: Text('Semua Cabang')),
                  ...inventory.getAllBranches().map((b) => DropdownMenuItem(value: b, child: Text(b))),
                ],
                onChanged: (val) {
                  inventory.setBranchFilter(val == 'ALL' ? null : val);
                },
              ),
            ),
          if (!auth.isKaryawan)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                _showProductDialog(context, inventory, auth);
              },
            )
        ],
      ),
      body: displayProducts.isEmpty
          ? const Center(child: Text('Gudang masih kosong.'))
          : ListView.builder(
              itemCount: displayProducts.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final product = displayProducts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: (kIsWeb || product.imageUrl.startsWith('http'))
                          ? NetworkImage(product.imageUrl) as ImageProvider
                          : FileImage(File(product.imageUrl)),
                      onBackgroundImageError: (e, s) {},
                    ),
                    title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${currencyFormatter.format(product.price)} ${product.size != null ? ' | Ukuran: ${product.size}' : ''}'),
                        Text('Cabang: ${product.branchId}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Stok: ', style: TextStyle(color: Colors.grey)),
                        Text('${product.stock}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (!auth.isKaryawan) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () {
                              _showProductDialog(context, inventory, auth, product: product);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: auth.isKaryawan ? null : FloatingActionButton.extended(
        onPressed: () {
          _showProductDialog(context, inventory, auth);
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
    );
  }
}
