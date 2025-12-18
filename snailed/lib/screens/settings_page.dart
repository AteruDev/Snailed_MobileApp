import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snailed/screens/login_page.dart';
import 'change_password.dart';
import 'profile_page.dart';
import '../theme_provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  void _loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = prefs.getBool("isDarkMode") ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    isDark ? "assets/logo_white.png" : "assets/logo_green.png",
                    height: 40,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "SNAILED",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              Text(
                "Settings",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),

              const SizedBox(height: 20),
              Text(
                "Accounts",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),

              const SizedBox(height: 8),

              _settingsTile(
                Icons.person,
                "My Profile",
                onTap: () async {
                  try {
                    final response = await http.get(
                      Uri.parse("https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php?action=getUser"),
                    );

                    final data = jsonDecode(response.body);

                    if (data["success"] == true) {
                      final user = data["user"];

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfilePage(
                            currentName: user["username"] ?? "",
                            currentEmail: user["email"] ?? "",
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Failed to load user info")),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Connection error")),
                    );
                  }
                },
              ),

              _settingsTile(Icons.lock, "Change Password", onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
                );
              }),

              const Divider(height: 32),

              Text(
                "Appearance",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),

              _switchTile(
                "Dark Mode",
                isDarkMode,
                Icons.dark_mode,
                Theme.of(context).iconTheme.color!,
                (value) async {
                  setState(() => isDarkMode = value);
                  themeProvider.toggleTheme(value);

                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool("isDarkMode", value);
                },
              ),

              const Divider(height: 32),

              _settingsTile(
                Icons.logout,
                "Log Out",
                iconColor: Colors.redAccent,
                textColor: Colors.redAccent,
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove("isLoggedIn");

                  if (!mounted) return;

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsTile(
    IconData icon,
    String title, {
    Color? iconColor,
    Color? textColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: iconColor ?? Theme.of(context).iconTheme.color),
      title: Text(
        title,
        style: TextStyle(color: textColor ?? Theme.of(context).textTheme.bodyLarge!.color),
      ),
      onTap: onTap,
    );
  }

  Widget _switchTile(
    String title,
    bool value,
    IconData icon,
    Color iconColor,
    Function(bool) onChanged,
  ) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color),
      ),
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: iconColor),
    );
  }
}