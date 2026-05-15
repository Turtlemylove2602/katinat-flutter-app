import 'package:flutter/material.dart';
// --- THÊM DÒNG NÀY ĐỂ HẾT LỖI ĐỎ ---
import '../auth_wrapper.dart'; // Dấu ".." nghĩa là quay ra thư mục cha (lib)

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  _navigateToHome() async {
    await Future.delayed(const Duration(seconds: 3), () {});
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      // Bây giờ nó đã hiểu AuthWrapper là gì rồi
      MaterialPageRoute(builder: (context) => const AuthWrapper()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 17, 132, 132),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo3.png',
              width: 250,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 30),
            const CircularProgressIndicator(
              color: Color(0xFFCCA35F),
            ),
          ],
        ),
      ),
    );
  }
}