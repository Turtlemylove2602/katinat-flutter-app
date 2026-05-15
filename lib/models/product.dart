class Product {
  final String id;
  final String categoryId; // Cần thêm cái này để lọc danh mục
  final String name;
  final double price;
  final double oldPrice;   // Cần thêm cái này
  final String imageUrl;
  final String tag;        // Cần thêm cái này (HOT, NEW, -13%...)

  Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    this.oldPrice = 0, // Mặc định là 0
    required this.imageUrl,
    this.tag = '',     // Mặc định là rỗng
  });

  // Hàm chuyển đổi từ dữ liệu Firebase (Map) sang Product (Object)
  factory Product.fromMap(Map<String, dynamic> data, String documentId) {
    return Product(
      id: documentId,
      categoryId: data['categoryId'] ?? '',
      name: data['name'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      oldPrice: (data['old_price'] ?? 0).toDouble(),
      imageUrl: data['img'] ?? '',
      tag: data['tag'] ?? '',
    );
  }
}