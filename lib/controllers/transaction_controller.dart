import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../services/firestore_services.dart';

class TransactionController extends GetxController {
  final FirestoreService _fs = FirestoreService();

  // --- Core Reactive State ---
  final RxList<QueryDocumentSnapshot> allTransactionsStream =
      <QueryDocumentSnapshot>[].obs;
  final RxDouble netWorth = 0.0.obs;
  final RxMap<String, double> entityBalances = <String, double>{}.obs;

  // --- OFFLINE-FIRST CATEGORY MANAGEMENT ---
  // 1. Map for comprehensive state (used by Settings/Dashboard for status checks)
  final RxMap<String, bool> categories = <String, bool>{}.obs;

  // 2. List for compatibility (used by Add/Detail transaction pages for simple selection)
  final RxList<String> availableTags = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    _bindStreams();
  }

  void _bindStreams() {
    // 1. Transaction Stream
    _fs.getTransactionsStream().listen((snapshot) {
      allTransactionsStream.value = snapshot.docs;
      _recalculate(snapshot.docs);
    });

    // 2. Category/Tag Stream (Offline-First)
    _fs.getTagsStream().listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        // Update the central map state
        categories.clear();
        final data = snapshot.data() as Map<String, dynamic>;
        data.forEach((key, value) {
          if (key != 'isDefault') {
            categories[key] = value as bool;
          }
        });

        // Update the list (for compatibility) by filtering for enabled tags only
        availableTags.value =
            categories.keys.where((key) => categories[key] == true).toList()
              ..sort();
      } else {
        categories.clear();
        availableTags.clear();
      }
    });
  }

  void _recalculate(List<QueryDocumentSnapshot> docs) {
    double tempNet = 0.0;
    Map<String, double> tempBalances = {};
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
      final type = data['type'] ?? 'Debit';
      final tags = List<String>.from(data['categoryName'] ?? []);
      final multiplier = (type == 'Credit' ? 1 : -1);

      tempNet += amount * multiplier;

      for (String tag in tags) {
        tempBalances.update(
          tag,
          (val) => val + (amount * multiplier),
          ifAbsent: () => amount * multiplier,
        );
      }
    }
    netWorth.value = tempNet;
    entityBalances.value = tempBalances;
  }

  // --- Category Management Method ---
  Future<void> updateCategoryStatus(String tag, bool isEnabled) async {
    await _fs.updateTag(tag, isEnabled);
  }

  // --- Utility Methods ---
  String formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(amount);
  }

  // --- CRUD (Pure Futures - No UI Logic) ---
  Future<void> saveTransaction({
    required double amount,
    required String type,
    required String description,
    required List<String> tags,
    String? docId,
    Timestamp? createdAt,
  }) async {
    final data = {
      'amount': amount,
      'type': type,
      'description': description,
      'categoryName': tags,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (docId == null) {
      data['createdAt'] = Timestamp.now();
      await _fs.addTransaction(data);
    } else {
      if (createdAt != null) data['createdAt'] = createdAt;
      await _fs.updateTransaction(docId, data);
    }
  }

  Future<void> deleteTransaction(String docId) async {
    await _fs.deleteTransaction(docId);
  }
}
