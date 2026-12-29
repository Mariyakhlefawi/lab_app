import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'admin_screen.dart';
import 'attendant_screen.dart';
import 'equipment_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const int _sessionDurationMs = 24 * 60 * 60 * 1000;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _captchaController = TextEditingController();
  bool isLoading = false;
  bool isCheckingSession = true;
  String? errorMessage;

  late int _num1;
  late int _num2;

  @override
  void initState() {
    super.initState();
    _generateCaptcha();
    _checkSavedSession();
  }

  void _generateCaptcha() {
    final rng = Random();
    _num1 = rng.nextInt(9) + 1;
    _num2 = rng.nextInt(9) + 1;
    _captchaController.clear();
  }

  Widget _screenForRole({
    required String role,
    required int userId,
    required String userName,
  }) {
    final normalizedRole = role.toLowerCase();
    if (normalizedRole == 'admin') {
      return AdminScreen(userName: userName);
    } else if (normalizedRole == 'attendant') {
      return AttendantScreen(attendantId: userId, userName: userName);
    } else {
      return EquipmentScreen(userName: userName, userId: userId);
    }
  }

  Future<void> _checkSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final loginTimeMs = prefs.getInt('login_time_ms');
    final savedRole = prefs.getString('user_role');
    final savedName = prefs.getString('user_name');
    final savedId = prefs.getInt('user_id');

    if (loginTimeMs != null && savedRole != null && savedName != null) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - loginTimeMs;
      if (elapsed >= 0 && elapsed < _sessionDurationMs) {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => _screenForRole(
              role: savedRole,
              userId: savedId ?? 0,
              userName: savedName,
            ),
          ),
        );
        return;
      } else {
        await clearSession();
      }
    }

    if (mounted) {
      setState(() => isCheckingSession = false);
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('login_time_ms');
    await prefs.remove('user_role');
    await prefs.remove('user_name');
    await prefs.remove('user_id');
  }

  Future<void> _saveSession({
    required int userId,
    required String userName,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('login_time_ms', DateTime.now().millisecondsSinceEpoch);
    await prefs.setInt('user_id', userId);
    await prefs.setString('user_name', userName);
    await prefs.setString('user_role', role.toLowerCase());
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final captchaInput = int.tryParse(_captchaController.text.trim());

    if (email.isEmpty || password.isEmpty) {
      setState(() => errorMessage = 'Please enter email and password');
      return;
    }

    if (captchaInput != (_num1 + _num2)) {
      setState(() {
        errorMessage = 'Wrong CAPTCHA answer. Please try again.';
        _generateCaptcha();
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    const String url =
        'https://lab-backend-production-ae722767.up.railway.app/login.php';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final String userName = data['user']?['full_name'] ?? email;
          final String role =
          (data['user']?['role'] ?? 'borrower').toString().toLowerCase();
          final int userId =
              int.tryParse(data['user']?['user_id']?.toString() ?? '') ??
                  int.tryParse(data['user']?['id']?.toString() ?? '') ??
                  0;

          await _saveSession(userId: userId, userName: userName, role: role);

          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => _screenForRole(
                role: role,
                userId: userId,
                userName: userName,
              ),
            ),
          );
        } else {
          setState(() {
            errorMessage = data['message'] ?? 'Invalid email or password';
            _generateCaptcha();
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Connection error: $e';
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isCheckingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.biotech, size: 80, color: Colors.blue),
              const SizedBox(height: 16),
              const Text(
                'MyLab Manager',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _captchaController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'CAPTCHA: $_num1 + $_num2 = ?',
                        prefixIcon: const Icon(Icons.verified_user),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () => setState(_generateCaptcha),
                  ),
                ],
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Login', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RegisterScreen(),
                    ),
                  );
                },
                child: const Text("Don't have an account? Register"),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EquipmentScreen(),
                    ),
                  );
                },
                child: const Text('Continue as Guest'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}