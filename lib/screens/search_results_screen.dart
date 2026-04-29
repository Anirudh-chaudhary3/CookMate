import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

import 'recipe_detail_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;

  const SearchResultsScreen({super.key, required this.query});

  @override
  State<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState
    extends State<SearchResultsScreen> {

  List combinedResults = []; // 🔥 FINAL LIST
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    searchMeals();
  }

  Future<void> searchMeals() async {
    List apiMeals = [];
    List userMeals = [];

    try {
      // ✅ 1. FETCH API DATA
      final res = await http.get(
        Uri.parse(
            "https://www.themealdb.com/api/json/v1/1/search.php?s=${widget.query}"),
      );

      final data = jsonDecode(res.body);
      apiMeals = data['meals'] ?? [];

      // ✅ 2. FETCH FIRESTORE DATA
      final snapshot = await FirebaseFirestore.instance
          .collection('recipes')
          .get();

      userMeals = snapshot.docs
          .map((doc) => doc.data())
          .where((recipe) =>
          recipe['name']
              .toString()
              .toLowerCase()
              .contains(widget.query.toLowerCase()))
          .toList();

      // ✅ 3. MERGE BOTH
      setState(() {
        combinedResults = [
          ...userMeals.map((e) => {"type": "user", "data": e}),
          ...apiMeals.map((e) => {"type": "api", "data": e}),
        ];
        isLoading = false;
      });

    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Results for \"${widget.query}\""),
        backgroundColor: Colors.orange,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : combinedResults.isEmpty
          ? const Center(child: Text("No results found"))
          : GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: combinedResults.length,
        gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {

          final item = combinedResults[index];
          final data = item['data'];

          final isUserRecipe = item['type'] == "user";

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RecipeDetailScreen(
                    mealId: isUserRecipe ? null : data['idMeal'],
                    recipeData: isUserRecipe ? data : null,
                  ),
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

                  // 📷 IMAGE
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(15)),
                    child: isUserRecipe
                        ? (data['imageBase64'] != null &&
                        data['imageBase64'] != ""
                        ? Image.memory(
                      base64Decode(data['imageBase64']),
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                        : Container(
                      height: 120,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.fastfood),
                    ))
                        : Image.network(
                      data['strMealThumb'],
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),

                  // 🍽 NAME
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      isUserRecipe
                          ? data['name']
                          : data['strMeal'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold),
                    ),
                  ),

                  // ⭐ OPTIONAL TAG
                  if (isUserRecipe)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        "Your Recipe",
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 11,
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