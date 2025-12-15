import 'package:expansetrackerv002/services/auth_services.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  // Helper method to show a SnackBar notification
  void _showSnackBar(
    BuildContext context,
    String message, {
    Color color = Colors.red,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Handles the logout process
  void _handleLogout(BuildContext context) async {
    try {
      // Assuming AuthService.signOut will redirect the app
      // (or the parent widget listens for auth state changes)
      await AuthService.signOut();

      // If the sign-out did not trigger an automatic navigation,
      // you could optionally navigate to a login screen here.
      // e.g., Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      _showSnackBar(
        context,
        'Logout failed. Please try again.',
        color: Colors.orange,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the current user data
    final User? user = FirebaseAuth.instance.currentUser;

    // Check if the user object is null (shouldn't happen if they are logged in)
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: Center(child: const Text('User not logged in.')),
      );
    }

    // Determine profile data, using fallback values for clarity
    final String userName = user.displayName ?? 'Unnamed User';
    final String userEmail = user.email ?? 'No Email Available';
    final String userPhotoUrl = user.photoURL ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // --- 1. Profile Avatar ---
            _buildProfileAvatar(context, userName, userPhotoUrl),

            const SizedBox(height: 30),

            // --- 2. Profile Details Card ---
            _buildProfileDetailsCard(
              context,
              userName,
              userEmail,
              userPhotoUrl,
            ),

            const SizedBox(height: 40),

            // --- 3. Logout Button ---
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () => _handleLogout(context),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  // Use the error color scheme for a clear, destructive action
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget to display the profile picture and name
  Widget _buildProfileAvatar(
    BuildContext context,
    String userName,
    String userPhotoUrl,
  ) {
    return Column(
      children: [
        CircleAvatar(
          radius: 60,
          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
          // Use the NetworkImage if a photo URL is available
          backgroundImage: userPhotoUrl.isNotEmpty
              ? NetworkImage(userPhotoUrl)
              : null,
          child: userPhotoUrl.isEmpty
              ? Icon(
                  Icons.person,
                  size: 60,
                  color: Theme.of(context).primaryColor,
                )
              : null,
        ),
        const SizedBox(height: 10),
        Text(
          'Hello $userName',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // Widget to display detailed user information in a clean card
  Widget _buildProfileDetailsCard(
    BuildContext context,
    String userName,
    String userEmail,
    String userPhotoUrl,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          children: [
            _buildDetailTile(
              context,
              Icons.person_outline,
              'Username',
              userName,
            ),
            const Divider(height: 1, indent: 20, endIndent: 20),
            _buildDetailTile(context, Icons.email_outlined, 'Email', userEmail),
            // if (userPhotoUrl.isNotEmpty) ...[
            //   const Divider(height: 1, indent: 20, endIndent: 20),
            //   // Display the raw Photo URL as requested
            //   _buildDetailTile(
            //     context,
            //     Icons.photo_camera_outlined,
            //     'Image URL',
            //     userPhotoUrl,
            //     isUrl: true,
            //   ),
            // ],
          ],
        ),
      ),
    );
  }

  // Custom ListTile for details
  Widget _buildDetailTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle, {
    bool isUrl = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey.shade600,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: SelectableText(
        // Use SelectableText for easy copying of long URLs
        subtitle,
        style: TextStyle(
          fontSize: isUrl ? 12 : 16,
          fontWeight: FontWeight.w600,
          color: isUrl ? Colors.blue.shade700 : Colors.black87,
        ),
        maxLines: isUrl ? 2 : 1,
        // Removed unsupported 'overflow' parameter for SelectableText
      ),
    );
  }
}
