import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'login_screen.dart'; 
import 'katinat_order_screen.dart'; 
import 'qr_screen.dart'; 
import 'store_list_screen.dart';
import 'edit_profile_screen.dart'; 
import 'favorite_screen.dart'; 
import 'taste_profile_screen.dart'; 
import 'order_history_screen.dart'; 
import 'support_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatDarker = const Color(0xFF122A2D);
  final Color katinatGold = const Color(0xFFB09777); 
  final Color menuPinkColor = const Color(0xFF1A3C40); 
  
  final List<Map<String, dynamic>> _menuItems = [
    {'icon': Icons.home, 'label': 'Trang chủ'},
    {'icon': Icons.local_drink, 'label': 'Đặt nước'},
    {'icon': Icons.qr_code_scanner, 'label': 'QR Code'},
    {'icon': Icons.store, 'label': 'Cửa hàng'},
    {'icon': Icons.person, 'label': 'Tài khoản'},
    {'icon': Icons.help_outline, 'label': 'Hỗ trợ'},
    {'icon': Icons.confirmation_number_outlined, 'label': 'Ưu đãi'},
    {'icon': Icons.star_border, 'label': 'Membership'},
    {'icon': Icons.share, 'label': 'Giới thiệu'},
    {'icon': Icons.settings_outlined, 'label': 'Cài đặt'},
  ];

  void _handleMenuPress(String label) {
    if (label == 'QR Code') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const QRScreen()));
      return;
    }
    
    if (label == 'Cửa hàng') {
      Navigator.push(
        context, 
        MaterialPageRoute(builder: (context) => const StoreListScreen())
      );
      return;
    }

    if (label == 'Trang chủ') {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    
    if (label == 'Tài khoản') {
      Navigator.pop(context); 
      return;
    }

    if (label == 'Hỗ trợ') {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const SupportScreen()));
      return;
    }

    Widget targetPage;
    switch (label) {
      case 'Đặt nước':
        targetPage = const KatinatOrderScreen();
        break;
      default:
        targetPage = Scaffold(
          appBar: AppBar(title: Text(label), backgroundColor: katinatDark, foregroundColor: Colors.white),
          body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.construction, size: 60, color: katinatDark), const SizedBox(height: 10), Text("Màn hình $label", style: TextStyle(fontSize: 20, color: katinatDark, fontWeight: FontWeight.bold))])),
        );
        break;
    }
    Navigator.push(context, MaterialPageRoute(builder: (context) => targetPage));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? (user?.email != null ? user!.email!.split('@')[0] : "Khách hàng");

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: Stack(
        children: [
          Positioned.fill(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 150),
                child: Column(
                  children: [
                    // HEADER
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                      child: Row(
                        children: [
                          Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: katinatGold, width: 2)), child: const CircleAvatar(radius: 28, backgroundColor: Colors.white, backgroundImage: NetworkImage("https://cdn-icons-png.flaticon.com/512/1077/1077114.png"))),
                          const SizedBox(width: 16),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Xin chào,", style: TextStyle(fontSize: 14, color: Colors.grey[600])), Text(displayName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: katinatDark), maxLines: 1, overflow: TextOverflow.ellipsis)])),
                          InkWell(onTap: () async { await FirebaseAuth.instance.signOut(); if (context.mounted) { Navigator.of(context).popUntil((route) => route.isFirst); Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen())); } }, borderRadius: BorderRadius.circular(20), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(20)), child: const Text("Đăng xuất", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600))))
                        ],
                      ),
                    ),

                    // CARD MEMBER
                    StreamBuilder<DocumentSnapshot>(
                      stream: (user != null) 
                        ? FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots()
                        : const Stream.empty(),
                      builder: (context, snapshot) {
                        int points = 0;

                        if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
                          var data = snapshot.data!.data() as Map<String, dynamic>;
                          points = data['points'] ?? 0;
                        }

                        return Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              width: double.infinity, height: 200,
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFBebaf3), Color(0xFFe9e9f9)]), boxShadow: [BoxShadow(color: const Color(0xFFBebaf3).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))]),
                              child: Stack(children: [
                                Positioned(right: -25, bottom: -25, child: Opacity(opacity: 0.08, child: Icon(Icons.local_cafe, size: 200, color: katinatDark))), 
                                Padding(padding: const EdgeInsets.all(24.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Text("MEMBER", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF5D5D81), letterSpacing: 1)),
                                  const SizedBox(height: 4),
                                  Text("$points KAT", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)), 
                                  const Text("(KAT khả dụng)", style: TextStyle(fontSize: 12, color: Colors.white70)),
                                  const Spacer(),
                                  Text(displayName.toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF5D5D81)))
                                ]))
                              ]),
                            ),
                          ],
                        );
                      }
                    ),

                    const SizedBox(height: 12),
                    // INFO SECTION
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
                      child: Column(children: [
                        Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 14), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Thông tin tài khoản", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: katinatDark)), Icon(Icons.keyboard_arrow_up_rounded, color: Colors.grey[400])])), 
                        Divider(height: 1, color: Colors.grey[100]), 
                        Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10), child: Column(children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _buildLuxuryAccountOption(
                              Icons.edit_note_rounded, 
                              "Chỉnh sửa\ntrang cá nhân",
                              onTap: () async {
                                await Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => const EditProfileScreen())
                                );
                                setState(() {}); 
                              }
                            ), 
                            _buildLuxuryAccountOption(
                              Icons.coffee_rounded, 
                              "Gu của bạn",
                              onTap: () {
                                Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => const TasteProfileScreen())
                                );
                              }
                            ), 
                            _buildLuxuryAccountOption(
                              Icons.favorite_rounded, 
                              "Danh sách\nyêu thích",
                              onTap: () {
                                Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => const FavoriteScreen())
                                );
                              }
                            ), 
                            _buildLuxuryAccountOption(Icons.card_membership_rounded, "Đặc quyền\nhạng thành viên")
                          ]), 
                          const SizedBox(height: 28), 
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _buildLuxuryAccountOption(Icons.confirmation_number_rounded, "Ưu đãi"), 
                            
                            _buildLuxuryAccountOption(
                              Icons.history_rounded, 
                              "Lịch sử\nđặt hàng",
                              onTap: () {
                                Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => const OrderHistoryScreen())
                                );
                              }
                            ),
                              
                            _buildLuxuryAccountOption(Icons.star_rounded, "Đánh giá\nđơn hàng"), 
                            _buildLuxuryAccountOption(Icons.groups_rounded, "Giới thiệu\nbạn bè")
                          ])
                        ]))
                      ]),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
          
          // --- MENU SHEET ---
          DraggableScrollableSheet(
            initialChildSize: 0.13, minChildSize: 0.13, maxChildSize: 0.45,
            builder: (BuildContext context, ScrollController scrollController) {
              return Container(
                decoration: BoxDecoration(color: menuPinkColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, -2))]),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(10))),
                      const SizedBox(height: 5),
                      const Text("MENU", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                      const SizedBox(height: 15),
                      GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16), shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, childAspectRatio: 0.85, mainAxisSpacing: 15, crossAxisSpacing: 10),
                        itemCount: _menuItems.length,
                        itemBuilder: (context, index) {
                          bool isActive = _menuItems[index]['label'] == 'Tài khoản';
                          Color itemColor = isActive ? katinatGold : Colors.white; 
                          
                          return InkWell(
                            onTap: () => _handleMenuPress(_menuItems[index]['label']),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(_menuItems[index]['icon'], color: itemColor, size: 26), const SizedBox(height: 6), Text(_menuItems[index]['label'], textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: itemColor))]),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLuxuryAccountOption(IconData icon, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Container(
          width: 52, height: 52, 
          decoration: BoxDecoration(
            shape: BoxShape.circle, 
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [katinatDark, katinatDarker]), 
            boxShadow: [BoxShadow(color: katinatDark.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
          ), 
          child: Icon(icon, color: Colors.white, size: 24)
        ), 
        const SizedBox(height: 10), 
        SizedBox(
          width: 70, 
          child: Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: katinatDark.withOpacity(0.9), height: 1.2))
        )
      ]),
    );
  }
}