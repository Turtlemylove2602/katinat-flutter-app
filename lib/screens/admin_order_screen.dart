import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF2F2F7);

  final List<String> _statusList = [
    'Đang xử lý',
    'Đang pha chế', 
    'Đang giao hàng',
    'Đã giao',
    'Đã hủy'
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Đang xử lý': return Colors.orange;
      case 'Đang pha chế': return Colors.purple; 
      case 'Đang giao hàng': return Colors.blue;
      case 'Đã giao': return Colors.green;
      case 'Đã hủy': return Colors.red;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: katinatDark,
        foregroundColor: Colors.white,
        title: const Text("QUẢN LÝ ĐƠN HÀNG (ADMIN)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collectionGroup('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: katinatGold));
          }
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("Hiện tại quán chưa có đơn hàng nào.", style: TextStyle(fontSize: 16, color: Colors.grey)),
            );
          }

          var docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            var dataA = a.data() as Map<String, dynamic>;
            var dataB = b.data() as Map<String, dynamic>;

            Timestamp? timeA = dataA['timestamp'] as Timestamp?;
            Timestamp? timeB = dataB['timestamp'] as Timestamp?;

            if (timeA == null && timeB == null) return 0;
            if (timeA == null) return 1;
            if (timeB == null) return -1;

            return timeB.compareTo(timeA); 
          });
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var doc = docs[index];
              var data = doc.data() as Map<String, dynamic>;
              
              String currentStatus = data['status'] ?? 'Đang xử lý';
              String orderId = doc.id.toUpperCase().substring(0, 8); 
              
              // Lấy thêm thông tin quan trọng
              String paymentMethod = data['paymentMethod'] ?? 'Tiền mặt';
              String address = data['address'] ?? 'Khách lấy tại quán';
              List items = data['items'] ?? [];
              
              int total = 0;
              if (data['total'] != null) {
                total = (data['total'] as num).toInt();
              } else if (items.isNotEmpty) {
                for (var item in items) {
                  int price = (item['price'] as num?)?.toInt() ?? 0;
                  int quantity = (item['quantity'] as num?)?.toInt() ?? 1;
                  total += (price * quantity);
                }
              }
              
              String dateStr = "";
              if (data['timestamp'] != null) {
                DateTime date = (data['timestamp'] as Timestamp).toDate();
                dateStr = DateFormat('HH:mm - dd/MM/yyyy').format(date);
              } else {
                dateStr = "Đang cập nhật"; 
              }

              String userId = doc.reference.parent.parent?.id ?? '';

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Đơn #$orderId", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: katinatDark)),
                          Container(
                            height: 35,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: _getStatusColor(currentStatus).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _getStatusColor(currentStatus), width: 1)
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _statusList.contains(currentStatus) ? currentStatus : 'Đang xử lý',
                                icon: Icon(Icons.arrow_drop_down, color: _getStatusColor(currentStatus)),
                                style: TextStyle(color: _getStatusColor(currentStatus), fontWeight: FontWeight.bold, fontSize: 13),
                                items: _statusList.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value),
                                  );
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
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Icon(Icons.calendar_month_outlined, size: 16, color: katinatGold),
                          const SizedBox(width: 8),
                          Text(dateStr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          Icon(Icons.person_outline, size: 16, color: katinatGold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FutureBuilder<DocumentSnapshot?>(
                              future: userId.isNotEmpty 
                                  ? FirebaseFirestore.instance.collection('users').doc(userId).get()
                                  : Future.value(null),
                              builder: (context, userSnapshot) {
                                String customerName = "Khách hàng ẩn danh";
                                
                                if (userSnapshot.connectionState == ConnectionState.waiting) {
                                  return const Text("Đang tải dữ liệu...", style: TextStyle(fontSize: 14, color: Colors.grey, fontStyle: FontStyle.italic));
                                }
                                
                                if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
                                  var userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                                  
                                  if (userData != null) {
                                    if (userData['name'] != null && userData['name'].toString().trim().isNotEmpty) {
                                      customerName = userData['name'];
                                    } else if (userData['email'] != null) {
                                      customerName = userData['email'].toString().split('@')[0];
                                    } else if (userData['phone'] != null) {
                                      customerName = userData['phone'];
                                    }
                                  }
                                }
                                return Text(customerName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87));
                              }
                            ),
                          ),
                        ],
                      ),
                      
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      
                      // =======================================================
                      // PHẦN THÊM MỚI: HIỂN THỊ DANH SÁCH MÓN VÀ THANH TOÁN
                      // =======================================================
                      const Text("Chi tiết đơn hàng:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bgGrey,
                          borderRadius: BorderRadius.circular(10)
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: items.map((item) {
                            String itemName = item['name'] ?? 'Món nước';
                            int qty = (item['quantity'] as num?)?.toInt() ?? 1;
                            int itemPrice = (item['price'] as num?)?.toInt() ?? 0;
                            List options = item['options'] ?? [];

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("${qty}x ", style: TextStyle(fontWeight: FontWeight.w900, color: katinatDark, fontSize: 14)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(itemName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        if (options.isNotEmpty)
                                          Text(options.join(", "), style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic)),
                                      ],
                                    ),
                                  ),
                                  Text("${NumberFormat("#,###", "vi_VN").format(itemPrice * qty)}đ", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Thông tin Giao hàng & Thanh toán
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(child: Text(address, style: TextStyle(fontSize: 13, color: Colors.grey[800]))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.payment_outlined, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text("Thanh toán: $paymentMethod", style: TextStyle(fontSize: 13, color: Colors.grey[800], fontWeight: FontWeight.bold)),
                        ],
                      ),
                      
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      // =======================================================
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Tổng tiền thu khách:", style: TextStyle(color: Colors.grey, fontSize: 14)),
                          Text(
                            "${NumberFormat("#,###", "vi_VN").format(total)}đ", 
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: katinatGold)
                          ),
                        ],
                      )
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