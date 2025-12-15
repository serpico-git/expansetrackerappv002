import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/transaction_controller.dart';
import '../../services/firestore_services.dart';

class ManageCategoriesPage extends StatelessWidget {
  final TextEditingController _tagController = TextEditingController();
  // Using Get.find() is preferred for services/controllers in GetX
  final FirestoreService _fs = Get.find<FirestoreService>();
  final TransactionController tc = Get.find<TransactionController>();

  ManageCategoriesPage({super.key});

  void _addTag() {
    if (_tagController.text.isNotEmpty) {
      FocusManager.instance.primaryFocus?.unfocus();
      String tag = _tagController.text.trim();

      // Check against the comprehensive map to prevent duplicates
      if (tc.categories.keys.contains(tag)) {
        Get.snackbar(
          "Error",
          "$tag already exists!",
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      // Use the controller's dedicated method which calls FirestoreService.updateTag
      tc.updateCategoryStatus(tag, true);
      _tagController.clear();
      Get.snackbar("Success", "$tag added!", snackPosition: SnackPosition.TOP);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Categories"),
      ), // Keeping the title consistent
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    decoration: InputDecoration(
                      hintText: "New Category (e.g. Food, Salary)",
                      fillColor: const Color(0xFFF5F8FA),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FloatingActionButton(
                  onPressed: _addTag,
                  backgroundColor: Colors.black,
                  elevation: 0,
                  mini: true,
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              // The availableTags list is already derived from the stream
              // and sorted in the TransactionController. This view is offline-first.
              if (tc.availableTags.isEmpty) {
                return const Center(child: Text("No categories yet."));
              }

              // We use availableTags here because we only want to show *enabled* tags
              return ListView.separated(
                itemCount: tc.availableTags.length,
                separatorBuilder: (c, i) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final tag = tc.availableTags[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    title: Text(
                      tag,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Colors.red,
                      ),
                      // Set status to false to disable/remove the tag
                      // onPressed: () => tc.updateCategoryStatus(tag, false),
                      onPressed: () {
                        tc.updateCategoryStatus(tag, false);
                        Get.snackbar(
                          "Success",
                          "$tag Deleted!",
                          snackPosition: SnackPosition.TOP,
                        );
                      },
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
