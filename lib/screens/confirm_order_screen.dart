import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // <--- ĐÃ THÊM IMPORT THƯ VIỆN THÔNG BÁO

import 'product_detail_screen.dart';
import 'katinat_order_screen.dart';

class ConfirmOrderScreen extends StatefulWidget {
  final double totalAmount;

  const ConfirmOrderScreen({super.key, required this.totalAmount});

  @override
  State<ConfirmOrderScreen> createState() => _ConfirmOrderScreenState();
}

class _ConfirmOrderScreenState extends State<ConfirmOrderScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color accentGold = const Color(0xFFA67C52);
  final Color bgGrey = const Color(0xFFF5F5F5);
  final currencyFormat = NumberFormat("#,###", "vi_VN");

  int _selectedPayment = 0;
  int _deliveryMethod = 0; 
  
  final TextEditingController _addressController = TextEditingController();
  bool _isLoadingLocation = false;

  Map<String, dynamic>? _selectedVoucher; 
  double _discountAmount = 0; 

  // --- CẤU HÌNH ZALOPAY SANDBOX ---
  final String zpAppId = "2553";
  final String zpKey1 = "PcY4iZIKFCIdgZvA6ueMcMHHUbRLYjPL";
  final String zpEndpoint = "https://sb-openapi.zalopay.vn/v2/create";

  @override
  void initState() {
    super.initState();
    _addressController.text = "Chưa có địa chỉ";
  }

  void _applyVoucher(Map<String, dynamic> voucher) {
    double minOrder = (voucher['minOrder'] ?? 0).toDouble();
    if (widget.totalAmount < minOrder) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đơn hàng phải từ ${currencyFormat.format(minOrder)}đ để dùng mã này!"), backgroundColor: Colors.red));
      return;
    }
    if (voucher['type'] == 'shipping' && _deliveryMethod == 1) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mã Freeship không áp dụng cho đơn Đến lấy!"), backgroundColor: Colors.orange));
      return;
    }
    setState(() {
      if (_selectedVoucher != null && _selectedVoucher!['code'] == voucher['code']) {
        _selectedVoucher = null;
        _discountAmount = 0;
      } else {
        _selectedVoucher = voucher;
        _discountAmount = (voucher['discountAmount'] ?? 0).toDouble();
      }
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Vui lòng bật GPS';
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Quyền vị trí bị từ chối';
      }
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        setState(() {
          _addressController.text = "${place.street}, ${place.subAdministrativeArea}, ${place.administrativeArea}";
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    } finally {
      if(mounted) setState(() => _isLoadingLocation = false);
    }
  }

  void _showDeliveryMethodSheet() { showModalBottomSheet(context: context, backgroundColor: Colors.transparent, isScrollControlled: true, builder: (BuildContext context) { return StatefulBuilder(builder: (BuildContext context, StateSetter setSheetState) { return Container(height: 350, decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))), child: Column(children: [const SizedBox(height: 12), Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))), Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), child: Row(children: [IconButton(icon: const Icon(Icons.close, color: Colors.black54), onPressed: () => Navigator.pop(context)), Expanded(child: Text("Hình thức giao hàng", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: katinatDark))), const SizedBox(width: 48)])), const Divider(height: 1, color: Color(0xFFEEEEEE)), const SizedBox(height: 20), Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 24), child: const Text("Chọn loại đơn hàng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), const SizedBox(height: 12), _buildRadioOption(title: "Đến lấy", value: 1, groupValue: _deliveryMethod, icon: Icons.storefront_outlined, onChanged: (val) { setSheetState(() => _deliveryMethod = val); setState(() => _deliveryMethod = val); Future.delayed(const Duration(milliseconds: 200), () => Navigator.pop(context)); }), _buildRadioOption(title: "Giao hàng", value: 0, groupValue: _deliveryMethod, icon: Icons.delivery_dining_outlined, onChanged: (val) { setSheetState(() => _deliveryMethod = val); setState(() => _deliveryMethod = val); Future.delayed(const Duration(milliseconds: 200), () => Navigator.pop(context)); })])); }); }); }
  void _showAddressSelectionSheet() { showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (context) { return StatefulBuilder(builder: (BuildContext context, StateSetter setSheetState) { return FractionallySizedBox(heightFactor: 0.9, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), child: Row(children: [IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)), Expanded(child: Text("Nhập địa chỉ", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: katinatDark))), const SizedBox(width: 48)])), const Divider(height: 1), Padding(padding: const EdgeInsets.all(16.0), child: Row(children: [Expanded(child: Container(height: 45, padding: const EdgeInsets.only(left: 16), decoration: BoxDecoration(color: Colors.grey[100], border: Border.all(color: Colors.grey.shade300), borderRadius: const BorderRadius.horizontal(left: Radius.circular(8))), alignment: Alignment.centerLeft, child: const TextField(decoration: InputDecoration(hintText: "Nhập địa chỉ tìm kiếm", border: InputBorder.none, hintStyle: TextStyle(fontSize: 14, color: Colors.grey), contentPadding: EdgeInsets.only(bottom: 12))))), Container(height: 45, width: 45, decoration: BoxDecoration(color: katinatDark, borderRadius: const BorderRadius.horizontal(right: Radius.circular(8))), child: const Icon(Icons.search, color: Colors.white, size: 20))])), Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [const Text("Từ bản đồ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 10), _buildAddressOptionIcon(Icons.near_me, _isLoadingLocation ? "Đang định vị..." : "Địa chỉ của bạn", () { _getCurrentLocation(); }, isLoading: _isLoadingLocation), _buildAddressOptionIcon(Icons.location_on_outlined, "Chọn trên bản đồ", () {}, isMapOption: true), const SizedBox(height: 20), const Text("Địa chỉ đã lưu", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 10), _buildAddressOptionIcon(Icons.add, "Thêm địa chỉ mới", () {})]))])); }); }); }
  Widget _buildAddressOptionIcon(IconData icon, String text, VoidCallback onTap, {bool isMapOption = false, bool isLoading = false}) { return InkWell(onTap: isLoading ? null : onTap, child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16), decoration: BoxDecoration(color: isMapOption ? Colors.grey[100] : Colors.transparent, borderRadius: BorderRadius.circular(8)), child: Row(children: [isLoading ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: katinatDark)) : Icon(icon, color: katinatDark, size: 22), const SizedBox(width: 16), Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))), if (isMapOption) const Icon(Icons.chevron_right, color: Colors.grey)]))); }
  Widget _buildRadioOption({required String title, required int value, required int groupValue, required IconData icon, required Function(int) onChanged}) { bool isSelected = value == groupValue; return InkWell(onTap: () => onChanged(value), child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16), color: isSelected ? katinatDark.withOpacity(0.05) : Colors.transparent, child: Row(children: [Icon(icon, color: isSelected ? katinatDark : Colors.grey, size: 24), const SizedBox(width: 16), Expanded(child: Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 16, color: isSelected ? katinatDark : Colors.black87))), Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: isSelected ? katinatDark : Colors.grey[400])]))); }
  Widget _buildVoucherList() { return StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('vouchers').snapshots(), builder: (context, snapshot) { if (!snapshot.hasData) return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())); var vouchers = snapshot.data!.docs; return SizedBox(height: 90, child: ListView.separated(padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal, itemCount: vouchers.length, separatorBuilder: (ctx, index) => const SizedBox(width: 12), itemBuilder: (context, index) { var v = vouchers[index].data() as Map<String, dynamic>; bool isSelected = _selectedVoucher != null && _selectedVoucher!['code'] == v['code']; return GestureDetector(onTap: () => _applyVoucher(v), child: Container(width: 220, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isSelected ? const Color(0xFFE0F2F1) : Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: isSelected ? katinatDark : Colors.grey.shade300, width: isSelected ? 1.5 : 1)), child: Row(children: [Container(width: 40, height: 40, decoration: BoxDecoration(color: isSelected ? katinatDark : Colors.grey[100], shape: BoxShape.circle), child: Icon(Icons.confirmation_number_outlined, color: isSelected ? Colors.white : katinatDark, size: 20)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(v['title'] ?? "", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: katinatDark), maxLines: 1, overflow: TextOverflow.ellipsis), Text(v['description'] ?? "", style: TextStyle(fontSize: 11, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis), Text("Mã: ${v['code']}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.blueGrey))])), if (isSelected) Icon(Icons.check_circle, color: katinatDark, size: 18)]))); })); }); }

  @override
  Widget build(BuildContext context) {
    double shippingFee = _deliveryMethod == 1 ? 0 : 30000;
    double totalBeforeDiscount = widget.totalAmount + shippingFee;
    double finalTotal = totalBeforeDiscount - _discountAmount;
    if (finalTotal < 0) finalTotal = 0;

    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text("Xác nhận đơn hàng", style: TextStyle(color: Color(0xFF1A3C40), fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          children: [
            _buildSectionContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(_deliveryMethod == 0 ? "GIAO HÀNG" : "ĐẾN LẤY", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: katinatDark)), GestureDetector(onTap: _showDeliveryMethodSheet, child: Text("Thay đổi", style: TextStyle(fontSize: 13, color: accentGold, fontWeight: FontWeight.bold)))]),
                  const SizedBox(height: 8),
                  if (_deliveryMethod == 0) ...[
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Địa chỉ nhận hàng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), GestureDetector(onTap: _showAddressSelectionSheet, child: Text("Thay đổi", style: TextStyle(fontSize: 13, color: accentGold)))]),
                    const SizedBox(height: 12),
                    TextField(controller: _addressController, readOnly: true, onTap: _showAddressSelectionSheet, decoration: InputDecoration(hintText: "Thêm hướng dẫn giao hàng", hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300))))
                  ] else ...[
                    const Text("Thông tin người nhận", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    FutureBuilder(future: Future.value(FirebaseAuth.instance.currentUser?.displayName ?? "Khách hàng"), builder: (context, snapshot) => Text(snapshot.data.toString(), style: const TextStyle(fontSize: 14))),
                    const SizedBox(height: 12),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(8)), child: const Row(children: [Icon(Icons.access_time_filled, color: Colors.orange, size: 20), SizedBox(width: 8), Text("Thời gian nhận: Ngay bây giờ", style: TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold, fontSize: 13))]))
                  ]
                ],
              ),
            ),
            _buildSectionContainer(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_deliveryMethod == 0 ? "Cửa hàng giao hàng" : "Cửa hàng nhận món", style: const TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.bold)), const SizedBox(height: 4), const Text("Vui lòng chọn cửa hàng", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold))]), Icon(Icons.keyboard_arrow_down, color: katinatDark)])),
            _buildCartSummary(),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: _buildHeaderRow("Ưu đãi & Voucher", "Xem thêm")), _buildVoucherList(), const SizedBox(height: 16)]),
            Container(margin: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: Colors.grey.shade200, width: 1))), child: ExpansionTile(initiallyExpanded: true, title: Text("Phương thức thanh toán", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: katinatDark)), iconColor: katinatDark, children: [_buildPaymentOption(0, "Ví ZaloPay", "https://cdn.haitrieu.com/wp-content/uploads/2022/10/Logo-ZaloPay-Square.png"), _buildPaymentOption(1, "Ví MoMo", "https://upload.wikimedia.org/wikipedia/vi/f/fe/MoMo_Logo.png"), _buildPaymentOption(2, "Thẻ ATM / Internet Banking", "https://cdn.icons-png.flaticon.com/512/2534/2534196.png"), _buildPaymentOption(3, "Thanh toán tiền mặt", "https://cdn-icons-png.flaticon.com/512/2489/2489756.png")])),
            _buildSectionContainer(child: Column(children: [_buildPriceRow("Tổng cộng", widget.totalAmount, isBold: false), const SizedBox(height: 8), _buildPriceRow("Phí giao hàng", shippingFee, isBold: false), if (_selectedVoucher != null) ...[const SizedBox(height: 8), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Khuyến mãi (${_selectedVoucher!['code']})", style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.w600)), Text("-${currencyFormat.format(_discountAmount)}đ", style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold))])], const Divider(height: 24), _buildPriceRow("Tổng thanh toán", finalTotal, isBold: true, fontSize: 18)])),
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Align(alignment: Alignment.centerLeft, child: Text("KHÔNG THỂ BỎ QUA*", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: katinatDark)))),
            _buildUpsellGrid(),
          ],
        ),
      ),
      bottomNavigationBar: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))]), child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Tổng tiền", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)), Text("${currencyFormat.format(finalTotal)}đ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: katinatDark))]), const SizedBox(height: 12), SizedBox(width: double.infinity, height: 50, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: accentGold, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0), onPressed: () => _handlePayment(finalTotal), child: const Text("ĐẶT HÀNG", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))))]))),
    );
  }

  // --- BỘ LỌC XỬ LÝ THANH TOÁN ---
  void _handlePayment(double finalTotal) async {
    if (_selectedPayment == 0) {
      await _createZaloPayOrder(finalTotal);
    } else {
      _placeOrderAndSaveFirebase(finalTotal);
    }
  }

  // --- HÀM 1: GỌI API ZALOPAY BẰNG HMAC-SHA256 ---
  Future<void> _createZaloPayOrder(double amount) async {
    String appTransId = DateFormat('yyMMdd_HHmmss').format(DateTime.now()) + Random().nextInt(1000).toString();
    String appUser = FirebaseAuth.instance.currentUser?.displayName ?? "KatinatUser";
    String appTime = DateTime.now().millisecondsSinceEpoch.toString();
    String amountStr = amount.round().toString();
    String embedData = "{}";
    String item = "[]";

    String dataToMac = "$zpAppId|$appTransId|$appUser|$amountStr|$appTime|$embedData|$item";
    var hmac = Hmac(sha256, utf8.encode(zpKey1));
    String mac = hmac.convert(utf8.encode(dataToMac)).toString();

    Map<String, String> body = {
      "app_id": zpAppId,
      "app_trans_id": appTransId,
      "app_user": appUser,
      "app_time": appTime,
      "amount": amountStr,
      "item": item,
      "description": "Katinat - Thanh toán đơn hàng #$appTransId",
      "embed_data": embedData,
      "bank_code": "", 
      "mac": mac,
    };

    try {
      var response = await http.post(
        Uri.parse(zpEndpoint),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: body,
      );

      var resData = jsonDecode(response.body);

      if (resData['return_code'] == 1) {
        String orderUrl = resData['order_url'];
        
        if (!await launchUrl(Uri.parse(orderUrl), mode: LaunchMode.externalApplication)) {
          throw 'Không thể mở ZaloPay';
        }

        _placeOrderAndSaveFirebase(amount);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi ZaloPay: ${resData['return_message']}")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Không thể kết nối ZaloPay: $e")));
    }
  }

  // --- HÀM 2: LƯU ĐƠN VÀO FIREBASE VÀ HẸN GIỜ THÔNG BÁO ---
  void _placeOrderAndSaveFirebase(double finalTotal) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    var cartCollection = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('cart');
    var cartSnapshot = await cartCollection.get();

    if (cartSnapshot.docs.isEmpty) return; 

    List<Map<String, dynamic>> orderItems = cartSnapshot.docs.map((doc) => doc.data()).toList();

    WriteBatch batch = FirebaseFirestore.instance.batch();

    // Sinh mã đơn hàng mới
    DocumentReference newOrderRef = FirebaseFirestore.instance.collection('orders').doc();
    String orderId = newOrderRef.id.toUpperCase().substring(0, 8); // Lấy 8 ký tự đầu

    batch.set(newOrderRef, {
      'userId': user.uid,
      'userName': user.displayName ?? "Khách hàng",
      'userEmail': user.email ?? "",
      'items': orderItems,
      'totalAmount': finalTotal,
      'status': 'Đang xử lý',
      'timestamp': FieldValue.serverTimestamp(),
      'paymentMethod': _selectedPayment == 0 ? "ZaloPay" : "Khác",
      'deliveryMethod': _deliveryMethod == 0 ? "Giao hàng" : "Đến lấy",
      'deliveryAddress': _addressController.text,
      'voucherCode': _selectedVoucher?['code'] ?? "",
      'discountAmount': _discountAmount,
    });

    DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    batch.set(userRef, {
      'points': FieldValue.increment(2)
    }, SetOptions(merge: true));

    for (var doc in cartSnapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đặt hàng thành công! Bạn nhận được +2 KAT"), backgroundColor: Colors.green)
    );

    // --- BÍ THUẬT: HẸN GIỜ BẮN THÔNG BÁO TRONG 5 GIÂY NỮA ---
    Future.delayed(const Duration(seconds: 5), () {
      _showFakeNotification(orderId);
    });

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  // --- HÀM TẠO THÔNG BÁO GIẢ LẬP NHƯ THẬT 100% ---
  // --- HÀM TẠO THÔNG BÁO GIẢ LẬP NHƯ THẬT 100% (ĐÃ FIX LỖI) ---
  Future<void> _showFakeNotification(String orderId) async {
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    
    const AndroidNotificationDetails androidNotificationDetails = AndroidNotificationDetails(
      'katinat_channel_id', 
      'Katinat Notifications', 
      channelDescription: 'Thông báo trạng thái đơn hàng',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher', 
    );
    
    const NotificationDetails notificationDetails = NotificationDetails(android: androidNotificationDetails);
    
    // --- ĐÃ FIX: Thêm định danh tham số (id, title, body, notificationDetails) ---
    await flutterLocalNotificationsPlugin.show(
      id: 0, 
      title: 'Đơn hàng #$orderId đang được xử lý! 🛵', 
      body: 'Katinat đã nhận đơn của bạn và đang pha chế nhé. Chờ xíu nha!', 
      notificationDetails: notificationDetails,
    );
  }

  // --- CÁC WIDGET CON DƯỚI NÀY GIỮ NGUYÊN HOÀN TOÀN CỦA BẠN ---
  Widget _buildCartSummary() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).collection('cart').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox();
        final cartItems = snapshot.data!.docs;
        return _buildSectionContainer(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Tóm tắt đơn hàng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: katinatDark)), GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const KatinatOrderScreen())), child: Text("Thêm món", style: TextStyle(color: accentGold, fontSize: 13, fontWeight: FontWeight.bold)))]), const SizedBox(height: 4), const Text("Lưu ý: Ứng dụng chưa đáp ứng đơn hàng trên 12 ly.", style: TextStyle(fontSize: 11, color: Colors.grey)), const SizedBox(height: 12), ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: cartItems.length, itemBuilder: (context, index) { var item = cartItems[index].data() as Map<String, dynamic>; List<dynamic> options = item['options'] ?? []; double unitPrice = (item['price'] ?? 0) / (item['quantity'] ?? 1); return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [GestureDetector(onTap: () { Map<String, dynamic> productData = {'id': item['productId'], 'name': item['name'], 'img': item['img'], 'price': unitPrice}; Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailScreen(product: productData))); }, child: ClipRRect(borderRadius: BorderRadius.circular(6), child: item['img'].contains('http') ? CachedNetworkImage(imageUrl: item['img'], width: 60, height: 60, fit: BoxFit.cover) : Image.asset(item['img'], width: 60, height: 60, fit: BoxFit.cover))), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item['name'].toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: katinatDark)), const SizedBox(height: 4), if (options.isNotEmpty) ...options.map((opt) => Text("• $opt", style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.2))).toList(), const SizedBox(height: 6), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("${currencyFormat.format(item['price'])}đ", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.grey.shade300)), child: Text("x${item['quantity']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))])]))])); })]));
      },
    );
  }
  Widget _buildSectionContainer({required Widget child, EdgeInsetsGeometry? padding}) { return Container(margin: const EdgeInsets.only(bottom: 10), padding: padding ?? const EdgeInsets.all(16), color: Colors.white, child: child); }
  Widget _buildHeaderRow(String title, String action) { return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: katinatDark)), Text(action, style: const TextStyle(fontSize: 12, color: Colors.grey))]); }
  Widget _buildPriceRow(String label, double price, {bool isBold = false, double fontSize = 14}) { return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: katinatDark)), Text("${currencyFormat.format(price)}đ", style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: katinatDark))]); }
  Widget _buildPaymentOption(int index, String name, String iconUrl) { return RadioListTile(value: index, groupValue: _selectedPayment, onChanged: (val) => setState(() => _selectedPayment = val!), activeColor: katinatDark, contentPadding: const EdgeInsets.symmetric(horizontal: 8), title: Row(children: [Image.network(iconUrl, width: 24, height: 24, errorBuilder: (_,__,___) => const Icon(Icons.payment, size: 24, color: Colors.blue)), const SizedBox(width: 12), Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))])); }
  Widget _buildUpsellGrid() { return StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('products').limit(4).snapshots(), builder: (context, snapshot) { if (!snapshot.hasData) return const SizedBox(); final docs = snapshot.data!.docs; return GridView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 2.5, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: docs.length, itemBuilder: (context, index) { var item = docs[index].data() as Map<String, dynamic>; return Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)), child: Row(children: [ClipRRect(borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)), child: item['img'].contains('http') ? CachedNetworkImage(imageUrl: item['img'], width: 50, height: double.infinity, fit: BoxFit.cover) : Image.asset(item['img'], width: 50, height: double.infinity, fit: BoxFit.cover)), const SizedBox(width: 8), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item['name'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)), Text("${currencyFormat.format(item['price'])}đ", style: const TextStyle(fontSize: 11, color: Colors.grey))])), const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.add_circle_outline, size: 20, color: Color(0xFF1A3C40))) ])); }); }); }
}