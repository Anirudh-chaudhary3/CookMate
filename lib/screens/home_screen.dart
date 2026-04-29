import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import 'profile_screen.dart';
import 'all_recipes_screen.dart';
import 'category_recipes_screen.dart';
import 'search_results_screen.dart';
import 'recipe_detail_screen.dart';
import 'favorite_screen.dart';
import 'upload_recipe_screen.dart';
import 'my_recipes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  User? user = FirebaseAuth.instance.currentUser;

  int selectedIndex = 0;
  String firstName = "User";

  List trendingMeals = [];
  List breakfastMeals = [];
  List lunchMeals = [];
  List dinnerMeals = [];

  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchUserData();
    fetchAllMeals();
  }

  // 👤 USER DATA
  Future<void> fetchUserData() async {
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();

    if (doc.exists) {
      setState(() {
        firstName = doc['firstName'] ?? "User";
      });
    }
  }

  // 🥗 VEG FILTER
  List filterVegMeals(List meals) {
    final nonVegKeywords = [
      "chicken", "beef", "pork", "fish", "mutton", "lamb", "seafood"
    ];

    return meals.where((meal) {
      final name = meal['strMeal'].toLowerCase();
      for (var keyword in nonVegKeywords) {
        if (name.contains(keyword)) return false;
      }
      return true;
    }).toList();
  }

  // 🔥 FETCH ALL
  Future<void> fetchAllMeals() async {
    await fetchTrending();
    await fetchBreakfast();
    await fetchLunch();
    await fetchDinner();
  }

  Future<void> fetchTrending() async {
    final res = await http.get(
      Uri.parse("https://www.themealdb.com/api/json/v1/1/search.php?s="),
    );

    final data = jsonDecode(res.body);

    setState(() {
      trendingMeals =
          filterVegMeals(data['meals'] ?? []).take(10).toList();
    });
  }

  Future<void> fetchBreakfast() async {
    final res = await http.get(
      Uri.parse(
          "https://www.themealdb.com/api/json/v1/1/search.php?s=breakfast"),
    );

    final data = jsonDecode(res.body);

    setState(() {
      breakfastMeals = filterVegMeals(data['meals'] ?? []);
    });
  }

  Future<void> fetchLunch() async {
    final res = await http.get(
      Uri.parse(
          "https://www.themealdb.com/api/json/v1/1/filter.php?c=Vegetarian"),
    );

    final data = jsonDecode(res.body);

    setState(() {
      lunchMeals = data['meals'] ?? [];
    });
  }

  Future<void> fetchDinner() async {
    final res = await http.get(
      Uri.parse(
          "https://www.themealdb.com/api/json/v1/1/filter.php?c=Vegetarian"),
    );

    final data = jsonDecode(res.body);

    setState(() {
      dinnerMeals = data['meals'] ?? [];
    });
  }

  // 🔍 SEARCH
  void openSearch(String query) {
    if (query.trim().isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(query: query),
      ),
    );
  }

  void onItemTapped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  Widget buildNavItem(IconData icon, int index) {
    bool isSelected = selectedIndex == index;

    return GestureDetector(
      onTap: () => onItemTapped(index),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: isSelected
            ? BoxDecoration(
          color: Colors.orange,
          borderRadius: BorderRadius.circular(15),
        )
            : null,
        child: Icon(
          icon,
          size: 26,
          color: isSelected ? Colors.white : Colors.grey,
        ),
      ),
    );
  }

  // ➕ ADD BUTTON (MATCHED STYLE)
  Widget buildAddButton() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const UploadRecipeScreen(),
          ),
        ).then((value) {
          if (value == true) {
            fetchAllMeals();
            setState(() {});
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        child: const Icon(
          Icons.add,
          size: 26,
          color: Colors.grey, // ✅ MATCHED COLOR
        ),
      ),
    );
  }

  // 📂 CATEGORY
  Widget buildCategory(IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                CategoryRecipesScreen(category: label),
          ),
        );
      },
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon),
            const SizedBox(height: 5),
            Text(label),
          ],
        ),
      ),
    );
  }

  // ⭐ CARD
  Widget buildCard(Map meal) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RecipeDetailScreen(mealId: meal['idMeal']),
          ),
        );
        setState(() {});
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 5),
          ],
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(15)),
              child: Image.network(
                meal['strMealThumb'],
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal['strMeal'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold),
                    ),
                    const Text("25 mins",
                        style: TextStyle(fontSize: 12)),

                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('recipes')
                          .doc(meal['idMeal'])
                          .snapshots(),
                      builder: (context, snapshot) {
                        double rating;

                        if (snapshot.hasData &&
                            snapshot.data!.exists &&
                            (snapshot.data!['totalRatings'] ?? 0) > 0) {
                          rating = (snapshot.data!['avgRating'] ?? 0).toDouble();
                        } else {
                          final random =
                          Random(meal['idMeal'].hashCode);
                          rating = 3 + random.nextDouble() * 2;
                        }

                        return Row(
                          children: [
                            const Icon(Icons.star,
                                color: Colors.orange, size: 16),
                            Text(" ${rating.toStringAsFixed(1)}"),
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

  Widget buildSection(String title, List data) {
    if (data.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AllRecipesScreen(
                            title: title, meals: data),
                  ),
                );
              },
              icon: const Icon(Icons.arrow_forward_ios,
                  size: 18),
            )
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 210,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: data
                .take(5)
                .map((m) => buildCard(m))
                .toList(),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 50, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Hello, $firstName 👋",
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            const Text("What’s Cooking today?",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: searchController,
                onSubmitted: openSearch,
                decoration: const InputDecoration(
                  icon: Icon(Icons.search),
                  hintText: "Search recipes...",
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                buildCategory(Icons.wb_sunny, "Breakfast"),
                buildCategory(Icons.lunch_dining, "Lunch"),
                buildCategory(Icons.dinner_dining, "Dinner"),
              ],
            ),

            const SizedBox(height: 25),

            buildSection("🔥 Trending Recipes", trendingMeals),
            buildSection("Breakfast", breakfastMeals),
            buildSection("Lunch", lunchMeals),
            buildSection("Dinner", dinnerMeals),
          ],
        ),
      ),

      const MyRecipesScreen(),
      const FavoriteScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: selectedIndex,
              children: screens,
            ),
          ),

          Positioned(
            bottom: 25,
            left: 20,
            right: 20,
            child: Container(
              height: 70,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.9),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  buildNavItem(Icons.home, 0),
                  buildNavItem(Icons.menu_book, 1),
                  buildAddButton(),
                  buildNavItem(Icons.favorite, 2),
                  buildNavItem(Icons.person, 3),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}