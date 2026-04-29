import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadRecipeScreen extends StatefulWidget {
  final bool isEdit;
  final Map<String, dynamic>? recipeData;

  const UploadRecipeScreen({
    super.key,
    this.isEdit = false,
    this.recipeData,
  });

  @override
  State<UploadRecipeScreen> createState() =>
      _UploadRecipeScreenState();
}

class _UploadRecipeScreenState extends State<UploadRecipeScreen> {

  final nameController = TextEditingController();
  final descController = TextEditingController();
  final timeController = TextEditingController();
  final servingsController = TextEditingController();

  List<TextEditingController> ingredients = [];

  String difficulty = "Easy";
  File? imageFile;
  String? base64Image;

  bool isUploading = false;

  @override
  void initState() {
    super.initState();

    if (widget.isEdit && widget.recipeData != null) {
      final data = widget.recipeData!;

      nameController.text = data['name'] ?? "";
      descController.text = data['description'] ?? "";
      timeController.text = data['time'] ?? "";
      servingsController.text = data['servings'] ?? "";
      difficulty = data['difficulty'] ?? "Easy";

      ingredients = (data['ingredients'] as List)
          .map((e) => TextEditingController(text: e))
          .toList();

      base64Image = data['imageBase64'];

    } else {
      ingredients = [TextEditingController()];
    }
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();

    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();

      setState(() {
        imageFile = File(pickedFile.path);
        base64Image = base64Encode(bytes);
      });
    }
  }

  void addIngredient() {
    setState(() {
      ingredients.add(TextEditingController());
    });
  }

  void removeIngredient(int index) {
    if (ingredients.length == 1) return;
    setState(() {
      ingredients.removeAt(index);
    });
  }

  Future<void> uploadRecipe() async {
    if (isUploading) return;

    final user = FirebaseAuth.instance.currentUser;

    // ✅ FIX: ensure user exists
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    if (nameController.text.trim().isEmpty ||
        descController.text.trim().isEmpty ||
        timeController.text.trim().isEmpty ||
        servingsController.text.trim().isEmpty ||
        ingredients.every((e) => e.text.trim().isEmpty)) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() => isUploading = true);

    try {
      final recipeId = widget.isEdit
          ? widget.recipeData!['recipeId']
          : FirebaseFirestore.instance.collection('recipes').doc().id;

      List<String> ingredientList = ingredients
          .map((e) => e.text.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      // ✅ KEEP OLD RATING IF EDIT
      final oldAvg = widget.recipeData?['avgRating'] ?? 0;
      final oldCount = widget.recipeData?['totalRatings'] ?? 0;

      await FirebaseFirestore.instance
          .collection('recipes')
          .doc(recipeId)
          .set({
        'recipeId': recipeId,
        'name': nameController.text.trim(),
        'description': descController.text.trim(),
        'time': timeController.text.trim(),
        'difficulty': difficulty,
        'servings': servingsController.text.trim(),
        'ingredients': ingredientList,
        'imageBase64': base64Image ?? "",
        'createdBy': user.uid, // ✅ FIXED
        'avgRating': oldAvg,   // ✅ PRESERVED
        'totalRatings': oldCount, // ✅ PRESERVED
        'createdAt': widget.isEdit
            ? (widget.recipeData?['createdAt'] ?? FieldValue.serverTimestamp())
            : FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit
              ? "Recipe Updated ✅"
              : "Recipe Uploaded ✅"),
        ),
      );

      Navigator.pop(context, true);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() => isUploading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? "Edit Recipe" : "Add Recipe"),
        actions: [
          IconButton(
            icon: isUploading
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            )
                : const Icon(Icons.check),
            onPressed: isUploading ? null : uploadRecipe,
          )
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            GestureDetector(
              onTap: pickImage,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: imageFile != null
                    ? Image.file(imageFile!, fit: BoxFit.cover)
                    : (base64Image != null && base64Image != "")
                    ? Image.memory(
                  base64Decode(base64Image!),
                  fit: BoxFit.cover,
                )
                    : const Center(
                  child: Text("Tap to upload image"),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: "Recipe Name",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Description",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: timeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Time (mins)",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: servingsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Servings",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField(
              value: difficulty,
              items: ["Easy", "Medium", "Hard"]
                  .map((e) => DropdownMenuItem(
                value: e,
                child: Text(e),
              ))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  difficulty = val!;
                });
              },
              decoration: const InputDecoration(
                labelText: "Difficulty",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text("Ingredients",
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),

            const SizedBox(height: 10),

            ...ingredients.asMap().entries.map((entry) {
              int index = entry.key;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ingredients[index],
                        decoration: InputDecoration(
                          labelText: "Ingredient ${index + 1}",
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle,
                          color: Colors.red),
                      onPressed: () => removeIngredient(index),
                    )
                  ],
                ),
              );
            }),

            TextButton(
              onPressed: addIngredient,
              child: const Text("+ Add Ingredient"),
            ),
          ],
        ),
      ),
    );
  }
}