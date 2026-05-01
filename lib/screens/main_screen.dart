import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'pos_screen.dart';
import 'inventory_screen.dart';
import 'prediction_screen.dart';
import 'manage_users_screen.dart';
import 'settings_screen.dart';
import 'transaction_history_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void _editProfileDialog(BuildContext context, AuthProvider auth) {
    if (auth.currentUser == null) return;
    final user = auth.currentUser!;
    final nameCtrl = TextEditingController(text: user.name);
    final usernameCtrl = TextEditingController(text: user.username);
    final passwordCtrl = TextEditingController(text: user.password);

    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
    final sisaGaji = user.baseSalary - user.kasbon;

    String currentImagePath = user.profileImageUrl ?? '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Profil Saya'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        backgroundImage: currentImagePath.isNotEmpty 
                            ? (kIsWeb || currentImagePath.startsWith('http') 
                                ? NetworkImage(currentImagePath) as ImageProvider 
                                : FileImage(File(currentImagePath)))
                            : null,
                        child: currentImagePath.isEmpty ? const Icon(Icons.person, size: 50) : null,
                      ),
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: IconButton(
                          icon: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Center(child: Text('Bergabung sejak: ${DateFormat('dd MMMM yyyy').format(user.joinDate)}', style: const TextStyle(color: Colors.grey, fontSize: 12))),
                const SizedBox(height: 16),
                if (!auth.isOwner) ...[
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Informasi Gaji', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const Divider(),
                        Text('Gaji Pokok: ${currencyFormatter.format(user.baseSalary)}'),
                        Text('Kasbon / Potongan: ${currencyFormatter.format(user.kasbon)}', style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 8),
                        Text('Gaji Bersih Diterima: ${currencyFormatter.format(sisaGaji)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const Text('Ubah Data Akun', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
              const SizedBox(height: 8),
              TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: 'Username')),
              const SizedBox(height: 8),
              TextField(controller: passwordCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              auth.updateUser(user.id, name: nameCtrl.text, username: usernameCtrl.text, password: passwordCtrl.text, profileImageUrl: currentImagePath);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width > 800;
    final auth = Provider.of<AuthProvider>(context);
    
    // Role-based screen access
    final List<Widget> screens;
    if (auth.isOwner) {
      screens = const [
        DashboardScreen(),
        PosScreen(),
        InventoryScreen(),
        TransactionHistoryScreen(),
        PredictionScreen(),
        ManageUsersScreen(),
        SettingsScreen(),
      ];
    } else if (auth.isAdmin) {
      screens = const [
        DashboardScreen(),
        PosScreen(),
        InventoryScreen(),
        TransactionHistoryScreen(),
        SettingsScreen(),
      ];
    } else {
      screens = const [
        PosScreen(),
        InventoryScreen(),
        TransactionHistoryScreen(),
      ];
    }

    void onItemTapped(int index) {
      if (index == screens.length) {
        auth.logout();
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
        return;
      }
      setState(() {
        _selectedIndex = index;
      });
    }

    final List<NavigationRailDestination> dests;
    if (auth.isOwner) {
      dests = const [
        NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Dashboard')),
        NavigationRailDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: Text('POS')),
        NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Inventory')),
        NavigationRailDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: Text('Riwayat')),
        NavigationRailDestination(icon: Icon(Icons.auto_graph_outlined), selectedIcon: Icon(Icons.auto_graph), label: Text('Prediction')),
        NavigationRailDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: Text('Karyawan')),
        NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Pengaturan')),
        NavigationRailDestination(icon: Icon(Icons.logout), label: Text('Logout')),
      ];
    } else if (auth.isAdmin) {
      dests = const [
        NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Dashboard')),
        NavigationRailDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: Text('POS')),
        NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Inventory')),
        NavigationRailDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: Text('Riwayat')),
        NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Pengaturan')),
        NavigationRailDestination(icon: Icon(Icons.logout), label: Text('Logout')),
      ];
    } else {
      dests = const [
        NavigationRailDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: Text('POS')),
        NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Inventory')),
        NavigationRailDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: Text('Riwayat')),
        NavigationRailDestination(icon: Icon(Icons.logout), label: Text('Logout')),
      ];
    }

    final List<BottomNavigationBarItem> bottomItems;
    if (auth.isOwner) {
      bottomItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.point_of_sale), label: 'POS'),
        BottomNavigationBarItem(icon: Icon(Icons.inventory_2), label: 'Inventory'),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        BottomNavigationBarItem(icon: Icon(Icons.auto_graph), label: 'Prediction'),
        BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Karyawan'),
        BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Pengaturan'),
        BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
      ];
    } else if (auth.isAdmin) {
      bottomItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.point_of_sale), label: 'POS'),
        BottomNavigationBarItem(icon: Icon(Icons.inventory_2), label: 'Inventory'),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Pengaturan'),
        BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
      ];
    } else {
      bottomItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.point_of_sale), label: 'POS'),
        BottomNavigationBarItem(icon: Icon(Icons.inventory_2), label: 'Inventory'),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
      ];
    }

    int safeIndex = _selectedIndex < screens.length ? _selectedIndex : 0;

    return Scaffold(
      appBar: !isDesktop ? AppBar(
        title: GestureDetector(
          onTap: () => _editProfileDialog(context, auth),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: auth.isOwner ? Colors.red.shade100 : Colors.blue.shade100,
                backgroundImage: auth.currentUser?.profileImageUrl != null && auth.currentUser!.profileImageUrl!.isNotEmpty
                        ? (kIsWeb || auth.currentUser!.profileImageUrl!.startsWith('http') 
                            ? NetworkImage(auth.currentUser!.profileImageUrl!) as ImageProvider 
                            : FileImage(File(auth.currentUser!.profileImageUrl!)))
                        : null,
                child: auth.currentUser?.profileImageUrl == null || auth.currentUser!.profileImageUrl!.isEmpty ? Icon(Icons.person, size: 16, color: auth.isOwner ? Colors.red : Colors.blue) : null,
              ),
              const SizedBox(width: 8),
              Text('Hi, ${auth.currentUser?.name} \u270E', style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout), 
            onPressed: () {
              auth.logout();
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
            }
          )
        ],
      ) : null,
      body: Row(
        children: [
          if (isDesktop)
            NavigationRail(
              selectedIndex: _selectedIndex < dests.length - 1 ? _selectedIndex : 0,
              onDestinationSelected: onItemTapped,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: GestureDetector(
                  onTap: () => _editProfileDialog(context, auth),
                  child: Column(
                    children: [
                      CircleAvatar(
                        backgroundColor: auth.isOwner ? Colors.red.shade100 : Colors.blue.shade100,
                        backgroundImage: auth.currentUser?.profileImageUrl != null && auth.currentUser!.profileImageUrl!.isNotEmpty
                            ? (kIsWeb || auth.currentUser!.profileImageUrl!.startsWith('http') 
                                ? NetworkImage(auth.currentUser!.profileImageUrl!) as ImageProvider 
                                : FileImage(File(auth.currentUser!.profileImageUrl!)))
                            : null,
                        child: auth.currentUser?.profileImageUrl == null || auth.currentUser!.profileImageUrl!.isEmpty ? Icon(Icons.person, color: auth.isOwner ? Colors.red : Colors.blue) : null,
                      ),
                      const SizedBox(height: 8),
                      Text('${auth.currentUser?.name} \u270E', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
              destinations: dests,
            ),
          if (isDesktop) const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: screens[safeIndex]),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : BottomNavigationBar(
              currentIndex: _selectedIndex < bottomItems.length - 1 ? _selectedIndex : 0,
              onTap: onItemTapped,
              type: BottomNavigationBarType.fixed,
              items: bottomItems.sublist(0, bottomItems.length - 1), // Hide logout from bottom nav, it's in AppBar
            ),
    );
  }
}

