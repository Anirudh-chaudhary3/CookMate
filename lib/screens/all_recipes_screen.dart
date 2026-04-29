import 'dart:math';
import 'package:flutter/material.dart';
import 'recipe_detail_screen.dart';

class AllRecipesScreen extends StatelessWidget {
  final String title;
  final List meals;

  const AllRecipesScreen({
    super.key,
    required this.title,
    required this.meals,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.orange,
      ),

      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: meals.length,
        gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          final meal = meals[index];

          final random = Random();
          final rating =
          (3 + random.nextDouble() * 2).toStringAsFixed(1);

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RecipeDetailScreen(
                    mealId: meal['idMeal'],
                  ),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black12, blurRadius: 5)
                ],
              ),
              child: Column(
                children: [
                  // 🔥 IMAGE
                  ClipRRect(
                    borderRadius:
                    const BorderRadius.vertical(
                        top: Radius.circular(15)),
                    child: Image.network(
                      meal['strMealThumb'],
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),

                  // 🔥 DETAILS (FIXED)
                  Expanded(
                    child: Padding(
                      padding:
                      const EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          // 🍽️ NAME
                          Text(
                            meal['strMeal'],
                            maxLines: 1,
                            overflow:
                            TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight:
                              FontWeight.bold,
                            ),
                          ),

                          // ⏱️ TIME
                          const Text(
                            "25 mins",
                            style:
                            TextStyle(fontSize: 12),
                          ),

                          // ⭐ RATING
                          Row(
                            children: [
                              const Icon(Icons.star,
                                  color: Colors.orange,
                                  size: 16),
                              Text(" $rating"),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}