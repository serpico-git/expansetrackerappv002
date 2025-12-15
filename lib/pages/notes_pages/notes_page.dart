import 'package:expansetrackerv002/pages/notes_pages/note_details_page.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_services.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          // Button to create a new note
          IconButton(
            icon: const Icon(Icons.add_box_outlined), // Minimalist icon
            onPressed: () {
              // Converted to GetX routing
              Get.off(NoteDetailsPage());
              // Get.toNamed('/note_details', arguments: null);
            },
            tooltip: 'Add New Note',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Use FirestoreService directly as its methods are static
        stream: FirestoreService.getNotesStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.black),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading notes: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: Text(
                  'No notes found.\nTap the + button to create your first note.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }
          final notes = snapshot.data!.docs;
          return ListView.builder(
            itemCount: notes.length,
            padding: const EdgeInsets.only(bottom: 20.0, top: 10),
            itemBuilder: (context, index) {
              final doc = notes[index];
              final data = doc.data()! as Map<String, dynamic>;
              final noteId = doc.id;

              final title = (data['title'] as String?) ?? 'Untitled Note';
              final description =
                  (data['description'] as String?) ?? 'No content.';
              // Use safe read for Timestamp
              final timestamp = data['create_at'] is Timestamp
                  ? data['create_at'] as Timestamp
                  : null;
              final dateString = timestamp != null
                  ? DateFormat(
                      'MMM d, yyyy HH:mm',
                    ).format(timestamp.toDate().toLocal())
                  : 'N/A';

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.grey[200]!,
                    width: 1,
                  ), // Minimalist border
                ),
                child: ListTile(
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Last Edited: $dateString',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.black,
                  ),
                  onTap: () {
                    // Converted to GetX routing
                    Get.off(
                      NoteDetailsPage(),
                      arguments: {
                        'noteId': noteId,
                        'title': title,
                        'description': description,
                      },
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
