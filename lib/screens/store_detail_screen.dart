import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'katinat_order_screen.dart'; // Để chuyển sang đặt món

class StoreDetailScreen extends StatelessWidget {
  final Map<String, dynamic> storeData;

  const StoreDetailScreen({super.key, required this.storeData});

  // Màu sắc chủ đạo
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);

  // Hàm mở bản đồ
  Future<void> _openMap(BuildContext context, String address) async {
    if (address.isEmpty) return;
    final Uri googleUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(address)}');
    try {
      if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(googleUrl, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Không thể mở bản đồ lúc này")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String imgUrl = storeData['img'] ?? '';
    bool isNet = imgUrl.contains('http');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: katinatDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          storeData['name'] ?? "Chi tiết cửa hàng",
          style: TextStyle(
              color: katinatDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.favorite_border, color: katinatDark),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đã thêm vào yêu thích")));
            },
          )
        ],
      ),
      // Stack để nút Đặt hàng luôn nổi ở dưới
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100), // Chừa chỗ cho nút dưới
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. ẢNH CỬA HÀNG (HERO IMAGE)
                Container(
                  height: 250,
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: isNet
                        ? CachedNetworkImage(
                            imageUrl: imgUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => _placeholderImage(),
                          )
                        : Image.asset(
                            "assets/images/store_placeholder.jpg",
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholderImage(),
                          ),
                  ),
                ),

                // 2. THÔNG TIN CHÍNH
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "KATINAT Coffee & Tea",
                            style: TextStyle(
                                color: katinatGold,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1),
                          ),
                          Text(
                            "Cách đây ${storeData['distance'] ?? 0}km",
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        storeData['address'] ?? "Địa chỉ đang cập nhật",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: katinatDark,
                            height: 1.3),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.access_time_filled,
                              size: 16, color: katinatGold),
                          const SizedBox(width: 6),
                          Text(
                            "Mở cửa: ${storeData['openTime']} - ${storeData['closeTime']}",
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[800],
                                fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          Text(
                            "Đang mở cửa", // Logic này có thể làm động sau
                            style: TextStyle(
                                color: Colors.green[700],
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          )
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(thickness: 1, height: 1, color: Color(0xFFEEEEEE)),

                // 3. CÁC NÚT HÀNH ĐỘNG (LIST OPTIONS)
                _buildActionItem(
                  icon: Icons.directions,
                  text: "Chỉ đường đến đây",
                  onTap: () => _openMap(context, storeData['address'] ?? ''),
                ),
                _buildDivider(),
                _buildActionItem(
                  icon: Icons.favorite_border,
                  text: "Thêm vào danh sách yêu thích",
                  onTap: () {},
                ),
                _buildDivider(),
                _buildActionItem(
                  icon: Icons.share_outlined,
                  text: "Chia sẻ với bạn bè",
                  onTap: () {},
                ),
                _buildDivider(),
                _buildActionItem(
                  icon: Icons.phone_outlined,
                  text: "Liên hệ cửa hàng",
                  onTap: () {},
                ),
                const Divider(thickness: 1, height: 1, color: Color(0xFFEEEEEE)),
                
                const SizedBox(height: 20),
                // Phần mô tả thêm hoặc đánh giá (Placeholder)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Không gian thoáng mát, phù hợp làm việc và gặp gỡ bạn bè. Phục vụ các loại trà và cà phê đậm chất Katinat.",
                    style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.5),
                  ),
                )
              ],
            ),
          ),

          // 4. NÚT ĐẶT HÀNG (STICKY BOTTOM)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, -5))
                ],
              ),
              child: SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    // Chuyển sang trang đặt món
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const KatinatOrderScreen()));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: katinatGold,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    elevation: 5,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        "ĐẶT SẢN PHẨM",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "(Tự đến lấy tại cửa hàng này)",
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      color: Colors.grey[200],
      child: Icon(Icons.store, size: 60, color: Colors.grey[400]),
    );
  }

  Widget _buildActionItem(
      {required IconData icon,
      required String text,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: katinatDark, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: katinatDark),
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.only(left: 56), // Thụt vào để thẳng hàng chữ
      child: Divider(height: 1, color: Color(0xFFF0F0F0)),
    );
  }
}