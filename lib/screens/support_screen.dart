import 'package:flutter/material.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: katinatDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Trợ giúp & Liên hệ", style: TextStyle(color: katinatDark, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // 1. Hai nút Tab điều hướng (Giống trong hình)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: katinatGold, 
                      borderRadius: BorderRadius.circular(8)
                    ),
                    child: const Center(
                      child: Text("Thường gặp", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100, 
                      borderRadius: BorderRadius.circular(8)
                    ),
                    child: Center(
                      child: Text("Khác", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold))
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // 2. Danh sách các tùy chọn liên hệ
          Expanded(
            child: ListView(
              children: [
                _buildListItem(Icons.headset_mic_outlined, "Tổng đài CSKH", "1900 xxxx"),
                _buildListItem(Icons.email_outlined, "Email", "info@katinat.vn"),
                _buildListItem(Icons.shield_outlined, "Chính sách bảo mật", ""),
                _buildListItem(Icons.article_outlined, "Điều khoản sử dụng", ""),
                _buildListItem(Icons.help_outline, "Câu hỏi thường gặp (FAQ)", ""),
                _buildListItem(Icons.star_border, "Đánh giá ứng dụng", ""),
              ],
            ),
          )
        ],
      ),
    );
  }

  // Widget xây dựng từng dòng menu
  Widget _buildListItem(IconData icon, String title, String trailingText) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200)
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF1A3C40)),
        title: Text(title, style: const TextStyle(color: Color(0xFF1A3C40), fontWeight: FontWeight.w600, fontSize: 14)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingText.isNotEmpty) 
              Text(trailingText, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            if (trailingText.isNotEmpty) 
              const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
        onTap: () {
          // Xử lý khi bấm vào từng mục (Ví dụ: Gọi điện, mở Web...)
        },
      ),
    );
  }
}