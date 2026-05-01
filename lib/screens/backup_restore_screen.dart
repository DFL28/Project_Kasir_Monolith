import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../providers/financial_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/analytics_provider.dart';
import '../providers/auth_provider.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _isBackingUp = false;
  bool _isRestoring = false;

  Future<void> _backupData() async {
    setState(() => _isBackingUp = true);

    try {
      final financial = Provider.of<FinancialProvider>(context, listen: false);
      final inventory = Provider.of<InventoryProvider>(context, listen: false);
      final analytics = Provider.of<AnalyticsProvider>(context, listen: false);
      final auth = Provider.of<AuthProvider>(context, listen: false);

      final backupData = {
        'version': '1.0',
        'timestamp': DateTime.now().toIso8601String(),
        'financial': financial.getAllDataForExport(),
        'inventory': inventory.getAllDataForExport(),
        'analytics': analytics.getAllDataForExport(),
        'auth': auth.getAllDataForExport(),
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      final filename = 'backup_kasir_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.json';

      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$filename';

      final file = File(filePath)..createSync(recursive: true);
      await file.writeAsString(jsonString);

      // Share the file
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Backup Data Kasir',
        text: 'File backup data aplikasi kasir',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup berhasil!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup gagal: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBackingUp = false);
      }
    }
  }

  Future<void> _restoreData() async {
    try {
      // Pick file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null) return;

      final filePath = result.files.single.path;
      if (filePath == null) return;

      setState(() => _isRestoring = true);
      if (!mounted) return;
      // Confirm restore
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi Restore'),
          content: const Text(
            'Peringatan: Proses restore akan menimpa semua data yang ada dengan data dari file backup. '
            'Pastikan Anda sudah melakukan backup data terkini sebelum melanjutkan.\n\n'
            'Lanjutkan restore?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Restore'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      if (confirmed != true) {
        setState(() => _isRestoring = false);
        return;
      }

      final file = File(filePath);
      final jsonString = await file.readAsString();
      final backupData = json.decode(jsonString) as Map<String, dynamic>;

      if (!mounted) return;
      // Restore data
      final financial = Provider.of<FinancialProvider>(context, listen: false);
      final inventory = Provider.of<InventoryProvider>(context, listen: false);
      final analytics = Provider.of<AnalyticsProvider>(context, listen: false);
      final auth = Provider.of<AuthProvider>(context, listen: false);

      if (backupData['financial'] != null) {
        await financial.importData(backupData['financial']);
      }
      if (backupData['inventory'] != null) {
        await inventory.importData(backupData['inventory']);
      }
      if (backupData['analytics'] != null) {
        await analytics.importData(backupData['analytics']);
      }
      if (backupData['auth'] != null) {
        await auth.importData(backupData['auth']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restore berhasil!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore gagal: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Backup data secara berkala untuk mencegah kehilangan data. '
                        'File backup akan disimpan dan dapat dibagikan ke perangkat lain.',
                        style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Backup Section
            Text('Backup Data', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.cloud_upload, color: Colors.green, size: 32),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Backup Data', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                'Simpan semua data ke file JSON',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: Colors.green,
                        ),
                        icon: _isBackingUp
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.backup),
                        label: Text(_isBackingUp ? 'Membackup...' : 'Backup Sekarang'),
                        onPressed: _isBackingUp ? null : _backupData,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Restore Section
            Text('Restore Data', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.restore, color: Colors.orange, size: 32),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Restore Data', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                'Pulihkan data dari file backup',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.red, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Restore akan menimpa semua data yang ada!',
                              style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          side: const BorderSide(color: Colors.orange),
                        ),
                        icon: _isRestoring
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.file_download, color: Colors.orange),
                        label: Text(
                          _isRestoring ? 'Memrestore...' : 'Pilih File Backup',
                          style: const TextStyle(color: Colors.orange),
                        ),
                        onPressed: _isRestoring ? null : _restoreData,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Data Info Section
            Text('Informasi Data', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Consumer4<FinancialProvider, InventoryProvider, AnalyticsProvider, AuthProvider>(
              builder: (context, financial, inventory, analytics, auth, child) {
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildDataInfoRow('Data Pengeluaran', '${financial.expenses.length} record'),
                        const Divider(),
                        _buildDataInfoRow('Data Shift', '${financial.shifts.length} record'),
                        const Divider(),
                        _buildDataInfoRow('Data Produk', '${inventory.products.length} produk'),
                        const Divider(),
                        _buildDataInfoRow('Data Transaksi', '${analytics.transactions.length} transaksi'),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
