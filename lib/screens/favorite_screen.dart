import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'recipe_detail_screen.dart';

class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        title: const Text("Favorite Recipes"),
        backgroundColor: Colors.orange,
      ),

      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .collection('favorites')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text("No favorites yet 😔"),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (context, index) {
              final data = docs[index];
              return buildCard(context, data);
            },
          );
        },
      ),
    );
  }

  Widget buildCard(BuildContext context, dynamic data) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RecipeDetailScreen(mealId: data['mealId']),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 5)
          ],
        ),
        child: Column(
          children: [
            // IMAGE
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                  const BorderRadius.vertical(
                      top: Radius.circular(15)),
                  child: Image.network(
                    data['image'],
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const Positioned(
                  top: 8,
                  right: 8,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.favorite,
                        color: Colors.red, size: 16),
                  ),
                ),
              ],
            ),

            // DETAILS
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        data['name'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold),
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text("25 mins",
                        style: TextStyle(fontSize: 12)),

                    const SizedBox(height: 4),

                    // ⭐ FINAL RATING
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('recipes')
                          .doc(data['mealId'])
                          .snapshots(),
                      builder: (context, snapshot) {

                        double rating;

                        if (snapshot.hasData &&
                            snapshot.data!.exists &&
                            (snapshot.data!['totalRatings'] ?? 0) > 0) {

                          // ✅ REAL USER RATING
                          rating = (snapshot.data!['avgRating'] ?? 0)
                              .toDouble();

                        } else {

                          // ✅ FIXED RANDOM (NO SHUFFLE)
                          final seed = data['mealId'].hashCode;
                          final random = Random(seed);
                          rating = 3 + random.nextDouble() * 2;
                        }

                        return Row(
                          children: [
                            const Icon(Icons.star,
                                color: Colors.orange,
                                size: 16),
                            Text(
                                " ${rating.toStringAsFixed(1)}"),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}