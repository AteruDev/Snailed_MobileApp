import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _agreedToTerms = false; 

  static const String apiUrl =
      "https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php";


  Future<void> showTermsDialog() async {
    bool agreed = false; 

    await showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (context) {
        return AlertDialog(
          title: const Text("Terms of Service"),
          content: SizedBox(
            height: 350,
            child: SingleChildScrollView(
              child: Text(
                """
Welcome to Snailed 

By creating an account, you agree to the following:

1. Data Collection
   Snailed collects water sensor readings, motor status logs, and basic account information (email & username).  
   This data is used solely for system operation, analytics, and improving system performance.

2. System Responsibility
   Snailed provides monitoring assistance but does not guarantee prevention of hardware failures, water contamination, or livestock losses.

3. User Responsibilities
   You agree not to misuse the system, attempt unauthorized access, or modify the hardware in unsafe ways.

4. Privacy & Security
   Your data will not be shared with third-party entities without consent.  
   All account credentials must be kept secure by the user.

5. Usage Agreement
   By continuing, you acknowledge that Snailed is a capstone project intended for research, learning, and prototype deployment.

If you agree to the above terms, press "I Agree" to continue.
                """,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close without agreeing
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                agreed = true; 
                Navigator.pop(context);
              },
              child: const Text("I Agree"),
            ),
          ],
        );
      },
    );

    if (agreed) {
      setState(() {
        _agreedToTerms = true;
      });
    }
  }

  // ---------------------------
  // REGISTER FUNCTION
  // ---------------------------
  Future<void> _registerUser() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Passwords do not match")),
      );
      return;
    }

    if (!_agreedToTerms) {
      showTermsDialog();
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("$apiUrl?action=register"),
        body: {
          "email": _emailController.text,
          "username": _usernameController.text,
          "password": _passwordController.text,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data["success"] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Registration successful")),
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data["message"] ?? "Registration failed")),
          );
        }
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Server error")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ---------------------------
  // UI
  // ---------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back button
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              // Logo
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 20),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.25,
                  child: Image.asset("assets/logo_green.png", fit: BoxFit.contain),
                ),
              ),

              Text(
                "Create Your Account",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[700],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // Email Field
              TextField(
                controller: _emailController,
                decoration: _inputDeco("Email", Icons.email_outlined),
              ),
              const SizedBox(height: 16),

              // Username
              TextField(
                controller: _usernameController,
                decoration: _inputDeco("Username", Icons.person_outline),
              ),
              const SizedBox(height: 16),

              // Password
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: _inputDeco("Password", Icons.lock_outline),
              ),
              const SizedBox(height: 16),

              // Confirm Password
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: _inputDeco("Confirm Password", Icons.lock_outline),
              ),
              const SizedBox(height: 20),

              // CHECKBOX ToS
              Row(
                children: [
                  Checkbox(
                    value: _agreedToTerms,
                    activeColor: Colors.green,
                    onChanged: (value) {
                      setState(() {
                        _agreedToTerms = value!;
                      });
                    },
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: showTermsDialog,
                      child: const Text(
                        "I agree to the Terms of Service",
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              ElevatedButton(
                onPressed: _isLoading ? null : () {
                  if (!_agreedToTerms) {
                    showTermsDialog();
                  } else {
                    _registerUser();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[600],
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Sign Up", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.green),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.green, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.green, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
