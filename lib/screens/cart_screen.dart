import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'confirm_order_screen.dart'; // <--- 1. IMPORT TRANG XÁC NHẬN

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color accentGold = const Color(0xFFC5A880);
  final currencyFormat = NumberFormat("#,###", "vi_VN");

  // Hàm xóa món
  void _deleteItem(String docId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc(docId)
          .delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Vui lòng đăng nhập")));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Giỏ hàng", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Lỗi tải dữ liệu"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final cartItems = snapshot.data!.docs;

          // --- TRƯỜNG HỢP 1: GIỎ HÀNG TRỐNG ---
          if (cartItems.isEmpty) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: katinatDark, borderRadius: BorderRadius.circular(20)),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long, color: Colors.white, size: 16),
                        SizedBox(width: 8),
                        Text("Bạn chưa có sản phẩm nào trong giỏ hàng", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Ảnh minh họa trống
                  Image.network("https://cdn-icons-png.flaticon.com/512/11329/11329060.png", height: 120, color: Colors.grey[300]),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 50),
                    child: Text(
                      "Đặt món giao tận nơi ngay với nhiều mã khuyến mãi đang được áp dụng",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: 200, height: 45,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentGold, 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text("ĐẶT MÓN NGAY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Divider(thickness: 1, color: Color(0xFFEEEEEE)),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Align(alignment: Alignment.centerLeft, child: Text("GỢI Ý CHO BẠN", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A3C40)))),
                  ),
                  _buildSuggestionList(),
                ],
              ),
            );
          }

          // --- TRƯỜNG HỢP 2: CÓ MÓN ---
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    var item = cartItems[index].data() as Map<String, dynamic>;
                    String itemId = cartItems[index].id;
                    List<dynamic> options = item['options'] ?? [];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. ẢNH SẢN PHẨM
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: item['img'].contains('http')
                                ? CachedNetworkImage(imageUrl: item['img'], width: 80, height: 80, fit: BoxFit.cover)
                                : Image.asset(item['img'], width: 80, height: 80, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          
                          // 2. THÔNG TIN CHI TIẾT
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Hàng 1: Tên + Nút Xóa
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['name'].toString().toUpperCase(), 
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: katinatDark),
                                        maxLines: 2, overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => _deleteItem(itemId),
                                      child: const Icon(Icons.close, size: 18, color: Colors.grey),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 6),
                                
                                // Hàng 2: Các Option
                                ...options.map((opt) => Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    "• $opt", 
                                    style: const TextStyle(fontSize: 12, color: Colors.grey, height: 1.2),
                                  ),
                                )).toList(),
                                
                                const SizedBox(height: 10),
                                
                                // Hàng 3: Giá + Số lượng
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "${currencyFormat.format(item['price'])}đ", 
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)
                                    ),
                                    Text(
                                      "x${item['quantity']}", 
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54)
                                    ),
                                  ],
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
              ),

              // 3. NÚT THANH TOÁN (ĐÃ CẬP NHẬT LOGIC)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -5))]
                ),
                child: SafeArea(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: katinatDark, 
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    // --- SỰ KIỆN CHUYỂN TRANG XÁC NHẬN ---
                    onPressed: () {
                      // 1. Tính tổng tiền
                      double total = 0;
                      for (var doc in cartItems) {
                        var data = doc.data() as Map<String, dynamic>;
                        // Vì giá trong Firebase là (Đơn giá * Số lượng) + Option nên ta cộng trực tiếp
                        total += (data['price'] ?? 0); 
                      }

                      // 2. Chuyển sang màn hình Xác nhận
                      Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (context) => ConfirmOrderScreen(totalAmount: total)
                        )
                      );
                    },
                    child: const Text(
                      "Tiến hành thanh toán", 
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)
                    ),
                  ),
                ),
              )
            ],
          );
        },
      ),
    );
  }

  // Widget gợi ý
  Widget _buildSuggestionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('products').limit(4).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final suggestions = snapshot.data!.docs;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: suggestions.length,
          itemBuilder: (context, index) {
            var product = suggestions[index].data() as Map<String, dynamic>;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: product['img'].contains('http') ? CachedNetworkImage(imageUrl: product['img'], width: 60, height: 60, fit: BoxFit.cover) : Image.asset(product['img'], width: 60, height: 60, fit: BoxFit.cover)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product['name'], style: TextStyle(fontWeight: FontWeight.bold, color: katinatDark)),
                        Text("${currencyFormat.format(product['price'])}đ", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () {}, icon: Icon(Icons.add_circle_outline, color: katinatDark))
                ],
              ),
            );
          },
        );
      },
    );
  }
}