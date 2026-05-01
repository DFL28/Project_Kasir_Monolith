import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/inventory_provider.dart';
import '../models/user.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Pengguna')),
      body: Consumer<AuthProvider>(
        builder: (context, auth, child) {
          final users = auth.users;
          return ListView.builder(
            itemCount: users.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: user.role == UserRole.owner ? Colors.red.shade100 : (user.role == UserRole.admin ? Colors.orange.shade100 : Colors.blue.shade100),
                    backgroundImage: user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty 
                        ? (kIsWeb || user.profileImageUrl!.startsWith('http') 
                            ? NetworkImage(user.profileImageUrl!) as ImageProvider 
                            : FileImage(File(user.profileImageUrl!)))
                        : null,
                    child: user.profileImageUrl == null || user.profileImageUrl!.isEmpty ? Icon(Icons.person, color: user.role == UserRole.owner ? Colors.red : Colors.blue) : null,
                  ),
                  title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '@${user.username} - ${user.role.name.toUpperCase()} | Cabang: ${user.branchId ?? "Pusat"}\n'
                      'Gaji: ${currencyFormatter.format(user.baseSalary)} | Kasbon: ${currencyFormatter.format(user.kasbon)}',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showUserDialog(context, auth, user: user),
                      ),
                      if (user.id != auth.currentUser?.id)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => auth.removeUser(user.id),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showUserDialog(context, Provider.of<AuthProvider>(context, listen: false));
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Karyawan'),
      ),
    );
  }

  void _showUserDialog(BuildContext context, AuthProvider auth, {User? user}) {
    final nameCtrl = TextEditingController(text: user?.name);
    final usernameCtrl = TextEditingController(text: user?.username);
    final passwordCtrl = TextEditingController(text: user?.password);
    final salaryCtrl = TextEditingController(text: user?.baseSalary.toInt().toString());
    final kasbonCtrl = TextEditingController(text: user?.kasbon.toInt().toString());
    String selectedBranch = user?.branchId ?? 'Pusat';
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    
    UserRole selectedRole = user?.role ?? UserRole.karyawan;
    DateTime selectedJoinDate = user?.joinDate ?? DateTime.now();
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
        title: Text(user == null ? 'Tambah Karyawan / Admin' : 'Edit Karyawan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<UserRole>(
                value: selectedRole,
                decoration: const InputDecoration(labelText: 'Peran (Role)'),
                items: UserRole.values.map((role) => DropdownMenuItem(value: role, child: Text(role.name.toUpperCase()))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selectedRole = val);
                },
              ),
              const SizedBox(height: 8),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
              const SizedBox(height: 8),
              TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: 'Username')),
              const SizedBox(height: 8),
              TextField(controller: passwordCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
              const SizedBox(height: 8),
              TextField(controller: salaryCtrl, decoration: const InputDecoration(labelText: 'Gaji Pokok (Rp)'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextField(controller: kasbonCtrl, decoration: const InputDecoration(labelText: 'Kasbon / Potongan (Rp)'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              if (selectedRole != UserRole.owner) ...[
                DropdownButtonFormField<String>(
                  value: inventory.getAllBranches().contains(selectedBranch) ? selectedBranch : null,
                  decoration: const InputDecoration(labelText: 'Toko / Cabang'),
                  items: inventory.getAllBranches().map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => selectedBranch = val);
                  },
                ),
                const SizedBox(height: 8),
              ],
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tanggal Bergabung', style: TextStyle(fontSize: 12, color: Colors.grey)),
                subtitle: Text(DateFormat('dd MMMM yyyy').format(selectedJoinDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedJoinDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() => selectedJoinDate = picked);
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final salary = double.tryParse(salaryCtrl.text) ?? 0.0;
              final kasbon = double.tryParse(kasbonCtrl.text) ?? 0.0;
              try {
                if (user == null) {
                  await auth.addUser(User(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameCtrl.text,
                    username: usernameCtrl.text,
                    password: passwordCtrl.text,
                    role: selectedRole,
                    baseSalary: salary,
                    kasbon: kasbon,
                    joinDate: selectedJoinDate,
                    branchId: selectedRole == UserRole.owner ? 'Pusat' : selectedBranch,
                  ));
                } else {
                  await auth.updateUser(
                    user.id, 
                    name: nameCtrl.text, 
                    username: usernameCtrl.text, 
                    password: passwordCtrl.text,
                    baseSalary: salary,
                    kasbon: kasbon,
                    role: selectedRole,
                    joinDate: selectedJoinDate,
                    branchId: selectedRole == UserRole.owner ? 'Pusat' : selectedBranch,
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
              } catch(e) {
                if (ctx.mounted) {
                   ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Error Database: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
      )
    );
  }
}
