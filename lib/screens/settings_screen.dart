import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Toko')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── PPN Tax Config ───
            if (auth.isOwner) ...[
              Text('Konfigurasi Keuangan', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Consumer<SettingsProvider>(
                    builder: (context, settings, child) {
                      final taxCtrl = TextEditingController(text: (settings.taxRate * 100).toStringAsFixed(0));
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: taxCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Pajak PPN (%)',
                                hintText: 'Misal: 11',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          FilledButton.icon(
                            onPressed: () {
                              final val = double.tryParse(taxCtrl.text);
                              if (val != null && val >= 0 && val <= 100) {
                                settings.updateTaxRate(val / 100.0);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Pajak PPN berhasil diperbarui!')),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Angka tidak valid!'), backgroundColor: Colors.red),
                                );
                              }
                            },
                            icon: const Icon(Icons.save),
                            label: const Text('Simpan'),
                          )
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],

            // ─── Branch Management (Owner only) ───
            if (auth.isOwner) ...[
              Text('Manajemen Cabang', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Consumer<InventoryProvider>(
                builder: (context, inventory, child) {
                  final branches = inventory.getAllBranches();
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...branches.map((branch) => ListTile(
                            leading: const Icon(Icons.store),
                            title: Text(branch),
                            subtitle: Text('${inventory.products.where((p) => p.branchId == branch).length} produk'),
                          )),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.add_business),
                              label: const Text('Tambah Cabang Baru'),
                              onPressed: () {
                                _showAddBranchDialog(context, inventory);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],

            // ─── Info for non-owner ───
            if (!auth.isOwner) ...[
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Informasi Akun', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      Text('Nama: ${auth.currentUser?.name ?? "-"}'),
                      Text('Role: ${auth.currentUser?.role.name ?? "-"}'),
                      Text('Cabang: ${auth.userBranchId ?? "-"}'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddBranchDialog(BuildContext context, InventoryProvider inventory) {
    final branchCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Cabang Baru'),
        content: TextField(
          controller: branchCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Cabang',
            hintText: 'Misal: Toko C',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final name = branchCtrl.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nama cabang tidak boleh kosong!'), backgroundColor: Colors.red),
                );
                return;
              }
              if (inventory.getAllBranches().contains(name)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cabang sudah ada!'), backgroundColor: Colors.orange),
                );
                return;
              }
              inventory.addBranch(name);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Cabang "$name" berhasil ditambahkan!')),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }
}
