# expansetrackerv002


# This is a v2 of expanse/ledger tracker app
1. newly added feature is multiple categories to a single transaction.
2. Search box and date filter for Transaction history page.
3. Morden minimalist UI.  
4. csv back-up feature.
5. This app uses a seperate firestore collection keeping v1 collection safe and untouched.

# Future enhancement
1. App is bugging too much, while account switching and categories addition >> i need to clear cache and app data , then it worked
2. Filter by tag is incorrect. It's actually filter by search box which filters description and make the result list corrupt.
3. Onces i delete any thing , its not a soft delete or undo experience.
4. delete category doesn't have a  alert box.

# How Offline-First Sync Works in Our App
The process is managed by three distinct layers:

1. Flutter UI (Widgets/ListView.builder)
2. GetX/TransactionController (Rx Variables)
3. Firebase Firestore SDK (Offline Cache & Sync)

Here is the step-by-step clarification:

## The Offline Write (User performs an action)
User Action: You tap "Add Transaction" or "Delete Category."
Controller Action: The TransactionController calls a method on FirestoreService (e.g., _fs.addTransaction(data)).
SDK Cache: The Firebase Firestore SDK immediately writes this data to the local, persistent cache on your device.
UI Update (The Key Moment): Because your UI elements (like TransactionHistoryPage and the DashboardPage) are powered by StreamBuilder listening to the Firestore queries (_fs.tagsStream or _filteredStream), and the SDK immediately updates the local cache, the local stream emits a new snapshot containing the changes.

Reactivity: The StreamBuilder receives the new snapshot, rebuilds the ListView.builder, and your screen updates instantly with the new item, even without internet.

## The Online Sync (Internet returns)
Connectivity Service: The ConnectivityService detects the internet connection is restored (the transition from false to true).
Snackbar: Our updated AppWrapper shows the "Syncing cached data" snackbar.
SDK Sync: The Firebase Firestore SDK automatically compares the local pending writes (the actions you took offline) with the server state and begins pushing those changes up to the cloud. This happens completely in the background.
Server Acknowledgment: Once the server accepts the change, the Firestore SDK marks the local document as "synced." Since the data on the client hasn't actually changed (it was written locally in step 1), the streams usually do not need to fire another update unless there was a conflict resolved by the server.

# Conclusion
Your understanding is precisely right: Offline data updates the Rx variables (or rather, the Firestore Streams that bind to the Rx variables) and hence the ListView.builder gets updated instantly.

The critical component enabling this is the Firebase Firestore SDK's local persistence and caching mechanism, which ensures that any local change is immediately reflected in the local data streams, providing that smooth, instantaneous, offline user experience.
