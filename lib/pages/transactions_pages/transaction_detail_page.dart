import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expansetrackerv002/pages/widgets/app_wrapper.dart';
import 'package:expansetrackerv002/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/transaction_controller.dart';

import '../widgets/custom_widgets.dart';

class TransactionDetailPage extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const TransactionDetailPage({
    super.key,
    required this.docId,
    required this.data,
  });

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  final TransactionController tc = Get.find<TransactionController>();
  late TextEditingController amountCtrl;
  late TextEditingController descCtrl;
  late String type;
  late List<String> selectedTags;

  @override
  void initState() {
    super.initState();
    amountCtrl = TextEditingController(text: widget.data['amount'].toString());
    descCtrl = TextEditingController(text: widget.data['description']);
    type = widget.data['type'];
    selectedTags = List<String>.from(widget.data['categoryName'] ?? []);
  }

  // V1 Offline Logic
  void _update() async {
    try {
      final isConnected = await ConnectivityService().isOnline();
      final future = tc.saveTransaction(
        docId: widget.docId,
        amount: double.parse(amountCtrl.text),
        type: type,
        description: descCtrl.text,
        tags: selectedTags,
        createdAt: widget.data['createdAt'],
      );

      if (!isConnected) {
        if (mounted) {
          // Get.back();
          Get.offAll(() => AppWrapper(initialIndex: 1));
          Get.snackbar("Queued", "Updating...");
        }
      } else {
        await future;
        if (mounted) {
          // Get.back();
          Get.offAll(() => AppWrapper(initialIndex: 1));
          Get.snackbar("Success", "Updated.");
        }
      }
    } catch (e) {
      Get.snackbar("Error", "$e");
    }
  }

  void _delete() {
    Get.defaultDialog(
      title: "Delete",
      middleText: "Remove this transaction?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      buttonColor: Colors.black,
      confirmTextColor: Colors.white,
      cancelTextColor: Colors.black,
      onConfirm: () async {
        // Get.back();
        Get.offAll(() => AppWrapper(initialIndex: 1));
        try {
          final isConnected = await ConnectivityService().isOnline();
          final future = tc.deleteTransaction(widget.docId);
          if (!isConnected) {
            // Get.back();
            Get.offAll(() => AppWrapper(initialIndex: 1));
            Get.snackbar("Queued", "Deleting...");
          } else {
            await future;
            // Get.back();
            Get.offAll(() => AppWrapper(initialIndex: 1));
            Get.snackbar("Success", "Deleted.");
          }
        } catch (e) {
          Get.snackbar("Error", "$e");
        }
      },
    );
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

  // Helper to format timestamps
  String _formatTimestamp(Timestamp? ts) {
    if (ts == null) return 'N/A';
    return DateFormat('MMM dd, yyyy - hh:mm a').format(ts.toDate());
  }

  // Helper widget to display details (reusing list tile aesthetic)
  Widget _buildDetailRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: color ?? Colors.black87,
            ),
          ),
          const Divider(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Retrieve Timestamps (assuming the keys are 'createdAt' and 'updatedAt')
    final createdAt = widget.data['createdAt'] as Timestamp?;
    final updatedAt = widget.data['updatedAt'] as Timestamp?;

    return Scaffold(
      appBar: AppBar(title: const Text("Edit")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                _toggleBtn("Debit", "Debit", const Color(0xFFFF5000)),
                const SizedBox(width: 15),
                _toggleBtn("Credit", "Credit", const Color(0xFF00C805)),
              ],
            ),
            const SizedBox(height: 30),
            CustomTextField(
              controller: amountCtrl,
              label: "Amount",
              icon: Icons.currency_rupee,
            ),
            CustomTextField(
              controller: descCtrl,
              label: "Description",
              icon: Icons.short_text,
              maxLines: 4,
            ),
            const SizedBox(height: 10),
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
            // --- New Audit Fields (Created At & Updated At) ---
            _buildDetailRow(
              'Created At',
              _formatTimestamp(createdAt),
              color: Colors.grey.shade600,
            ),
            _buildDetailRow(
              'Last Updated At',
              _formatTimestamp(updatedAt),
              color: Colors.grey.shade600,
            ),

            // --------------------------------------------------
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: CustomButton(text: "Update", onPressed: _update),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: CustomButton(
                    text: "Delete",
                    onPressed: _delete,
                    color: Colors.red,
                    textColor: Colors.white,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),
            CustomButton(text: "Back", onPressed: () => Get.back()),
          ],
        ),
      ),
    );
  }
}
