import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class AdminStatisticsScreen extends StatefulWidget {
  const AdminStatisticsScreen({super.key});

  @override
  State<AdminStatisticsScreen> createState() => _AdminStatisticsScreenState();
}

class _AdminStatisticsScreenState extends State<AdminStatisticsScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF2F2F7);

  // --- HÀM XUẤT BÁO CÁO EXCEL (CSV) ---
  Future<void> _exportToExcel(List<QueryDocumentSnapshot> docs) async {
    try {
      // 1. Tạo nội dung file CSV. 
      // Ký tự \uFEFF là BOM (Byte Order Mark) bắt buộc phải có để Excel không bị lỗi font Tiếng Việt
      String csvData = '\uFEFF';
      csvData += "Mã Đơn,Ngày Đặt,Trạng Thái,Tổng Tiền (VNĐ)\n";

      int totalMonthRevenue = 0;
      DateTime now = DateTime.now();
      int orderCount = 0;

      // 2. Quét qua dữ liệu để lọc đơn của tháng này
      for (var doc in docs) {
        var data = doc.data() as Map<String, dynamic>;
        String status = data['status'] ?? '';
        Timestamp? ts = data['timestamp'] as Timestamp?;
        
        if (ts == null) continue;
        DateTime date = ts.toDate();

        // Chỉ xuất báo cáo các đơn ĐÃ GIAO trong THÁNG HIỆN TẠI
        if (date.month == now.month && date.year == now.year && status == 'Đã giao') {
          String orderId = doc.id.toUpperCase().substring(0, 8);
          String dateStr = DateFormat('HH:mm dd/MM/yyyy').format(date);
          
          int total = 0;
          if (data['total'] != null) {
            total = (data['total'] as num).toInt();
          } else if (data['items'] != null) {
            for (var item in (data['items'] as List)) {
              int price = (item['price'] as num?)?.toInt() ?? 0;
              int qty = (item['quantity'] as num?)?.toInt() ?? 1;
              total += (price * qty);
            }
          }
          
          totalMonthRevenue += total;
          orderCount++;
          
          // Nối dữ liệu vào file
          csvData += "$orderId,$dateStr,$status,$total\n";
        }
      }

      // Thêm dòng Tổng kết ở cuối file
      csvData += "\n,,,TỔNG SỐ ĐƠN:,$orderCount\n";
      csvData += ",,,TỔNG DOANH THU THÁNG ${now.month}:,$totalMonthRevenue\n";

      // 3. Tạo file tạm trong bộ nhớ điện thoại
      final directory = await getTemporaryDirectory();
      final path = "${directory.path}/DoanhThu_Thang${now.month}_Katinat.csv";
      final file = File(path);
      await file.writeAsString(csvData);

      // 4. Mở bảng Chia sẻ (Zalo, Drive, Save to Files...)
      if (mounted) {
        await Share.shareXFiles(
          [XFile(path)], 
          text: 'Báo cáo doanh thu Katinat tháng ${now.month}/${now.year}'
        );
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi xuất file: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collectionGroup('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: katinatGold));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Chưa có dữ liệu thống kê", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          var docs = snapshot.data!.docs.toList(); // Đưa danh sách Docs ra biến để truyền vào hàm Xuất Excel

          int dailyRevenue = 0;
          int weeklyRevenue = 0;
          int monthlyRevenue = 0;
          int totalRevenue = 0;

          int totalOrders = 0;
          int successOrders = 0;
          int canceledOrders = 0;

          DateTime now = DateTime.now();

          for (var doc in docs) {
            var data = doc.data() as Map<String, dynamic>;
            String status = data['status'] ?? '';
            
            int total = 0;
            if (data['total'] != null) {
              total = (data['total'] as num).toInt();
            } else if (data['items'] != null) {
              List items = data['items'];
              for (var item in items) {
                int price = (item['price'] as num?)?.toInt() ?? 0;
                int quantity = (item['quantity'] as num?)?.toInt() ?? 1;
                total += (price * quantity);
              }
            }

            Timestamp? ts = data['timestamp'] as Timestamp?;
            if (ts == null) continue; 

            DateTime orderDate = ts.toDate();
            totalOrders++;

            if (status == 'Đã hủy') {
              canceledOrders++;
            } else if (status == 'Đã giao') {
              successOrders++;
              totalRevenue += total;

              if (orderDate.year == now.year && orderDate.month == now.month && orderDate.day == now.day) {
                dailyRevenue += total;
              }

              if (orderDate.year == now.year && orderDate.month == now.month) {
                monthlyRevenue += total;
              }

              if (now.difference(orderDate).inDays <= 7) {
                weeklyRevenue += total;
              }
            }
          }

          final currency = NumberFormat("#,###", "vi_VN");

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                // --- ĐÃ THÊM: NÚT XUẤT EXCEL NGAY CẠNH TIÊU ĐỀ ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("BÁO CÁO DOANH THU", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.black87)),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700], // Màu xanh Excel
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.file_download_rounded, color: Colors.white, size: 18),
                      label: const Text("Xuất Excel", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      onPressed: () => _exportToExcel(docs), // Gọi hàm xuất báo cáo
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildRevenueCard(
                  title: "DOANH THU HÔM NAY",
                  amount: "${currency.format(dailyRevenue)}đ",
                  icon: Icons.monetization_on_rounded,
                  color: katinatDark,
                  textColor: katinatGold,
                  isLarge: true,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildRevenueCard(
                        title: "7 NGÀY QUA",
                        amount: "${currency.format(weeklyRevenue)}đ",
                        icon: Icons.date_range_rounded,
                        color: Colors.white,
                        textColor: katinatDark,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildRevenueCard(
                        title: "THÁNG ${now.month}/${now.year}",
                        amount: "${currency.format(monthlyRevenue)}đ",
                        icon: Icons.calendar_month_rounded,
                        color: Colors.white,
                        textColor: katinatDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildRevenueCard(
                  title: "TỔNG DOANH THU TOÀN THỜI GIAN",
                  amount: "${currency.format(totalRevenue)}đ",
                  icon: Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  textColor: Colors.green[700]!,
                ),

                const SizedBox(height: 30),
                const Text("TỔNG QUAN ĐƠN HÀNG", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.black87)),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                  child: Column(
                    children: [
                      _buildStatRow("Tổng số đơn đã đặt", totalOrders.toString(), Colors.black87),
                      const Divider(height: 30),
                      _buildStatRow("Đơn giao thành công", successOrders.toString(), Colors.green),
                      const Divider(height: 30),
                      _buildStatRow("Đơn đã hủy", canceledOrders.toString(), Colors.red),
                    ],
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRevenueCard({required String title, required String amount, required IconData icon, required Color color, required Color textColor, bool isLarge = false}) {
    return Container(
      padding: EdgeInsets.all(isLarge ? 24 : 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: isLarge ? Colors.white70 : Colors.grey[500], size: isLarge ? 28 : 20),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(color: isLarge ? Colors.white70 : Colors.grey[600], fontSize: isLarge ? 14 : 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            ],
          ),
          SizedBox(height: isLarge ? 16 : 12),
          Text(
            amount,
            style: TextStyle(color: textColor, fontSize: isLarge ? 32 : 20, fontWeight: FontWeight.w900),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black54)),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: valueColor)),
      ],
    );
  }
}