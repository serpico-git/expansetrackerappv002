import 'package:expansetrackerv002/pages/widgets/app_wrapper.dart';
import 'package:expansetrackerv002/services/connectivity_service.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../services/firestore_services.dart';
import '../widgets/custom_widgets.dart'; // Import Custom Widgets for consistent styling

class NoteDetailsPage extends StatefulWidget {
  const NoteDetailsPage({super.key});

  @override
  State<NoteDetailsPage> createState() => _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  // State variables for managing existing note data
  String? _noteId;
  bool _isEditing = false;
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      // Converted to use Get.arguments
      final arguments = Get.arguments as Map<String, dynamic>?;

      if (arguments != null && arguments.containsKey('noteId')) {
        // Existing note: Populate controllers and set editing flag
        _noteId = arguments['noteId'] as String;
        _titleController.text = arguments['title'] as String? ?? '';
        _descriptionController.text = arguments['description'] as String? ?? '';
        _isEditing = true;
      } else {
        // New note
        _isEditing = false;
      }
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // Custom Snackbar function for consistent UI feedback
  void _showFeedback(String message, {bool isError = false}) {
    Get.snackbar(
      isError ? "Error" : "Success",
      message,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(20),
      backgroundColor: isError
          ? Colors.red.withValues(alpha: 0.5)
          : Colors.black.withValues(alpha: 0.5),

      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) {
      _showFeedback("Please fill in both title and content.", isError: true);
      return;
    }

    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();

    try {
      // 1. Check connectivity status (V1 Logic)
      final isConnected = await ConnectivityService().isOnline();

      // 2. Determine the operation and initiate the service call
      Future<void> future;
      String successMessage;
      String offlineMessage;

      if (_isEditing && _noteId != null) {
        future = FirestoreService.updateNote(
          noteId: _noteId!,
          title: title,
          description: description,
        );
        successMessage = 'Note updated successfully!';
        offlineMessage = 'Note update queued for synchronization.';
      } else {
        future = FirestoreService.addNote(
          title: title,
          description: description,
        );
        successMessage = 'Note added successfully!';
        offlineMessage = 'New note queued for synchronization.';
      }

      // 3. Conditional Navigation Back (V1 Logic)
      if (!isConnected) {
        // Offline: Assume local queue write succeeded and pop immediately
        if (mounted) {
          _showFeedback(offlineMessage);
          //Get.back(); // Converted to Get.back()
          Get.off(() => AppWrapper(initialIndex: 2));
        }
      } else {
        // Online: Await the service call for server confirmation
        await future;
        if (mounted) {
          _showFeedback(successMessage);
          // Get.back(); // Converted to Get.back()
          Get.off(() => AppWrapper(initialIndex: 2));
        }
      }
    } catch (e) {
      if (mounted) {
        _showFeedback('Failed to save note: $e', isError: true);
      }
    }
  }

  Future<void> _deleteNote() async {
    if (!_isEditing || _noteId == null) return;

    // Converted to GetX dialog
    Get.defaultDialog(
      title: 'Confirm Deletion',
      middleText: 'Are you sure you want to delete this note?',
      textConfirm: 'Delete',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back(); // Close dialog

        try {
          // 1. Check connectivity status (V1 Logic)
          final isConnected = await ConnectivityService().isOnline();

          // 2. Initiate the delete operation
          final future = FirestoreService.deleteNote(noteId: _noteId!);

          // 3. Conditional Navigation Back (V1 Logic)
          if (!isConnected) {
            // Offline: Assume local queue delete succeeded and pop immediately
            _showFeedback('Note deletion queued.');
            // Get.back(); // Return to list page
            Get.off(() => AppWrapper(initialIndex: 2));
          } else {
            // Online: Await the service call for server confirmation
            await future;
            _showFeedback('Note deleted.');
            // Get.back(); // Return to list page
            Get.off(() => AppWrapper(initialIndex: 2));
          }
        } catch (e) {
          _showFeedback('Failed to delete note: $e', isError: true);
        }
      },
      onCancel: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Note' : 'New Note'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deleteNote,
              tooltip: 'Delete Note',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title Field (Using CustomTextField style)
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  // Uses theme defined in main.dart
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description Field (Using CustomTextField style)
              TextFormField(
                controller: _descriptionController,
                maxLines: 15,
                minLines: 10,
                decoration: InputDecoration(
                  labelText: 'Description / Content',
                  alignLabelWithHint: true,
                  // Uses theme defined in main.dart
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Note content cannot be empty.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),

              // Save Button (Using CustomButton style)
              CustomButton(
                onPressed: _saveNote,
                text: _isEditing ? 'Update Note' : 'Save Note',
              ),
              SizedBox(height: 10),
              CustomButton(
                onPressed: () {
                  Get.off(() => AppWrapper(initialIndex: 2));
                },
                text: 'Back',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
