import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 
import 'login_screen.dart'; 
import 'profile_screen.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart'; 
import 'store_selection_sheet.dart'; 
import 'qr_screen.dart'; 
import 'store_list_screen.dart'; 
import 'support_screen.dart'; // <--- ĐÃ THÊM IMPORT MÀN HÌNH HỖ TRỢ

class KatinatOrderScreen extends StatefulWidget {
  const KatinatOrderScreen({super.key});

  @override
  State<KatinatOrderScreen> createState() => _KatinatOrderScreenState();
}

class _KatinatOrderScreenState extends State<KatinatOrderScreen> {
  // --- VARIABLES ---
  final Color katinatDark = const Color(0xFF1A3C40); 
  final Color katinatGold = const Color(0xFFB09777); 
  final currencyFormat = NumberFormat("#,###", "vi_VN");

  int _selectedCategoryIndex = 0; 
  int _deliveryMode = 0; 
  String _selectedStoreName = "";
  String _searchQuery = ""; 
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _categories = [
    {'id': 'promotion', 'name': 'Ưu đãi', 'icon': Icons.local_offer},
    {'id': 'new', 'name': 'Món mới', 'icon': Icons.new_releases},
    {'id': 'bestseller', 'name': 'Best Seller', 'icon': Icons.star},
    {'id': 'coffee', 'name': 'Cà phê', 'icon': Icons.coffee},
    {'id': 'milktea', 'name': 'Trà sữa', 'icon': Icons.local_drink},
    {'id': 'fruittea', 'name': 'Trà trái cây', 'icon': Icons.emoji_food_beverage},
    {'id': 'iceblended', 'name': 'Đá xay', 'icon': Icons.ac_unit},
  ];

  final List<Map<String, dynamic>> _menuItems = [
    {'icon': Icons.home, 'label': 'Trang chủ'},
    {'icon': Icons.local_drink, 'label': 'Đặt nước'},
    {'icon': Icons.qr_code_scanner, 'label': 'QR Code'},
    {'icon': Icons.store, 'label': 'Cửa hàng'},
    {'icon': Icons.person, 'label': 'Tài khoản'},
    {'icon': Icons.help_outline, 'label': 'Hỗ trợ'}, // Nút Hỗ trợ
    {'icon': Icons.confirmation_number_outlined, 'label': 'Ưu đãi'},
    {'icon': Icons.star_border, 'label': 'Membership'},
    {'icon': Icons.share, 'label': 'Giới thiệu'},
    {'icon': Icons.settings_outlined, 'label': 'Cài đặt'},
  ];

  String removeDiacritics(String str) {
    var withDiacritics = 'áàảãạâấầẩẫậăắằẳẵặéèẻẽẹêếềểễệóòỏõọôốồổỗộơớờởỡợúùủũụưứừửữựíìỉĩịýỳỷỹỵđ';
    var withoutDiacritics = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeooooooooooooooooouuuuuuuuuuuiiiiiyyyyyd';
    for (int i = 0; i < withDiacritics.length; i++) str = str.replaceAll(withDiacritics[i], withoutDiacritics[i]);
    return str;
  }

  void _jumpToCategory(String categoryId) {
    int index = _categories.indexWhere((cat) => cat['id'] == categoryId);
    if (index != -1) {
      setState(() {
        _selectedCategoryIndex = index;
        _searchQuery = ""; 
        _searchController.clear();
      });
    }
  }

  // --- LOGIC ĐIỀU HƯỚNG ---
  void _handleMenuPress(String label) {
    if (label == 'Cửa hàng') {
      Navigator.push(
        context, 
        MaterialPageRoute(builder: (context) => const StoreListScreen())
      );
      return;
    }

    if (label == 'QR Code') {
      Navigator.push(
        context, 
        MaterialPageRoute(builder: (context) => const QRScreen())
      );
      return;
    }

    if (label == 'Trang chủ') {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }

    if (label == 'Đặt nước') {
      return;
    }

    // --- ĐÃ THÊM LOGIC CHUYỂN TRANG HỖ TRỢ ---
    if (label == 'Hỗ trợ') {
      Navigator.push(
        context, 
        MaterialPageRoute(builder: (context) => const SupportScreen())
      );
      return;
    }

    if (label == 'Tài khoản') {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
      } else {
        _showLoginDialog();
      }
      return;
    } 

    Navigator.push(context, MaterialPageRoute(builder: (context) => Scaffold(
      appBar: AppBar(title: Text(label), backgroundColor: katinatDark, foregroundColor: Colors.white),
      body: Center(child: Text("Màn hình $label", style: TextStyle(fontSize: 20, color: katinatDark))),
    )));
  }

  void _showLoginDialog() {
    showDialog(context: context, builder: (context) => AlertDialog(
      title: Text("YÊU CẦU ĐĂNG NHẬP", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: katinatDark, fontSize: 16)),
      content: const Text("Bạn cần đăng nhập để xem thông tin tài khoản"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("HỦY BỎ", style: TextStyle(color: Colors.grey))),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: katinatDark), onPressed: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginScreen())); }, child: const Text("ĐĂNG NHẬP", style: TextStyle(color: Colors.white))),
      ],
    ));
  }

  // --- UI BUILDER ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Column(
                  children: [
                    _buildSearchAndToggle(),
                    if (_deliveryMode == 1 && _selectedStoreName.isNotEmpty)
                      Container(width: double.infinity, color: const Color(0xFFFFF8E1), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Row(children: [Icon(Icons.store, size: 16, color: katinatDark), const SizedBox(width: 8), Expanded(child: Text("Đang chọn: $_selectedStoreName", style: TextStyle(color: katinatDark, fontWeight: FontWeight.bold, fontSize: 12)))])),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_searchQuery.isEmpty) _buildSideMenu(), 
                          Expanded(child: _buildProductGrid()), 
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80), 
            ],
          ),
          Positioned(bottom: 90, left: 0, right: 0, child: Center(child: _buildCartButton())),
          _buildFooterMenu(),
        ],
      ),
    );
  }

  Widget _buildHeader() => ClipPath(clipper: KatinatArchClipper(), child: Container(height: 120, width: double.infinity, color: katinatDark, alignment: Alignment.topCenter, padding: const EdgeInsets.only(top: 50), child: const Text("KITANAT", style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 3))));
  
  Widget _buildSearchAndToggle() { return Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(16, 24, 16, 16), child: Column(children: [SizedBox(height: 45, child: Row(children: [Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.grey.shade200)), child: Row(children: [const Icon(Icons.search, color: Colors.grey, size: 20), const SizedBox(width: 8), Expanded(child: TextField(controller: _searchController, onChanged: (val) => setState(() => _searchQuery = val), decoration: const InputDecoration(hintText: "Tìm món...", hintStyle: TextStyle(fontSize: 13, color: Colors.grey), border: InputBorder.none, contentPadding: EdgeInsets.only(bottom: 5)))), if (_searchQuery.isNotEmpty) GestureDetector(onTap: () => setState(() { _searchQuery = ""; _searchController.clear(); }), child: const Icon(Icons.close, color: Colors.grey, size: 18))]))), const SizedBox(width: 8), Container(width: 170, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(25)), child: Row(children: [_buildToggleBtn("Giao hàng", 0), _buildToggleBtn("Đến lấy", 1)]))])), const SizedBox(height: 12), SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: _categories.map((cat) => _buildFilterChip(cat['name'], cat['id'])).toList()))])); }
  Widget _buildToggleBtn(String text, int index) { bool isSelected = _deliveryMode == index; return Expanded(child: GestureDetector(onTap: () async { setState(() => _deliveryMode = index); if (index == 1) { final result = await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => const StoreSelectionSheet()); if (result != null) { setState(() => _selectedStoreName = result.toString()); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đã chọn: $_selectedStoreName"))); } } else { setState(() => _selectedStoreName = ""); } }, child: AnimatedContainer(duration: const Duration(milliseconds: 200), alignment: Alignment.center, decoration: BoxDecoration(color: isSelected ? katinatDark : Colors.transparent, borderRadius: BorderRadius.circular(22)), child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.grey[600]))))); }
  Widget _buildFilterChip(String text, String id) { bool isSelected = _categories[_selectedCategoryIndex]['id'] == id; return GestureDetector(onTap: () => _jumpToCategory(id), child: Container(margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: isSelected ? katinatDark : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: isSelected ? katinatDark : Colors.grey.shade300)), child: Text(text, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black54, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)))); }
  Widget _buildSideMenu() { return Container(width: 80, color: Colors.white, child: ListView.builder(padding: EdgeInsets.zero, itemCount: _categories.length, itemBuilder: (context, index) { bool isSelected = _selectedCategoryIndex == index; return InkWell(onTap: () => setState(() { _selectedCategoryIndex = index; _searchQuery = ""; _searchController.clear(); }), child: Container(padding: const EdgeInsets.symmetric(vertical: 16), decoration: BoxDecoration(color: isSelected ? Colors.white : const Color(0xFFF5F5F5), border: isSelected ? Border(left: BorderSide(color: katinatDark, width: 4)) : null), child: Column(children: [Icon(_categories[index]['icon'], color: isSelected ? katinatDark : Colors.grey, size: 24), const SizedBox(height: 4), Text(_categories[index]['name'], textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? katinatDark : Colors.grey))]))); })); }
  Widget _buildProductGrid() { Query query = FirebaseFirestore.instance.collection('products'); if (_searchQuery.isEmpty) query = query.where('categoryId', isEqualTo: _categories[_selectedCategoryIndex]['id']); return Container(color: Colors.white, padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_searchQuery.isNotEmpty ? "KẾT QUẢ: \"$_searchQuery\"" : _categories[_selectedCategoryIndex]['name'].toString().toUpperCase(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: katinatDark)), const SizedBox(height: 10), Expanded(child: StreamBuilder<QuerySnapshot>(stream: query.snapshots(), builder: (context, snapshot) { if (!snapshot.hasData) return const Center(child: CircularProgressIndicator()); var data = snapshot.data!.docs; if (_searchQuery.isNotEmpty) { String key = removeDiacritics(_searchQuery.toLowerCase()); data = data.where((doc) { var item = doc.data() as Map<String, dynamic>; return removeDiacritics((item['name']??'').toString().toLowerCase()).contains(key); }).toList(); } if (data.isEmpty) return const Center(child: Text("Không tìm thấy món nào")); return GridView.builder(padding: const EdgeInsets.only(bottom: 80), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.7, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: data.length, itemBuilder: (ctx, idx) => _buildProductItem(data[idx].data() as Map<String, dynamic>)); }))])); }
  Widget _buildProductItem(Map<String, dynamic> p) { String img = p['img']??''; bool net = img.contains('http'); return InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p))), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]), child: Column(children: [Expanded(flex: 6, child: Stack(children: [ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(12)), child: Container(width: double.infinity, color: const Color(0xFFF9F9F9), child: net ? CachedNetworkImage(imageUrl: img, fit: BoxFit.contain) : Image.asset(img, fit: BoxFit.contain))), if (p['tag'] != null && p['tag'] != '') Positioned(top: 8, right: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFC5A880), borderRadius: BorderRadius.circular(4)), child: Text(p['tag'], style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))))])), Expanded(flex: 4, child: Padding(padding: const EdgeInsets.all(8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(p['name']??'', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("${currencyFormat.format(p['price']??0)}đ", style: TextStyle(fontWeight: FontWeight.bold, color: katinatDark, fontSize: 14)), Icon(Icons.add_circle_outline, color: katinatDark, size: 22)])])))]))); }
  Widget _buildCartButton() { final u = FirebaseAuth.instance.currentUser; return StreamBuilder<QuerySnapshot>(stream: (u!=null) ? FirebaseFirestore.instance.collection('users').doc(u.uid).collection('cart').snapshots() : const Stream.empty(), builder: (context, snap) { int t = 0; if (snap.hasData) for (var d in snap.data!.docs) t += (d['quantity'] as int? ?? 1); return SizedBox(height: 45, width: 140, child: FloatingActionButton.extended(heroTag: "btnCart", backgroundColor: katinatDark, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())), icon: Stack(clipBehavior: Clip.none, children: [const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 20), if (t>0) Positioned(right: -8, top: -8, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: Text('$t', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))))]), label: const Text("Giỏ hàng", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))); }); }

  Widget _buildFooterMenu() {
    return DraggableScrollableSheet(
      initialChildSize: 0.12, minChildSize: 0.12, maxChildSize: 0.45,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(color: katinatDark, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, -2))]),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(children: [
              const SizedBox(height: 10), Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(10))), const SizedBox(height: 5), const Text("Vuốt lên để mở Menu", style: TextStyle(color: Colors.white70, fontSize: 10)), const SizedBox(height: 10),
              
              GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10), shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, childAspectRatio: 0.8, mainAxisSpacing: 10, crossAxisSpacing: 4),
                itemCount: _menuItems.length,
                itemBuilder: (ctx, idx) {
                  bool isSelected = _menuItems[idx]['label'] == 'Đặt nước';
                  Color itemColor = isSelected ? katinatGold : Colors.white;
                  
                  return InkWell(
                    onTap: () => _handleMenuPress(_menuItems[idx]['label']),
                    child: Column(children: [
                      Icon(_menuItems[idx]['icon'], color: itemColor, size: 28),
                      const SizedBox(height: 4),
                      Text(_menuItems[idx]['label'], textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10, color: itemColor, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))
                    ])
                  );
                }
              ),
              const SizedBox(height: 20)
            ]),
          ),
        );
      },
    );
  }
}
class KatinatArchClipper extends CustomClipper<Path> { @override Path getClip(Size size) { var path = Path(); path.lineTo(0, size.height - 25); path.quadraticBezierTo(size.width / 2, size.height + 25, size.width, size.height - 25); path.lineTo(size.width, 0); path.close(); return path; } @override bool shouldReclip(CustomClipper<Path> oldClipper) => false; }