import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF5F5F5);

  // --- HÀM VẼ THANH TIMELINE (LIVE TRACKING) ---
  Widget _buildOrderTimeline(String status) {
    if (status == 'Đã hủy') {
      return Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
            SizedBox(width: 8),
            Text("Đơn hàng đã bị hủy", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    int currentIndex = 0;
    if (status == 'Đang xử lý') currentIndex = 0;
    if (status == 'Đang pha chế') currentIndex = 1;
    if (status == 'Đang giao hàng') currentIndex = 2;
    if (status == 'Đã giao') currentIndex = 3;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          _buildStepItem('Xác nhận', Icons.receipt_long_rounded, currentIndex >= 0),
          _buildLine(currentIndex >= 1),
          _buildStepItem('Pha chế', Icons.coffee_maker_rounded, currentIndex >= 1),
          _buildLine(currentIndex >= 2),
          _buildStepItem('Đang giao', Icons.motorcycle_rounded, currentIndex >= 2),
          _buildLine(currentIndex >= 3),
          _buildStepItem('Đã nhận', Icons.check_circle_rounded, currentIndex >= 3),
        ],
      ),
    );
  }

  Widget _buildStepItem(String title, IconData icon, bool isActive) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? katinatGold : Colors.grey[300],
            shape: BoxShape.circle,
            boxShadow: isActive ? [BoxShadow(color: katinatGold.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 3))] : [],
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(
          title, 
          style: TextStyle(
            fontSize: 10, 
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal, 
            color: isActive ? katinatDark : Colors.grey
          )
        ),
      ],
    );
  }

  Widget _buildLine(bool isActive) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(bottom: 20), 
        height: 2.5,
        color: isActive ? katinatGold : Colors.grey[300],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final currencyFormat = NumberFormat("#,###", "vi_VN");

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Lịch sử đặt hàng")),
        body: const Center(child: Text("Vui lòng đăng nhập để xem lịch sử.")),
      );
    }

    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: katinatDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Lịch sử đặt hàng",
          style: TextStyle(color: katinatDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: katinatDark));
          }

          var docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text("Bạn chưa có đơn hàng nào", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                ],
              ),
            );
          }

          docs.sort((a, b) {
            Timestamp? timeA = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            Timestamp? timeB = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            if (timeA == null || timeB == null) return 0;
            return timeB.compareTo(timeA);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              String orderId = docs[index].id.toUpperCase().substring(0, 8); 
              String status = data['status'] ?? 'Đang xử lý'; 
              
              // --- ĐÃ FIX TỔNG TIỀN TƯƠNG TỰ BÊN ADMIN ---
              int total = 0;
              if (data['total'] != null) {
                total = (data['total'] as num).toInt();
              } else if (data['items'] != null) {
                List itemsList = data['items'];
                for (var item in itemsList) {
                  int price = (item['price'] as num?)?.toInt() ?? 0;
                  int quantity = (item['quantity'] as num?)?.toInt() ?? 1;
                  total += (price * quantity);
                }
              }
              // ---------------------------------------------

              Timestamp? ts = data['timestamp'] as Timestamp?;
              String dateStr = "Đang cập nhật";
              if (ts != null) {
                dateStr = DateFormat('HH:mm - dd/MM/yyyy').format(ts.toDate());
              }

              List<dynamic> items = data['items'] ?? [];
              String itemsPreview = items.map((item) {
                String name = item['name'] ?? 'Món';
                int qty = item['quantity'] ?? 1;
                return "$qty x $name";
              }).join(", ");
              
              if (itemsPreview.isEmpty) itemsPreview = "Chi tiết đơn hàng đang cập nhật...";

              Color statusColor = Colors.orange;
              if (status == 'Đang pha chế') statusColor = Colors.purple;
              if (status == 'Đang giao hàng') statusColor = Colors.blue;
              if (status == 'Đã giao') statusColor = Colors.green;
              if (status == 'Đã hủy') statusColor = Colors.red;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Đơn #$orderId", style: TextStyle(fontWeight: FontWeight.w900, color: katinatDark, fontSize: 15)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 16, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Text(dateStr, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        itemsPreview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: katinatDark.withOpacity(0.8), fontSize: 14, height: 1.4),
                      ),
                      
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1, color: Color(0xFFEEEEEE)),
                      ),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Tổng tiền:", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                          Text(
                            "${currencyFormat.format(total)}đ",
                            style: TextStyle(fontWeight: FontWeight.bold, color: katinatGold, fontSize: 16),
                          ),
                        ],
                      ),
                      
                      _buildOrderTimeline(status),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}