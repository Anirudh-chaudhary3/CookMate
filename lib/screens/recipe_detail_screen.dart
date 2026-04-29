import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeDetailScreen extends StatefulWidget {
  final String? mealId;
  final Map<String, dynamic>? recipeData;

  const RecipeDetailScreen({
    super.key,
    this.mealId,
    this.recipeData,
  });

  @override
  State<RecipeDetailScreen> createState() =>
      _RecipeDetailScreenState();
}

class _RecipeDetailScreenState
    extends State<RecipeDetailScreen> {
  Map? meal;
  bool isExpanded = false;
  bool isFavorite = false;

  double avgRating = 0;
  int totalRatings = 0;

  @override
  void initState() {
    super.initState();
    fetchMeal();
  }

  Future<void> fetchMeal() async {
    if (widget.recipeData != null &&
        widget.recipeData is Map<String, dynamic>) {
      setState(() {
        meal = widget.recipeData;
      });

      await fetchRatingData();
      return;
    }

    final res = await http.get(Uri.parse(
        "https://www.themealdb.com/api/json/v1/1/lookup.php?i=${widget.mealId}"));

    final data = jsonDecode(res.body);

    setState(() {
      meal = data['meals'][0];
    });

    await fetchRatingData();
    checkIfFavorite();
  }

  Future<void> fetchRatingData() async {
    String? id;

    if (widget.mealId != null) {
      id = widget.mealId;
    } else if (meal != null && meal!['recipeId'] != null) {
      id = meal!['recipeId'];
    }

    if (id == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('recipes')
        .doc(id)
        .get();

    if (doc.exists) {
      setState(() {
        avgRating = (doc['avgRating'] ?? 0).toDouble();
        totalRatings = doc['totalRatings'] ?? 0;
      });
    }
  }

  // ⭐ RATING FUNCTION (UPDATED - SELF RATING BLOCKED)
  Future<void> submitRating(int rating) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String? id;

    if (widget.mealId != null) {
      id = widget.mealId;
    } else if (meal != null && meal!['recipeId'] != null) {
      id = meal!['recipeId'];
    }

    if (id == null) return;

    final recipeRef =
    FirebaseFirestore.instance.collection('recipes').doc(id);

    final recipeDoc = await recipeRef.get();

    // 🚫 BLOCK SELF RATING (MAIN FIX)
    if (recipeDoc.exists &&
        recipeDoc.data() != null &&
        recipeDoc['createdBy'] == user.uid) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You cannot rate your own recipe ❌"),
        ),
      );

      return;
    }

    final userRatingRef =
    recipeRef.collection('users').doc(user.uid);

    final userDoc = await userRatingRef.get();

    int oldRating = 0;
    if (userDoc.exists) {
      oldRating = userDoc['rating'];
    }

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final recipeDoc = await tx.get(recipeRef);

      double avg = 0;
      int count = 0;

      if (recipeDoc.exists) {
        avg = (recipeDoc['avgRating'] ?? 0).toDouble();
        count = recipeDoc['totalRatings'] ?? 0;
      }

      if (oldRating == 0) {
        count += 1;
        avg = ((avg * (count - 1)) + rating) / count;
      } else {
        avg = ((avg * count) - oldRating + rating) / count;
      }

      // ⚠️ IMPORTANT: use update instead of set (prevents data loss)
      tx.update(recipeRef, {
        'avgRating': avg,
        'totalRatings': count,
      });

      tx.set(userRatingRef, {
        'rating': rating,
      });
    });

    await fetchRatingData();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Rating submitted ⭐")),
    );
  }

  Future<void> checkIfFavorite() async {
    if (widget.mealId == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(widget.mealId)
        .get();

    setState(() {
      isFavorite = doc.exists;
    });
  }

  Future<void> toggleFavorite() async {
    if (widget.mealId == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(widget.mealId);

    if (isFavorite) {
      await favRef.delete();
    } else {
      await favRef.set({
        'mealId': widget.mealId,
        'name': meal!['strMeal'],
        'image': meal!['strMealThumb'],
      });
    }

    setState(() {
      isFavorite = !isFavorite;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (meal == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final instructions =
        meal!['strInstructions'] ??
            meal!['description'] ??
            "No description available";

    final seed = (widget.mealId ?? meal!['recipeId']).hashCode;
    final random = Random(seed);
    final fallbackRating = 3 + random.nextDouble() * 2;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Stack(
            children: [
              meal!['strMealThumb'] != null
                  ? Image.network(
                meal!['strMealThumb'],
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
              )
                  : Image.memory(
                base64Decode(meal!['imageBase64']),
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
              ),

              Positioned(
                top: 50,
                left: 15,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),

              if (widget.mealId != null)
                Positioned(
                  top: 50,
                  right: 15,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: Icon(
                        isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: isFavorite
                            ? Colors.red
                            : Colors.black,
                      ),
                      onPressed: toggleFavorite,
                    ),
                  ),
                ),
            ],
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    meal!['strMeal'] ?? meal!['name'],
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Row(
                    children: [
                      const Icon(Icons.star,
                          color: Colors.orange, size: 18),
                      const SizedBox(width: 5),
                      Text(
                        totalRatings == 0
                            ? fallbackRating
                            .toStringAsFixed(1)
                            : avgRating
                            .toStringAsFixed(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        totalRatings == 0
                            ? "(No ratings)"
                            : "($totalRatings reviews)",
                        style: const TextStyle(
                            color: Colors.grey),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    "Description",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isExpanded
                        ? instructions
                        : (instructions.length > 120
                        ? instructions.substring(0, 120) + "..."
                        : instructions),
                    style: const TextStyle(
                      color: Colors.grey,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 5),

                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isExpanded = !isExpanded;
                      });
                    },
                    child: Text(
                      isExpanded ? "Show less" : "Read more",
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Ingredients",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ...buildIngredients(),

                  const SizedBox(height: 25),

                  // ⭐ BUTTON AT BOTTOM (CORRECT)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) {
                            int selectedRating = 0;

                            return AlertDialog(
                              title: const Text("Rate this Recipe"),
                              content: StatefulBuilder(
                                builder: (context, setStateDialog) {
                                  return Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.center,
                                    children: List.generate(5, (index) {
                                      return IconButton(
                                        icon: Icon(
                                          index < selectedRating
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.orange,
                                          size: 30,
                                        ),
                                        onPressed: () {
                                          setStateDialog(() {
                                            selectedRating = index + 1;
                                          });
                                        },
                                      );
                                    }),
                                  );
                                },
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context),
                                  child: const Text("Cancel"),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    if (selectedRating == 0) return;
                                    submitRating(selectedRating);
                                    Navigator.pop(context);
                                  },
                                  child: const Text("Submit"),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        "⭐ Rate Recipe",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> buildIngredients() {
    List<Widget> list = [];

    if (meal!['ingredients'] != null) {
      for (var item in meal!['ingredients']) {
        list.add(
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius:
              BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: Colors.green, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(item)),
              ],
            ),
          ),
        );
      }
      return list;
    }

    for (int i = 1; i <= 10; i++) {
      final ingredient = meal!['strIngredient$i'];
      final measure = meal!['strMeasure$i'];

      if (ingredient != null &&
          ingredient.toString().isNotEmpty) {
        list.add(
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius:
              BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: Colors.green, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text("$ingredient - $measure"),
                ),
              ],
            ),
          ),
        );
      }
    }

    return list;
  }
}