import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController middleNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  bool obscurePassword = true;
  bool isChecked = false;

  // 🔹 Show Snackbar for errors
  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // 🔹 InputDecoration with white borders
  InputDecoration whiteBorderDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white, width: 2),
      ),
    );
  }

  // 🔹 Firebase Data Storage
  Future<void> registerUser() async {
    String firstName = firstNameController.text.trim();
    String middleName = middleNameController.text.trim();
    String lastName = lastNameController.text.trim();
    String email = emailController.text.trim();
    String password = passwordController.text;
    String phone = phoneController.text.trim();

    // Validation
    if (firstName.isEmpty) return showError("First name is required");
    if (lastName.isEmpty) return showError("Last name is required");
    if (phone.isEmpty) return showError("Phone number is required");
    if (phone.length != 10) return showError("Enter valid phone number");
    if (email.isEmpty) return showError("Email is required");
    if (!email.contains("@") || !email.contains(".")) {
      return showError("Enter a valid email");
    }
    if (password.isEmpty) return showError("Password is required");
    if (password.length < 6) {
      return showError("Password must be at least 6 characters");
    }

    try {
      // 🔥 Create user
      UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      String uid = userCredential.user!.uid;

      // 🔥 Store data in Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'firstName': firstName,
        'middleName': middleName,
        'lastName': lastName,
        'phone': phone,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // ✅ Success
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registration successful! Please login.")),
      );

      // 🔁 Redirect to Login
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
            (route) => false,
      );

    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        showError("Email already registered");
      } else if (e.code == 'weak-password') {
        showError("Password is too weak");
      } else if (e.code == 'invalid-email') {
        showError("Invalid email format");
      } else {
        showError(e.message ?? "Registration failed");
      }
    } catch (e) {
      showError("Something went wrong");
    }
  }

  @override
  void dispose() {
    firstNameController.dispose();
    middleNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(toolbarHeight: 3),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/register_screen.jpg"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(color: Colors.black.withOpacity(0.5)),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    const Text(
                      "Get Started !!! 😉",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Join us and start your cooking journey",
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 30),

                    TextField(
                      controller: firstNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("First Name"),
                    ),
                    const SizedBox(height: 15),

                    TextField(
                      controller: middleNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("Middle Name (Optional)"),
                    ),
                    const SizedBox(height: 15),

                    TextField(
                      controller: lastNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("Last Name"),
                    ),
                    const SizedBox(height: 15),

                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("Phone Number"),
                    ),
                    const SizedBox(height: 15),

                    TextField(
                      controller: emailController,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("Email ID"),
                    ),
                    const SizedBox(height: 15),

                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      style: const TextStyle(color: Colors.white),
                      decoration: whiteBorderDecoration("Password").copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword ? Icons.visibility_off : Icons.visibility,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Checkbox(
                          value: isChecked,
                          onChanged: (value) {
                            setState(() {
                              isChecked = value!;
                            });
                          },
                          checkColor: Colors.black,
                          fillColor: MaterialStateProperty.all(Colors.white),
                        ),
                        const Expanded(
                          child: Text(
                            "I agree to the processing of Personal data",
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isChecked ? registerUser : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isChecked ? Colors.orange : Colors.grey,
                        ),
                        child: const Text(
                          "Register Me",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            AppRoutes.login,
                                (route) => false,
                          );
                        },
                        child: const Text.rich(
                          TextSpan(
                            text: "Already have an account? ",
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                            children: [
                              TextSpan(
                                text: "Login Me",
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}