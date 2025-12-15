import 'package:expansetrackerv002/pages/notes_pages/notes_page.dart';
import 'package:expansetrackerv002/pages/transactions_pages/dashboard_page.dart';
import 'package:expansetrackerv002/pages/transactions_pages/transaction_history_page.dart';
import 'package:expansetrackerv002/pages/widgets/setting_page.dart';
import 'package:expansetrackerv002/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppWrapper extends StatefulWidget {
  final dynamic initialIndex;
  const AppWrapper({super.key, this.initialIndex = 0});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  late int _selectedIndex;

  // New: State to track the last known connectivity status
  bool? _lastOnlineStatus;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  //int _selectedIndex = 0;
  final ConnectivityService _connectivityService = ConnectivityService();

  static final List<Widget> _widgetOptions = <Widget>[
    DashboardPage(),
    const TransactionHistoryPage(),
    const NotesPage(),
    const SettingsPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Helper to show the sync message
  void _showSyncMessage() {
    Get.snackbar(
      "Connection Restored",
      "Syncing cached data with the server...",
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.blue.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      icon: const Icon(Icons.cloud_sync, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _connectivityService.connectionStatus,
      initialData: true,
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? true;

        // --- Connectivity Status Check and Sync Message Logic ---
        if (_lastOnlineStatus != null) {
          // Check for transition from offline (false) to online (true)
          if (_lastOnlineStatus == false && isOnline == true) {
            // Use Future.microtask to ensure the snackbar is shown after the build completes
            Future.microtask(_showSyncMessage);
          }
        }

        // Update the last status for the next build
        _lastOnlineStatus = isOnline;
        // --------------------------------------------------------

        final List<Widget> bodyContent = [
          if (!isOnline)
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.red,
              child: const SafeArea(
                bottom: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off, color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Offline Mode - Using cached data.',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _widgetOptions.elementAt(_selectedIndex)),
        ];

        return Scaffold(
          body: Column(children: bodyContent),
          bottomNavigationBar: BottomNavigationBar(
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: 'History',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.note_add_sharp),
                label: 'Notes',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Setting',
              ),
            ],
            currentIndex: _selectedIndex,
            selectedItemColor: Theme.of(context).primaryColor,
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            elevation: 10,
            onTap: _onItemTapped,
          ),
        );
      },
    );
  }
}
