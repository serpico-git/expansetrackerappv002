import 'package:expansetrackerv002/pages/transactions_pages/manage_category_page.dart';
import 'package:expansetrackerv002/pages/transactions_pages/transaction_history_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/transaction_controller.dart';

class DashboardPage extends StatelessWidget {
  final TransactionController tc = Get.find<TransactionController>();

  DashboardPage({super.key});

  void _viewCategoryHistory(String categoryName) {
    Get.to(() => TransactionHistoryPage(initialSearch: categoryName));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Dashboard")),
      body: Obx(() {
        // Prepare list of categories to display (only enabled ones)
        final enabledCategories = tc.availableTags;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Total Balance/Summary (Reactive) ---
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Total Balance",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    tc.formatCurrency(tc.netWorth.value),
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Category Balances",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "(${enabledCategories.length} Active)",
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // --- Category List View with Balances (Offline-First) ---
              if (enabledCategories.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: Text("No active categories found."),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: enabledCategories.length,
                  itemBuilder: (context, index) {
                    final categoryName = enabledCategories[index];
                    // Fetch the calculated balance for this category
                    final balance = tc.entityBalances[categoryName] ?? 0.0;

                    return _CategoryListTile(
                      categoryName: categoryName,
                      balance: balance,
                      onTap: () => _viewCategoryHistory(categoryName),
                    );
                  },
                ),

              const SizedBox(height: 25),
              // --- Placeholder for Recent Transactions List ---
            ],
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        //onPressed: () => Get.to(() => const AddTransactionPage()),
        onPressed: () => Get.to(() => ManageCategoriesPage()),
        backgroundColor: Colors.black,
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Category'),
      ),
    );
  }
}

class _CategoryListTile extends StatelessWidget {
  final TransactionController tc = Get.find<TransactionController>();
  final String categoryName;
  final double balance;
  final VoidCallback onTap;

  _CategoryListTile({
    required this.categoryName,
    required this.balance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Determine color based on balance (negative = red, positive/zero = primary)
    final Color balanceColor = balance < 0
        ? Theme.of(context).primaryColor
        : Colors.green;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.category, color: Theme.of(context).primaryColor),
      title: Text(
        categoryName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: Text(
        tc.formatCurrency(balance),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: balanceColor,
        ),
      ),
      onTap: onTap,
    );
  }
}
