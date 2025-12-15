import 'package:expansetrackerv002/pages/widgets/app_wrapper.dart';
import 'package:expansetrackerv002/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/transaction_controller.dart';

import '../widgets/custom_widgets.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final TransactionController tc = Get.find<TransactionController>();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descController = TextEditingController();

  String type = 'Debit';
  List<String> selectedTags = [];

  // V1 LOGIC: Check connectivity -> Initiate -> Navigate
  void _save() async {
    if (amountController.text.isEmpty || selectedTags.isEmpty) {
      Get.snackbar(
        "Required",
        "Enter amount & select tags",
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(20),
        // backgroundColor: Colors.black.withOpacity(0.8),
        backgroundColor: Colors.black.withValues(alpha: 0.3),
        colorText: Colors.white,
      );
      return;
    }

    try {
      final isConnected = await ConnectivityService().isOnline();

      final future = tc.saveTransaction(
        amount: double.parse(amountController.text),
        type: type,
        description: descController.text.isEmpty ? type : descController.text,
        tags: selectedTags,
      );

      // Offline? Don't wait.
      if (!isConnected) {
        if (mounted) {
          Get.back();
          Get.snackbar(
            "Saved",
            "Syncing...",
            snackPosition: SnackPosition.TOP,
            margin: const EdgeInsets.all(20),
          );
        }
      }
      // Online? Wait.
      else {
        await future;
        if (mounted) {
          Get.back();
          Get.snackbar(
            "Success",
            "Saved.",
            snackPosition: SnackPosition.TOP,
            margin: const EdgeInsets.all(20),
          );
        }
      }
    } catch (e) {
      Get.snackbar("Error", "$e");
    }
  }

  void _showTags() {
    FocusScope.of(context).unfocus();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // drag handle
                Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),

                const Text(
                  "Select Accounts",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: Obx(
                    () => tc.availableTags.isEmpty
                        ? const Center(
                            child: Text(
                              "There is no data to show",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black54,
                              ),
                            ),
                          )
                        : DraggableScrollableSheet(
                            initialChildSize: 0.6,
                            minChildSize: 0.4,
                            maxChildSize: 0.9,
                            expand: false,
                            builder: (_, scrollController) {
                              return ListView.builder(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                controller: scrollController,
                                itemCount: tc.availableTags.length,
                                itemBuilder: (_, index) {
                                  final tag = tc.availableTags[index];
                                  final isSelected = selectedTags.contains(tag);

                                  return CheckboxListTile(
                                    title: Text(
                                      tag,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    value: isSelected,
                                    activeColor: Colors.black,
                                    checkboxShape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (value) {
                                      setModalState(() {
                                        if (value == true) {
                                          selectedTags.add(tag);
                                        } else {
                                          selectedTags.remove(tag);
                                        }
                                      });
                                    },
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ),

                CustomButton(text: 'Back', onPressed: () => Get.back()),
              ],
            );
          },
        ),
      ),
      isScrollControlled: true,
    );
  }

  // Minimalist Tab Toggle
  Widget _toggleBtn(String label, String val, Color activeColor) {
    bool isSel = type == val;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => type = val),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            // color: isSel ? activeColor.withOpacity(0.1) : Colors.transparent,
            color: isSel
                ? activeColor.withValues(alpha: 0.5)
                : Colors.transparent,

            border: isSel
                ? Border.all(color: activeColor, width: 1.5)
                : Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSel ? activeColor : Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Transaction")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                // Robinhood Red / Green
                _toggleBtn("Debit", "Debit", const Color(0xFFFF5000)),
                const SizedBox(width: 15),
                _toggleBtn("Credit", "Credit", const Color(0xFF00C805)),
              ],
            ),
            const SizedBox(height: 30),
            CustomTextField(
              controller: amountController,
              label: "Amount",
              icon: Icons.currency_rupee,
            ),
            CustomTextField(
              controller: descController,
              label: "Description",
              icon: Icons.short_text,
              maxLines: 4,
            ),
            const SizedBox(height: 10),

            // Minimalist Tag Selector
            GestureDetector(
              onTap: _showTags,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 18,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F8FA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      selectedTags.isEmpty
                          ? "Select Accounts"
                          : selectedTags.join(", "),
                      style: TextStyle(
                        color: selectedTags.isEmpty
                            ? Colors.grey
                            : Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            CustomButton(text: "Review & Save", onPressed: _save),
            const SizedBox(height: 20),
            CustomButton(
              text: "Back",
              onPressed: () => Get.offAll(() => AppWrapper(initialIndex: 1)),
            ),
          ],
        ),
      ),
    );
  }
}
