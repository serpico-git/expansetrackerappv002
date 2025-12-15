import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class FirestoreService extends GetxService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static String? _appId; // Holds the CANVAS_APP_ID
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // Static method to initialize the required App ID (MUST be called from main.dart)
  static void initialize(String appId) {
    _appId = appId;
  }

  // Helper to ensure all private user collections follow the Canvas environment path
  // Path: /artifacts/{appId}/users/{userId}
  static DocumentReference get _userArtifactsRoot {
    if (_appId == null) {
      // Throw if not initialized, preventing accidental writes to wrong location
      throw Exception(
        "App ID must be initialized via FirestoreService.initialize(appId).",
      );
    }
    if (_uid == null) {
      throw Exception("User not logged in or UID is missing.");
    }
    // Correct Canvas private user path, updated to use the 'userv2' collection structure:
    // Path: /artifacts/{appId}/userv2/{userId}
    // This is the correct base path for all user-specific data.
    return _db
        .collection('artifacts')
        .doc(_appId)
        .collection('userv2')
        .doc(_uid!);
  }

  // NEW: Optimized stream for history page, fetches only data within the date range.
  static Stream<QuerySnapshot> getTransactionsByDateRange({
    DateTime? start,
    DateTime? end,
  }) {
    if (_uid == null) return const Stream.empty();

    // Start with the base transactions collection reference, ordered by time.
    Query query = _transactionsCollection.orderBy(
      'createdAt',
      descending: true,
    );

    // Apply start date filter (isGreaterThanOrEqualTo)
    if (start != null) {
      query = query.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start),
      );
    }

    // Apply end date filter (isLessThanOrEqualTo)
    if (end != null) {
      query = query.where(
        'createdAt',
        isLessThanOrEqualTo: Timestamp.fromDate(end),
      );
    }

    return query.snapshots();
  }

  // --- EXPENSE/TRANSACTION MANAGEMENT ---
  // All collections now use the correct path: _userArtifactsRoot.collection('...')
  static CollectionReference get _transactionsCollection =>
      _userArtifactsRoot.collection('transactions');
  static DocumentReference get _tagsDoc => _userArtifactsRoot
      .collection('categories')
      .doc('tags'); // Renamed to categories

  Stream<QuerySnapshot> getTransactionsStream() {
    if (_uid == null) return const Stream.empty();
    return _transactionsCollection
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> addTransaction(Map<String, dynamic> data) async {
    if (_uid == null) throw Exception("User not logged in.");
    await _transactionsCollection.add(data);
  }

  Future<void> updateTransaction(
    String docId,
    Map<String, dynamic> data,
  ) async {
    if (_uid == null) throw Exception("User not logged in.");
    await _transactionsCollection.doc(docId).update(data);
  }

  Future<void> deleteTransaction(String docId) async {
    if (_uid == null) throw Exception("User not logged in.");
    await _transactionsCollection.doc(docId).delete();
  }

  // ------------------------------------
  // --- Caategory MANAGEMENT (NEW BLOCK) ---
  // ------------------------------------

  Stream<DocumentSnapshot> getTagsStream() {
    if (_uid == null) return const Stream.empty();
    return _tagsDoc.snapshots();
  }

  // Future<void> updateTag(String tag, bool value) async {
  //   if (_uid == null) throw Exception("User not logged in.");
  //   await _tagsDoc.set({tag: value}, SetOptions(merge: true));
  // }
  // Function to create, update, or DELETE a tag/category.
  // CRITICAL CHANGE: Uses FieldValue.delete() for hard deletion.
  Future<void> updateTag(String tag, bool value) async {
    if (_uid == null) throw Exception("User not logged in.");

    if (value) {
      // Add or enable the tag (Set to true)
      // Uses merge: true to avoid overwriting the entire document.
      await _tagsDoc.set({tag: true}, SetOptions(merge: true));
    } else {
      // HARD DELETE: Remove the tag field completely from the document
      // This solves the problem of "category already exists" upon re-adding.
      final deleteData = <String, dynamic>{tag: FieldValue.delete()};
      await _tagsDoc.set(deleteData, SetOptions(merge: true));
    }
  }

  // ------------------------------------
  // --- NOTES MANAGEMENT (NEW BLOCK) ---
  // ------------------------------------

  static CollectionReference get _notesCollection =>
      _userArtifactsRoot.collection('notes');

  static Stream<QuerySnapshot> getNotesStream() {
    if (_uid == null) return const Stream.empty();
    // Using 'createdAt' (or 'create_at') as per the schema in addNote
    return _notesCollection.orderBy('create_at', descending: true).snapshots();
  }

  static Future<void> addNote({
    required String title,
    required String description,
  }) async {
    if (_uid == null) throw Exception("User not logged in.");
    // Firestore's local cache works better with a local Timestamp on creation (as fixed for transactions)
    await _notesCollection.add({
      'title': title,
      'description': description,
      'create_at':
          Timestamp.now(), // Use Timestamp.now() for immediate local visibility
    });
  }

  static Future<void> updateNote({
    required String noteId,
    required String title,
    required String description,
  }) async {
    if (_uid == null) throw Exception("User not logged in.");
    await _notesCollection.doc(noteId).update({
      'title': title,
      'description': description,
    });
  }

  static Future<void> deleteNote({required String noteId}) async {
    if (_uid == null) throw Exception("User not logged in.");
    await _notesCollection.doc(noteId).delete();
  }
}
