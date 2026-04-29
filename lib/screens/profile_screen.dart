import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../routes/app_routes.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? user = FirebaseAuth.instance.currentUser;
  bool isLoading = false;
  String avatarBase64 = "";

  @override
  void initState() {
    super.initState();
    fetchAvatar();
  }

  // 🔥 FETCH AVATAR
  Future<void> fetchAvatar() async {
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();

    if (doc.exists && doc.data() != null) {
      setState(() {
        avatarBase64 = doc['avatarBase64'] ?? "";
      });
    }
  }

  // 📷 PICK IMAGE
  Future<void> pickImage() async {
    try {
      final picker = ImagePicker();

      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );

      if (pickedFile == null) return;

      setState(() => isLoading = true);

      File file = File(pickedFile.path);
      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .update({
        'avatarBase64': base64String,
      });

      setState(() {
        avatarBase64 = base64String;
        isLoading = false;
      });

    } catch (e) {
      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  // 🔥 LOGOUT
  Future<void> logout() async {
    setState(() => isLoading = true);

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
          (route) => false,
    );
  }

  void confirmLogout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Sign Out"),
        content: const Text("Are you sure you want to sign out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              logout();
            },
            child: const Text("Yes"),
          ),
        ],
      ),
    );
  }

  // 🔥 DELETE ACCOUNT (FULL CLEAN + AUTH DELETE)
  Future<void> deleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      setState(() => isLoading = true);

      // 🔐 RE-AUTH
      String password = "";

      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Confirm Password"),
          content: TextField(
            obscureText: true,
            onChanged: (val) => password = val,
            decoration:
            const InputDecoration(hintText: "Enter your password"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Confirm"),
            ),
          ],
        ),
      );

      if (password.isEmpty) {
        setState(() => isLoading = false);
        return;
      }

      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );

      await user.reauthenticateWithCredential(cred);

      final firestore = FirebaseFirestore.instance;

      // 🔥 DELETE USER RECIPES
      final recipes = await firestore
          .collection('recipes')
          .where('createdBy', isEqualTo: user.uid)
          .get();

      for (var doc in recipes.docs) {
        await firestore.collection('recipes').doc(doc.id).delete();
      }

      // 🔥 DELETE FAVORITES
      final favs = await firestore
          .collection('users')
          .doc(user.uid)
          .collection('favorites')
          .get();

      for (var doc in favs.docs) {
        await doc.reference.delete();
      }

      // 🔥 DELETE RATINGS
      final allRecipes = await firestore.collection('recipes').get();

      for (var recipe in allRecipes.docs) {
        final ratingDoc = await firestore
            .collection('recipes')
            .doc(recipe.id)
            .collection('users')
            .doc(user.uid)
            .get();

        if (ratingDoc.exists) {
          await ratingDoc.reference.delete();
        }
      }

      // 🔥 DELETE USER PROFILE
      await firestore.collection('users').doc(user.uid).delete();

      // 🔥 DELETE AUTH ACCOUNT (EMAIL REMOVED)
      await user.delete();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.register,
            (route) => false,
      );

    } catch (e) {
      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting account: $e")),
      );
    }
  }

  void confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Account"),
        content: const Text(
            "This action is permanent. Do you want to continue?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              deleteAccount();
            },
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  // 🔥 FIELD UI
  Widget buildField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Text(
            value,
            style: const TextStyle(fontSize: 15),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Center(child: Text("No user logged in"));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .get(),
          builder: (context, snapshot) {

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.orange),
              );
            }

            // ✅ FIXED NULL ERROR
            final data =
                snapshot.data!.data() as Map<String, dynamic>? ?? {};

            String firstName = data['firstName'] ?? "";
            String middleName = data['middleName'] ?? "";
            String lastName = data['lastName'] ?? "";

            String fullName = [
              firstName,
              if (middleName.isNotEmpty) middleName,
              lastName
            ].join(" ");

            String phone = data['phone'] ?? "";

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
              child: Column(
                children: [
                  const SizedBox(height: 10),

                  // 🔥 AVATAR
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.orange.shade100,
                        backgroundImage: avatarBase64.isNotEmpty
                            ? MemoryImage(
                            base64Decode(avatarBase64))
                            : null,
                        child: avatarBase64.isEmpty
                            ? const Icon(Icons.person,
                            size: 45, color: Colors.orange)
                            : null,
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: isLoading ? null : pickImage,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.orange,
                            child: isLoading
                                ? const SizedBox(
                              height: 12,
                              width: 12,
                              child:
                              CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Icon(Icons.add,
                                size: 16,
                                color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    fullName,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 18),

                  buildField("Full Name", fullName),
                  const SizedBox(height: 12),

                  buildField("Email", user!.email ?? ""),
                  const SizedBox(height: 12),

                  buildField("Mobile Number", phone),
                  const SizedBox(height: 12),

                  buildField("Password", "********"),

                  const SizedBox(height: 25),

                  // 🔥 BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                          isLoading ? null : confirmDeleteAccount,
                          style: OutlinedButton.styleFrom(
                            side:
                            const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(
                                vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            "Delete Account",
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: ElevatedButton(
                          onPressed:
                          isLoading ? null : confirmLogout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            padding: const EdgeInsets.symmetric(
                                vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                            CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : const Text(
                            "Sign Out",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight:
                              FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}