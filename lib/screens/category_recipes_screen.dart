import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'recipe_detail_screen.dart';

class CategoryRecipesScreen extends StatefulWidget {
  final String category;

  const CategoryRecipesScreen({super.key, required this.category});

  @override
  State<CategoryRecipesScreen> createState() =>
      _CategoryRecipesScreenState();
}

class _CategoryRecipesScreenState
    extends State<CategoryRecipesScreen> {
  List meals = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMeals();
  }

  // 🔥 FETCH DATA BASED ON CATEGORY
  Future<void> fetchMeals() async {
    String url = "";

    if (widget.category == "Breakfast") {
      url =
      "https://www.themealdb.com/api/json/v1/1/search.php?s=breakfast";
    } else if (widget.category == "Lunch") {
      url =
      "https://www.themealdb.com/api/json/v1/1/filter.php?c=Chicken";
    } else {
      url =
      "https://www.themealdb.com/api/json/v1/1/filter.php?c=Seafood";
    }

    final res = await http.get(Uri.parse(url));
    final data = jsonDecode(res.body);

    setState(() {
      meals = data['meals'] ?? [];
      isLoading = false;
    });
  }

  // 🔥 CARD WIDGET (WITH NAVIGATION)
  Widget buildCard(Map meal) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RecipeDetailScreen(mealId: meal['idMeal']),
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
            // 🔥 IMAGE
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15)),
              child: Image.network(
                meal['strMealThumb'],
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            // 🔥 TITLE
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                meal['strMeal'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: Colors.orange,
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())

      // ❌ EMPTY STATE
          : meals.isEmpty
          ? const Center(
        child: Text("No recipes found"),
      )

      // ✅ GRID VIEW
          : GridView.builder(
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
          return buildCard(meal);
        },
      ),
    );
  }
}