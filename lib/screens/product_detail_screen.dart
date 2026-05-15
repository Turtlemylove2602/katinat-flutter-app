import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'cart_screen.dart'; 

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int quantity = 1;
  final TextEditingController _noteController = TextEditingController(); 
  
  final Color katinatDark = const Color(0xFF1A3C40); 
  final Color accentGold = const Color(0xFFC5A880);
  final Color bgGrey = const Color(0xFFF8F8F8); 
  final Color textGrey = const Color(0xFF666666);

  final currencyFormat = NumberFormat("#,###", "vi_VN");

  String selectedSize = "Vừa (M)";
  String selectedSugar = "100%";
  String selectedIce = "100%";
  Set<String> selectedNotes = {}; 

  Future<void> _addToCart() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để đặt hàng")));
      return;
    }

    double basePrice = (widget.product['price'] ?? 0).toDouble();
    double extraPrice = 0;
    if (selectedSize.contains("Vừa")) extraPrice = 6000;
    if (selectedSize.contains("Lớn")) extraPrice = 10000;
    
    double finalPrice = (basePrice + extraPrice) * quantity;

    List<String> fullNotes = [];
    fullNotes.add("Size: $selectedSize");
    fullNotes.add("Đường: $selectedSugar");
    fullNotes.add("Đá: $selectedIce");
    if (selectedNotes.isNotEmpty) fullNotes.addAll(selectedNotes);
    if (_noteController.text.isNotEmpty) fullNotes.add(_noteController.text);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .add({
        'productId': widget.product['id'] ?? 'unknown',
        'name': widget.product['name'],
        'img': widget.product['img'],
        'price': finalPrice, 
        'quantity': quantity,
        'options': fullNotes, 
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Đã thêm ${widget.product['name']} vào giỏ!"),
        backgroundColor: katinatDark,
      ));
      Navigator.pop(context);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    }
  }

  // =========================================================
  // GIAO DIỆN VIẾT ĐÁNH GIÁ (POPUP)
  // =========================================================
  void _showAddReviewSheet(String productId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để đánh giá!")));
      return;
    }

    int rating = 5; 
    TextEditingController commentController = TextEditingController();

    showModalBottomSheet(
      context: context, 
      isScrollControlled: true, 
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom, 
              left: 20, right: 20, top: 20
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  const SizedBox(height: 16),
                  Text("VIẾT ĐÁNH GIÁ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: katinatDark)),
                  const SizedBox(height: 16),
                  
                  // Chọn sao
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(index < rating ? Icons.star_rounded : Icons.star_outline_rounded, color: Colors.amber, size: 45),
                        onPressed: () => setModalState(() => rating = index + 1),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  
                  // Khung nhập comment
                  TextField(
                    controller: commentController, maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Món này ngon không? Chia sẻ nhé...",
                      filled: true, fillColor: Colors.grey[100],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Nút gửi
                  SizedBox(
                    width: double.infinity, height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: katinatDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: () async {
                         final messenger = ScaffoldMessenger.of(this.context);
                         if (commentController.text.trim().isEmpty) {
                           messenger.showSnackBar(const SnackBar(content: Text('Vui lòng nhập nội dung đánh giá!')));
                           return;
                         }

                         try {
                           await FirebaseFirestore.instance.collection('products').doc(productId).collection('reviews').add({
                             'userId': user.uid,
                             'userName': user.displayName ?? "Khách hàng Katinat",
                             'rating': rating,
                             'comment': commentController.text.trim(),
                             'timestamp': FieldValue.serverTimestamp(),
                           });

                           messenger.showSnackBar(const SnackBar(content: Text('Đã gửi đánh giá thành công!'), backgroundColor: Colors.green));
                           if (ctx.mounted) Navigator.pop(ctx);
                         } catch (e) {
                           messenger.showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
                         }
                      },
                      child: const Text("ĐĂNG BÌNH LUẬN", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    )
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            )
          );
        });
      }
    );
  }

  Widget _buildFavoriteButton() {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, authSnap) {
        if (!authSnap.hasData) {
          return _buildGlassButton(Icons.favorite_border, () {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Vui lòng đăng nhập để yêu thích")));
          });
        }

        String uid = authSnap.data!.uid;
        String productId = widget.product['name'] ?? 'unknown';

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users').doc(uid).collection('favorites').doc(productId).snapshots(),
          builder: (context, favSnap) {
            bool isFavorite = favSnap.hasData && favSnap.data!.exists;

            return GestureDetector(
              onTap: () async {
                final docRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('favorites').doc(productId);
                if (isFavorite) {
                  await docRef.delete(); 
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã bỏ khỏi danh sách yêu thích"), duration: Duration(seconds: 1)));
                } else {
                  await docRef.set(widget.product); 
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã thêm vào danh sách yêu thích"), backgroundColor: Colors.green, duration: Duration(seconds: 1)));
                }
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5)), 
                child: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: isFavorite ? Colors.redAccent : Colors.white, size: 22)
              )
            );
          },
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    String name = widget.product['name'] ?? 'Tên món';
    double price = (widget.product['price'] ?? 0).toDouble();
    String imgUrl = widget.product['img'] ?? '';
    bool isNetworkImage = imgUrl.contains('http');
    final screenHeight = MediaQuery.of(context).size.height;
    // Lấy ID thật của món nước
    String safeProductId = widget.product['id'] ?? widget.product['name'] ?? 'unknown';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0, left: 0, right: 0,
            height: screenHeight * 0.6, 
            child: isNetworkImage
                ? CachedNetworkImage(imageUrl: imgUrl, fit: BoxFit.cover)
                : Image.asset(imgUrl, fit: BoxFit.cover),
          ),

          Positioned(
            top: 50, left: 16, right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGlassButton(Icons.arrow_back, () => Navigator.pop(context)),
                Row(
                  children: [
                    _buildFavoriteButton(), 
                    const SizedBox(width: 12),
                    _buildGlassButton(Icons.shopping_bag_outlined, () {
                       Navigator.push(context, MaterialPageRoute(builder: (context) => const CartScreen()));
                    }),
                  ],
                ),
              ],
            ),
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.55, minChildSize: 0.55, maxChildSize: 0.95,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))]
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 120), 
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: Container(width: 40, height: 5, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                      Text(name, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: katinatDark, height: 1.2)),
                      const SizedBox(height: 8),
                      Text("${currencyFormat.format(price)}đ", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: accentGold)),
                      const SizedBox(height: 24), const Divider(color: Color(0xFFEEEEEE), thickness: 1), const SizedBox(height: 16),

                      _buildSectionTitle("Kích cỡ"), const SizedBox(height: 12),
                      Row(children: [
                        _buildSelectableChip("Nhỏ (S)", selectedSize, (val) => setState(() => selectedSize = val)), const SizedBox(width: 12),
                        _buildSelectableChip("Vừa (M)", selectedSize, (val) => setState(() => selectedSize = val), price: "+6k"), const SizedBox(width: 12),
                        _buildSelectableChip("Lớn (L)", selectedSize, (val) => setState(() => selectedSize = val), price: "+10k"),
                      ]), const SizedBox(height: 24),

                      _buildSectionTitle("Độ ngọt"), const SizedBox(height: 12),
                      Wrap(spacing: 10, runSpacing: 10, children: ["100%", "70%", "50%", "30%", "0%"].map((val) => _buildSelectableChip(val, selectedSugar, (v) => setState(() => selectedSugar = v))).toList()),
                      const SizedBox(height: 24),

                      _buildSectionTitle("Lượng đá"), const SizedBox(height: 12),
                      Wrap(spacing: 10, runSpacing: 10, children: ["100%", "70%", "50%", "30%", "Đá riêng"].map((val) => _buildSelectableChip(val, selectedIce, (v) => setState(() => selectedIce = v))).toList()),
                      const SizedBox(height: 24),

                      _buildSectionTitle("Ghi chú thêm"), const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: ["Ít cà phê", "Ít trà", "Đậm trà", "Không kem sữa", "Ít kem sữa", "Ít chua", "Thêm ngọt", "Nhiều trân châu"].map((note) {
                        bool isSelected = selectedNotes.contains(note);
                        return GestureDetector(
                          onTap: () => setState(() => isSelected ? selectedNotes.remove(note) : selectedNotes.add(note)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(color: isSelected ? katinatDark.withOpacity(0.1) : bgGrey, borderRadius: BorderRadius.circular(20), border: Border.all(color: isSelected ? katinatDark : Colors.transparent, width: 1)),
                            child: Text(note, style: TextStyle(color: isSelected ? katinatDark : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
                          ),
                        );
                      }).toList()),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteController,
                        decoration: InputDecoration(hintText: "Ghi chú khác...", hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14), filled: true, fillColor: bgGrey, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.all(16)), maxLines: 2,
                      ),
                      
                      const SizedBox(height: 30),
                      const Divider(color: Color(0xFFEEEEEE), thickness: 8),
                      const SizedBox(height: 20),

                      // --- GIAO DIỆN PHẦN RATING (KÈM NÚT VIẾT) ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle("Đánh giá từ khách hàng"),
                          TextButton.icon(
                            onPressed: () => _showAddReviewSheet(safeProductId),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text("Viết đánh giá"),
                            style: TextButton.styleFrom(foregroundColor: accentGold, padding: EdgeInsets.zero),
                          )
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Gọi Component Load bình luận ở đây
                      ProductReviewsSection(productId: safeProductId),
                    ],
                  ),
                ),
              );
            },
          ),

          // THANH THANH TOÁN
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -5))]),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(color: bgGrey, borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(children: [
                        _buildQtyBtn(Icons.remove, () { if (quantity > 1) setState(() => quantity--); }), const SizedBox(width: 16),
                        Text("$quantity", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(width: 16),
                        _buildQtyBtn(Icons.add, () { setState(() => quantity++); }),
                      ]),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: katinatDark, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
                        onPressed: _addToCart, 
                        child: Text("Thêm • ${currencyFormat.format(((price + (selectedSize.contains("Vừa") ? 6000 : selectedSize.contains("Lớn") ? 10000 : 0)) * quantity))}đ", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: katinatDark));
  Widget _buildQtyBtn(IconData icon, VoidCallback onTap) => InkWell(onTap: onTap, child: Icon(icon, size: 20, color: katinatDark));
  Widget _buildGlassButton(IconData icon, VoidCallback onTap) => GestureDetector(onTap: onTap, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5)), child: Icon(icon, color: Colors.white, size: 22)));
  Widget _buildSelectableChip(String label, String groupValue, Function(String) onSelect, {String? price}) {
    bool isSelected = label == groupValue;
    return GestureDetector(onTap: () => onSelect(label), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), decoration: BoxDecoration(color: isSelected ? katinatDark : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isSelected ? katinatDark : Colors.grey.shade300, width: 1.5), boxShadow: isSelected ? [BoxShadow(color: katinatDark.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : []), child: Column(children: [Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 14)), if (price != null) Text(price, style: TextStyle(color: isSelected ? Colors.white70 : accentGold, fontSize: 10, fontWeight: FontWeight.bold))])));
  }
}

// ================= WIDGET HIỂN THỊ ĐÁNH GIÁ (RATING) =================
class ProductReviewsSection extends StatelessWidget {
  final String productId;
  const ProductReviewsSection({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .collection('reviews')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        var reviews = snapshot.data!.docs;
        
        if (reviews.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text("Chưa có đánh giá nào.\nHãy là người đầu tiên thưởng thức!", 
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)
              )
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: reviews.length,
          separatorBuilder: (context, index) => const Divider(height: 24, color: Color(0xFFEEEEEE)),
          itemBuilder: (context, index) {
            var review = reviews[index].data() as Map<String, dynamic>;
            int rating = review['rating'] ?? 5;
            
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: const NetworkImage("https://cdn-icons-png.flaticon.com/512/1077/1077114.png"),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(review['userName'] ?? "Khách hàng", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      // Hiển thị số Sao
                      Row(
                        children: List.generate(5, (starIndex) {
                          return Icon(
                            starIndex < rating ? Icons.star_rounded : Icons.star_outline_rounded, 
                            color: Colors.amber, size: 16
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(review['comment'] ?? "", style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),
                    ],
                  ),
                )
              ],
            );
          },
        );
      },
    );
  }
}