import 'package:flutter/material.dart';
import '../routes/app_routes.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  int selectedIndex = 0; // 0 = Login, 1 = Register
  bool isUserInteracted = false; // 👈 ADDED

  String get title =>
      selectedIndex == 0 ? "Welcome Back 👋" : "Create Your Account 👤";

  String get subtitle => selectedIndex == 0
      ? "Login to explore delicious recipes"
      : "Join us and start your cooking journey";

  void handleNavigation(String route) {
    if (!isUserInteracted) return; // 👈 prevents auto navigation on start

    Future.delayed(const Duration(milliseconds: 800), () {
      Navigator.pushNamedAndRemoveUntil(
        context,
        route,
            (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      appBar: AppBar(
        toolbarHeight: 3,
      ),

      body: Stack(
        children: [
          // 🔹 Background
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/start_screen.jpg"),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // 🔹 Overlay
          Container(color: Colors.black.withOpacity(0.6)),

          // 🔹 Center Content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          // 🔹 Bottom Buttons
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding:
              const EdgeInsets.only(left: 20, right: 20, bottom: 80),
              child: Row(
                children: [
                  // LOGIN
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedIndex = 0;
                          isUserInteracted = true; // 👈 mark interaction
                        });

                        handleNavigation(AppRoutes.login);
                      },
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: selectedIndex == 0
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(
                                selectedIndex == 0 ? 20 : 0),
                            bottomLeft: const Radius.circular(20),
                          ),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Center(
                          child: Text(
                            "Login",
                            style: TextStyle(
                              color: selectedIndex == 0
                                  ? Colors.orange
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // REGISTER
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedIndex = 1;
                          isUserInteracted = true; // 👈 mark interaction
                        });

                        handleNavigation(AppRoutes.register);
                      },
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: selectedIndex == 1
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(
                                selectedIndex == 1 ? 20 : 0),
                            bottomRight: const Radius.circular(20),
                          ),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Center(
                          child: Text(
                            "Register",
                            style: TextStyle(
                              color: selectedIndex == 1
                                  ? Colors.orange
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}