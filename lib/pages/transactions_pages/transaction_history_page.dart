import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expansetrackerv002/pages/transactions_pages/add_transaction_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../controllers/transaction_controller.dart';
import '../../services/firestore_services.dart';
import 'transaction_detail_page.dart';

class TransactionHistoryPage extends StatefulWidget {
  final String? initialSearch;
  const TransactionHistoryPage({super.key, this.initialSearch});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  final TransactionController tc = Get.find<TransactionController>();
  final TextEditingController searchCtrl = TextEditingController();
  final RxString searchText = ''.obs; // Reactive state for local filtering

  // Reactive state for date range filtering
  final Rx<DateTime?> startDate = Rx<DateTime?>(
    DateTime.now().subtract(const Duration(days: 30)),
  );
  // Initialize end date to the end of today (23:59:59)
  final Rx<DateTime?> endDate = Rx<DateTime?>(DateTime.now());

  // Hold the currently fetched documents for local filtering and CSV export
  List<QueryDocumentSnapshot> _currentDocuments = [];

  @override
  void initState() {
    super.initState();
    // Initialize search text if provided
    if (widget.initialSearch != null) {
      searchCtrl.text = widget.initialSearch!;
      searchText.value = widget.initialSearch!;
    }
    // Listen to text changes for local filtering
    searchCtrl.addListener(() => searchText.value = searchCtrl.text);
  }

  @override
  void dispose() {
    searchCtrl.removeListener(() => searchText.value = searchCtrl.text);
    searchCtrl.dispose();
    searchText.close();
    startDate.close();
    endDate.close();
    super.dispose();
  }

  // Helper for date header grouping
  String _header(DateTime d) {
    final now = DateTime.now();
    // Ensure we are comparing dates only (midnight of the day)
    final dateOnly = DateTime(d.year, d.month, d.day);

    if (dateOnly == DateTime(now.year, now.month, now.day)) return "Today";
    if (dateOnly == DateTime(now.year, now.month, now.day - 1)) {
      return "Yesterday";
    }
    return DateFormat('MMM dd, yyyy').format(d).toUpperCase();
  }

  // Helper to truncate a DateTime to midnight (00:00:00)
  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // Computed property to create a new Firestore stream whenever start/end dates change
  // Note: This getter must be called inside an Obx to ensure it re-evaluates when Rx variables change.
  Stream<QuerySnapshot> get _filteredStream {
    return FirestoreService.getTransactionsByDateRange(
      start: startDate.value != null
          ? DateTime(
              startDate.value!.year,
              startDate.value!.month,
              startDate.value!.day,
            ) // Ensure start is 00:00:00
          : null,
      end: endDate.value != null
          ? DateTime(
              endDate.value!.year,
              endDate.value!.month,
              endDate.value!.day,
              23,
              59,
              59,
            ) // Ensure end is 23:59:59
          : null,
    );
  }

  // Function to show the date picker and set the state
  Future<void> _selectDate(bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (startDate.value ?? DateTime.now())
          : (endDate.value ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      // Update reactive values, which will trigger the outer Obx()
      if (isStart) {
        startDate.value = DateTime(picked.year, picked.month, picked.day);
      } else {
        endDate.value = DateTime(
          picked.year,
          picked.month,
          picked.day,
          23,
          59,
          59,
        );
      }
      // Validation check
      if (startDate.value != null &&
          endDate.value != null &&
          startDate.value!.isAfter(endDate.value!)) {
        Get.snackbar(
          "Date Error",
          "Start date must be before or equal to the end date.",
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.withValues(alpha: 0.5),
          colorText: Colors.white,
        );
      }
    }
  }

  // Widget to display the date pickers
  Widget _buildDateFilter() {
    return Obx(
      () => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Expanded(child: _dateInput(true)),
            const SizedBox(width: 10),
            Expanded(child: _dateInput(false)),
            const SizedBox(width: 10),
            // Clear Button
            if (startDate.value != null || endDate.value != null)
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black54),
                onPressed: () {
                  // Reset to initial 30-day view
                  startDate.value = DateTime.now().subtract(
                    const Duration(days: 30),
                  );
                  endDate.value = DateTime.now();
                  searchText.value = '';
                  searchCtrl.clear();
                },
                tooltip: 'Reset Filters',
              ),
          ],
        ),
      ),
    );
  }

  // Individual date input button
  Widget _dateInput(bool isStart) {
    final DateTime? date = isStart ? startDate.value : endDate.value;
    final String label = isStart ? 'From (30 days ago)' : 'To (Today)';
    return InkWell(
      onTap: () => _selectDate(isStart),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F8FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: date != null
                ? Theme.of(context).colorScheme.secondary
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 18,
              color: date != null
                  ? Theme.of(context).colorScheme.secondary
                  : Colors.grey,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                date == null ? label : DateFormat('dd/MM/yy').format(date),
                style: TextStyle(
                  color: date != null ? Colors.black : Colors.grey,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- CSV Export Logic (Fully Mobile Implemented) ---
  void _exportToCsv() async {
    if (_currentDocuments.isEmpty) {
      Get.snackbar(
        'Export Failed',
        'No transactions to export in the current view.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }
    try {
      final headers = [
        'ID',
        'Date',
        'Type',
        'Amount',
        'Description',
        'Category',
      ];
      List<List<dynamic>> rows = [headers];
      // Generate CSV rows
      for (var doc in _currentDocuments) {
        final data = doc.data() as Map<String, dynamic>;
        final Timestamp ts = data['createdAt'] as Timestamp;
        // Ensure data retrieval is safe for categoryName
        final tags = List<String>.from(data['categoryName'] ?? []).join('; ');
        rows.add([
          doc.id,
          DateFormat('yyyy-MM-dd').format(ts.toDate()),
          data['type'],
          (data['amount'] as num).toStringAsFixed(2),
          data['description'] ?? '',
          tags,
        ]);
      }
      // Format as CSV text
      final csvContent = rows
          .map(
            (row) => row
                .map((e) => '"${e.toString().replaceAll('"', '""')}"')
                .join(','),
          )
          .join('\n');
      final filename =
          'ledger_export_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';

      // 1. Get the temporary directory path
      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/$filename';

      // 2. Write the CSV content to a file
      final file = File(path);
      await file.writeAsString(csvContent);

      // 3. Use share_plus to share the file
      // FIX 1: Explicitly set mimeType to text/csv to ensure correct file extension
      // FIX 2: Removed the redundant 'text' parameter to ensure the file content is prioritized
      final xFile = XFile(path, mimeType: 'text/csv');
      await Share.shareXFiles([xFile]);

      Get.snackbar(
        'Share Initiated',
        'Select an app to save or share your ledger backup.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.blueGrey,
        colorText: Colors.white,
      );
    } catch (e) {
      // In case of permission or file write error
      Get.snackbar(
        'Export Failed',
        'Could not export or share file. Error: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("History"),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_download, color: Color(0xFF00C805)),
            onPressed: _exportToCsv,
            tooltip: 'Backup (CSV) Current View',
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Column(
        children: [
          // 1. Search Box
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: "Search descriptions or categories...",
                prefixIcon: const Icon(Icons.search),
                fillColor: const Color(0xFFF5F8FA),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
          // 2. Date Filter Widgets
          _buildDateFilter(),

          // 3. Data Stream: Outer Obx listens to date changes and forces new StreamBuilder execution
          Expanded(
            child: Obx(
              () => StreamBuilder<QuerySnapshot>(
                stream: _filteredStream, // Accessing the getter within Obx()
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error loading data: ${snapshot.error}'),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    // Update current documents list to empty for CSV export safety
                    _currentDocuments = [];
                    return const Center(
                      child: Text(
                        "No transactions found in this range.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  // Store all documents fetched from DB for local search and export
                  _currentDocuments = snapshot.data!.docs;

                  // Inner Obx: Listens to search text changes for local filtering
                  return Obx(() {
                    // --- Local Text Search Filter (on the date-filtered data) ---
                    final filtered = _currentDocuments.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final query = searchText.value
                          .toLowerCase(); // Read reactive value
                      final desc = (data['description'] ?? '')
                          .toString()
                          .toLowerCase();
                      final tags = List<String>.from(
                        data['categoryName'] ?? [],
                      ).map((e) => e.toLowerCase());

                      return query.isEmpty ||
                          desc.contains(query) ||
                          tags.any((t) => t.contains(query));
                    }).toList();

                    if (filtered.isEmpty) {
                      return const Center(
                        child: Text(
                          "No matches found for search query.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    // // Grouping by Date Header
                    // Map<String, List<QueryDocumentSnapshot>> grouped = {};
                    // for (var doc in filtered) {
                    //   final ts =
                    //       (doc.data() as Map<String, dynamic>)['createdAt']
                    //           as Timestamp?;
                    //   if (ts == null) continue;
                    //   grouped
                    //       .putIfAbsent(_header(ts.toDate()), () => [])
                    //       .add(doc);
                    // }

                    // // Sort groups by date descending
                    // final sortedKeys = grouped.keys.toList()
                    //   ..sort((a, b) => b.compareTo(a));

                    // ==========================================================
                    // FIX: Grouping by Date (DateTime) instead of formatted string
                    // ==========================================================
                    // Map key is DateTime (midnight), not String
                    Map<DateTime, List<QueryDocumentSnapshot>> grouped = {};
                    for (var doc in filtered) {
                      final ts =
                          (doc.data() as Map<String, dynamic>)['createdAt']
                              as Timestamp?;
                      if (ts == null) continue;

                      // Use the raw date object (truncated to day) as the key
                      final dateKey = _dateOnly(ts.toDate());

                      grouped.putIfAbsent(dateKey, () => []).add(doc);
                    }

                    // FIX: Sort groups by raw DateTime key (descending)
                    // The sorting is now mathematical/temporal, not alphabetical string comparison.
                    final sortedKeys = grouped.keys.toList()
                      ..sort((a, b) => b.compareTo(a));

                    return ListView.builder(
                      padding: const EdgeInsets.only(top: 10),
                      itemCount: sortedKeys.length,
                      itemBuilder: (context, index) {
                        // String key = sortedKeys[index]; //old code
                        // The key is now a DateTime object
                        DateTime keyDate = sortedKeys[index];
                        // Apply the human-readable header formatting here
                        String keyHeader = _header(keyDate);
                        List<QueryDocumentSnapshot> txns = grouped[keyDate]!;
                        //List<QueryDocumentSnapshot> txns = grouped[key]!; //old code
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              child: Text(
                                keyHeader, // Display the sorted human-readable header
                                //key, //old code
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            ...txns.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final isCredit = data['type'] == 'Credit';
                              final tags = List<String>.from(
                                data['categoryName'] ?? [],
                              );
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 0,
                                ),
                                onTap: () => Get.to(
                                  () => TransactionDetailPage(
                                    docId: doc.id,
                                    data: data,
                                  ),
                                ),
                                title: Text(
                                  data['description'] ?? 'N/A',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                                subtitle: Text(
                                  tags.join(', '),
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                  ),
                                ),
                                trailing: Text(
                                  "${isCredit ? '+' : '-'} ${tc.formatCurrency((data['amount'] as num).toDouble())}",
                                  style: TextStyle(
                                    color: isCredit
                                        ? const Color(0xFF00C805)
                                        : Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    );
                  }); // End of inner Obx (for search text)
                },
              ),
            ), // End of outer Obx (for date range)
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const AddTransactionPage()),
        backgroundColor: Colors.black,
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Transaction'),
      ),
    );
  }
}
