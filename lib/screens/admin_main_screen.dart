import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'admin_order_screen.dart'; 
import 'admin_statistics_screen.dart'; 
import 'admin_menu_screen.dart'; // <--- ĐÃ THÊM IMPORT TRANG QUẢN LÝ MENU
import 'login_screen.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _selectedIndex = 0;
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);

  // Danh sách các màn hình của Admin
  final List<Widget> _screens = [
    const AdminOrderScreen(), // Tab 1: Màn hình duyệt đơn
    const AdminStatisticsScreen(), // Tab 2: Trang Thống kê doanh thu
    const AdminMenuScreen(), // <--- ĐÃ CẬP NHẬT: Tab 3 là Trang Quản lý Menu
  ];

  // Hàm đăng xuất dành cho Admin
  Future<void> _adminLogout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: katinatDark,
        foregroundColor: Colors.white,
        title: const Text("HỆ THỐNG QUẢN TRỊ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: _adminLogout,
            tooltip: "Đăng xuất",
          )
        ],
      ),
      body: _screens[_selectedIndex], // Hiển thị màn hình tương ứng
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: katinatGold,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        elevation: 10,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: "Đơn hàng"),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: "Thống kê"),
          BottomNavigationBarItem(icon: Icon(Icons.coffee_maker_rounded), label: "Menu"),
        ],
      ),
    );
  }
}