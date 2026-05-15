import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminMenuScreen extends StatefulWidget {
  const AdminMenuScreen({super.key});

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF2F2F7);

  final currency = NumberFormat("#,###", "vi_VN");

  final Map<String, String> _categoryMap = {
    'new': 'Món mới (New)',
    'bestseller': 'Bán chạy (Best Seller)',
    'coffee': 'Cà phê',
    'tea': 'Trà truyền thống',
    'milktea': 'Trà sữa',
    'fruittea': 'Trà trái cây',
    'iceblended': 'Đá xay',
  };

  void _showProductForm([DocumentSnapshot? document]) {
    final bool isEditing = document != null;
    
    final TextEditingController nameController = TextEditingController(text: isEditing ? document['name'] : '');
    final TextEditingController priceController = TextEditingController(text: isEditing ? document['price'].toString() : '');
    
    // --- ĐÃ SỬA: Bỏ chữ assets/images/ mặc định đi, để trống cho dễ dán link ---
    final TextEditingController imgController = TextEditingController(text: isEditing ? document['img'] : '');
    
    String selectedCategory = isEditing ? (document['categoryId'] ?? 'new') : 'new';
    if (!_categoryMap.containsKey(selectedCategory)) {
      _categoryMap[selectedCategory] = selectedCategory.toUpperCase(); 
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom, 
                left: 20, right: 20, top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isEditing ? "CẬP NHẬT MÓN" : "THÊM MÓN MỚI", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: katinatDark)),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: 'Tên món nước', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                    const SizedBox(height: 12),
                    
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Giá tiền (VNĐ)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                    const SizedBox(height: 12),
                    
                    // --- ĐÃ SỬA: Đổi Label để nhắc nhở dán link ảnh mạng ---
                    TextField(
                      controller: imgController,
                      decoration: InputDecoration(
                        labelText: 'Đường dẫn ảnh (Link http:// hoặc https://)', 
                        hintText: 'Dán link ảnh mạng vào đây...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: InputDecoration(labelText: 'Danh mục (Sẽ hiển thị bên app Khách)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                      items: _categoryMap.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key, 
                          child: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                        );
                      }).toList(),
                      onChanged: (val) => setModalState(() => selectedCategory = val!),
                    ),
                    const SizedBox(height: 20),
              
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: katinatDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        onPressed: () async {
                          if (nameController.text.isEmpty || priceController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập tên và giá tiền')));
                            return;
                          }
              
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.of(context).pop(); 
              
                          String productId = isEditing ? document.id : FirebaseFirestore.instance.collection('products').doc().id;

                          Map<String, dynamic> productData = {
                            'id': productId, 
                            'name': nameController.text.trim(),
                            'price': int.tryParse(priceController.text.trim()) ?? 0,
                            'img': imgController.text.trim(),
                            'categoryId': selectedCategory, 
                          };
              
                          try {
                            if (isEditing) {
                              await FirebaseFirestore.instance.collection('products').doc(productId).update(productData);
                              messenger.showSnackBar(const SnackBar(content: Text('Cập nhật thành công!'), backgroundColor: Colors.green));
                            } else {
                              await FirebaseFirestore.instance.collection('products').doc(productId).set(productData);
                              messenger.showSnackBar(const SnackBar(content: Text('Thêm món mới thành công!'), backgroundColor: Colors.green));
                            }
                          } catch (e) {
                            messenger.showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
                          }
                        },
                        child: Text(isEditing ? "LƯU CẬP NHẬT" : "THÊM MÓN", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _deleteProduct(DocumentSnapshot document) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận xóa", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text("Bạn có chắc muốn xóa món '${document['name']}' khỏi Menu không? Khách hàng sẽ không thể nhìn thấy món này nữa."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await document.reference.delete();
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa món!'), backgroundColor: Colors.red));
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.white)),
          ),
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: katinatGold));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Chưa có món nước nào trong Menu."));
          }

          var docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 80),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var doc = docs[index];
              var data = doc.data() as Map<String, dynamic>;

              String imgUrl = data['img'] ?? '';
              bool isNetworkImage = imgUrl.startsWith('http');
              
              String rawCategory = data['categoryId'] ?? 'N/A';
              String displayCategory = _categoryMap[rawCategory] ?? rawCategory;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 60, height: 60,
                      color: Colors.grey[200],
                      child: isNetworkImage
                          ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.broken_image))
                          : Image.asset(imgUrl, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.image, color: Colors.grey)),
                    ),
                  ),
                  title: Text(data['name'] ?? 'Tên món', style: TextStyle(fontWeight: FontWeight.bold, color: katinatDark)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text("${currency.format(data['price'] ?? 0)}đ", style: TextStyle(color: katinatGold, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4)),
                        child: Text(displayCategory, style: TextStyle(fontSize: 11, color: katinatDark, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showProductForm(doc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteProduct(doc),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: katinatDark,
        onPressed: () => _showProductForm(), 
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("THÊM MÓN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}