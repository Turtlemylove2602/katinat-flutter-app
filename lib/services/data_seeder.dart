import 'package:cloud_firestore/cloud_firestore.dart';

// --- 1. HÀM TẠO DANH SÁCH CỬA HÀNG (BRANCHES) ---
Future<void> seedKatinatBranches() async {
  final CollectionReference branches = FirebaseFirestore.instance.collection('branches');

  // Danh sách dữ liệu cửa hàng
  final List<Map<String, String>> data = [
    {
      "name": "KATINAT Đồng Khởi - Quận 1",
      "address": "91 Đồng Khởi, Phường Bến Nghé, Quận 1, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Crescent Residence 2",
      "address": "107 Tôn Dật Tiên, Phú Mỹ Hưng, Quận 7, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Biên Hòa - Đồng Khởi",
      "address": "277 Đồng Khởi, Tân Mai, TP. Biên Hòa, Đồng Nai",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Bình Dương",
      "address": "50 Bạch Đằng, Phú Cường, Thủ Dầu Một, Bình Dương",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Tạ Quang Bửu",
      "address": "815 Tạ Quang Bửu, Phường 5, Quận 8, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Lê Đại Hành",
      "address": "29 Lê Đại Hành, Phường 13, Quận 11, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Nguyễn Thị Thập",
      "address": "398 Nguyễn Thị Thập, Tân Quy, Quận 7, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
    {
      "name": "KATINAT Phan Văn Trị",
      "address": "288 Phan Văn Trị, Phường 10, Gò Vấp, TP. HCM",
      "img": "https://images.foody.vn/res/g113/1126867/prof/s576x330/foody-upload-api-foody-mobile-hm-220222105128.jpg"
    },
  ];

  WriteBatch batch = FirebaseFirestore.instance.batch();

  for (var branch in data) {
    // Dùng tên làm ID để tránh trùng lặp khi chạy nhiều lần
    String docId = branch["name"]!; 
    var docRef = branches.doc(docId); 
    batch.set(docRef, branch, SetOptions(merge: true));
  }

  await batch.commit();
  print("✅ Đã đồng bộ danh sách Cửa hàng (Branches)!");
}

// --- 2. HÀM TẠO DANH SÁCH KHUYẾN MÃI (VOUCHERS) ---
Future<void> seedVouchers() async {
  final CollectionReference vouchers = FirebaseFirestore.instance.collection('vouchers');

  // Danh sách dữ liệu Voucher
  final List<Map<String, dynamic>> voucherData = [
    {
      "code": "FREESHIP",
      "title": "Freeship 15k",
      "description": "Giảm phí vận chuyển cho mọi đơn hàng",
      "discountAmount": 15000,
      "type": "shipping", 
      "minOrder": 50000   
    },
    {
      "code": "GIAM20K",
      "title": "Giảm 20k",
      "description": "Giảm trực tiếp 20k cho đơn từ 100k",
      "discountAmount": 20000,
      "type": "order",
      "minOrder": 100000
    },
    {
      "code": "KATINAT50",
      "title": "Giảm 50% Tối đa 30k",
      "description": "Ưu đãi đặc biệt cho thành viên mới",
      "discountAmount": 30000,
      "type": "order",
      "minOrder": 0
    },
    {
      "code": "MUA1TANG1",
      "title": "Mua 1 Tặng 1",
      "description": "Áp dụng cho dòng Trà Sữa",
      "discountAmount": 0,
      "type": "promo",
      "minOrder": 55000
    },
  ];

  WriteBatch batch = FirebaseFirestore.instance.batch();

  for (var v in voucherData) {
    // Dùng mã code làm ID để không bị trùng
    var docRef = vouchers.doc(v['code'] as String);
    batch.set(docRef, v, SetOptions(merge: true));
  }

  await batch.commit();
  print("✅ Đã đồng bộ danh sách Khuyến mãi (Vouchers)!");
}