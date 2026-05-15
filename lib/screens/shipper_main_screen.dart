import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'login_screen.dart';

class ShipperMainScreen extends StatefulWidget {
  const ShipperMainScreen({super.key});

  @override
  State<ShipperMainScreen> createState() => _ShipperMainScreenState();
}

class _ShipperMainScreenState extends State<ShipperMainScreen> {
  final Color shipperOrange = const Color(0xFFE65100); // Màu cam giao hàng
  final Color bgGrey = const Color(0xFFF2F2F7);

  // Shipper chỉ được quyền đổi qua lại 3 trạng thái này
  final List<String> _shipperStatusList = [
    'Đang pha chế', // Chờ lấy hàng
    'Đang giao hàng', // Đang chạy xe trên đường
    'Đã giao' // Giao thành công
  ];

  Future<void> _updateOrderStatus(DocumentReference docRef, String newStatus) async {
    try {
      await docRef.update({'status': newStatus});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã cập nhật trạng thái thành: $newStatus'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  Color _getStatusColor(String status) {
    if (status == 'Đang pha chế') return Colors.purple;
    if (status == 'Đang giao hàng') return Colors.blue;
    if (status == 'Đã giao') return Colors.green;
    return Colors.grey;
  }

  Future<void> _shipperLogout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: shipperOrange,
        foregroundColor: Colors.white,
        title: const Text("ỨNG DỤNG TÀI XẾ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1)),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _shipperLogout)
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collectionGroup('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: shipperOrange));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Không có đơn hàng nào cần giao.", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          // Lọc chỉ lấy những đơn hàng Shipper cần quan tâm
          var docs = snapshot.data!.docs.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            String status = data['status'] ?? '';
            // Chỉ hiện đơn đang chờ giao hoặc đang giao
            return status == 'Đang pha chế' || status == 'Đang giao hàng';
          }).toList();

          if (docs.isEmpty) {
            return const Center(child: Text("Tuyệt vời! Không còn đơn hàng nào tồn đọng.", style: TextStyle(fontSize: 16, color: Colors.green)));
          }

          // Sắp xếp đơn cũ nhất lên đầu (Đơn nào đặt trước thì phải ưu tiên giao trước)
          docs.sort((a, b) {
            Timestamp? timeA = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            Timestamp? timeB = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            if (timeA == null || timeB == null) return 0;
            return timeA.compareTo(timeB); 
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var doc = docs[index];
              var data = doc.data() as Map<String, dynamic>;
              
              String currentStatus = data['status'] ?? 'Đang pha chế';
              String orderId = doc.id.toUpperCase().substring(0, 8);
              int total = data['total'] ?? 0;
              if (data['total'] == null && data['items'] != null) {
                for (var item in (data['items'] as List)) {
                  int price = (item['price'] as num?)?.toInt() ?? 0;
                  int qty = (item['quantity'] as num?)?.toInt() ?? 1;
                  total += (price * qty);
                }
              }

              String userId = doc.reference.parent.parent?.id ?? '';

              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Đơn hàng
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Đơn #$orderId", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          Text("${NumberFormat("#,###", "vi_VN").format(total)}đ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: shipperOrange)),
                        ],
                      ),
                      const Divider(height: 24),
                      
                      // Thông tin Khách hàng để giao
                      FutureBuilder<DocumentSnapshot?>(
                        future: userId.isNotEmpty ? FirebaseFirestore.instance.collection('users').doc(userId).get() : Future.value(null),
                        builder: (context, userSnapshot) {
                          String customerName = "Khách hàng";
                          String phone = "Đang tải số điện thoại...";

                          if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
                            var userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                            if (userData != null) {
                              customerName = userData['name'] ?? userData['email']?.toString().split('@')[0] ?? "Khách hàng";
                              phone = userData['phone'] ?? "Khách không để lại SĐT";
                            }
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 16, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(customerName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.phone, size: 16, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Text(phone, style: const TextStyle(fontSize: 15, color: Colors.blue, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ],
                          );
                        }
                      ),
                      
                      const SizedBox(height: 16),
                      // Dropdown cho Tài xế cập nhật trạng thái
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: _getStatusColor(currentStatus).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _getStatusColor(currentStatus), width: 1.5)
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _shipperStatusList.contains(currentStatus) ? currentStatus : 'Đang pha chế',
                            icon: Icon(Icons.delivery_dining, color: _getStatusColor(currentStatus)),
                            style: TextStyle(color: _getStatusColor(currentStatus), fontWeight: FontWeight.bold, fontSize: 16),
                            items: _shipperStatusList.map((String value) {
                              return DropdownMenuItem<String>(value: value, child: Text(value));
                            }).toList(),
                            onChanged: (newValue) {
                              if (newValue != null && newValue != currentStatus) {
                                _updateOrderStatus(doc.reference, newValue);
                              }
                            },
                          ),
                        ),
                      ),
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