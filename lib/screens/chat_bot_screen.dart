import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController(); 
  final List<Map<String, String>> _messages = [];
  
  bool _isLoading = false;
  bool _isAILearningData = true; 

  late final GenerativeModel _model;
  late final ChatSession _chat;

  final List<String> _quickPrompts = [
    "🤔 Chọn món giúp mình với",
    "🔥 Món nào đang bán chạy?",
    "🎟️ Có mã giảm giá nào không?",
    "📍 Cửa hàng gần nhất ở đâu?",
  ];

  @override
  void initState() {
    super.initState();
    _initializeDynamicAI(); 
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _initializeDynamicAI() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      
      // 1. Quét Menu
      String dynamicMenu = "DANH SÁCH MÓN NƯỚC:\n";
      final productsSnapshot = await FirebaseFirestore.instance.collection('products').get();
      for (var doc in productsSnapshot.docs) {
        final data = doc.data();
        dynamicMenu += "- Món: ${data['name']}, Giá: ${data['price']} VNĐ.\n";
      }

      // 2. Quét Voucher
      String dynamicVouchers = "\nDANH SÁCH VOUCHER:\n";
      final vouchersSnapshot = await FirebaseFirestore.instance.collection('vouchers').get();
      for (var doc in vouchersSnapshot.docs) {
        final data = doc.data();
        dynamicVouchers += "- Mã: ${data['code']} (Giảm ${data['discountAmount']}đ).\n";
      }

      // 3. Quét Sở thích của khách hàng này
      String userFavorites = "\nSỞ THÍCH CỦA KHÁCH: Khách chưa có món yêu thích đặc biệt, hãy gợi ý món Best Seller.\n";
      if (user != null) {
        final favSnap = await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('favorites').get();
        if (favSnap.docs.isNotEmpty) {
          userFavorites = "\nSỞ THÍCH CỦA KHÁCH: Khách hàng này cực kỳ thích uống: ${favSnap.docs.map((d) => d['name']).join(", ")}.\n";
        }
      }

      const apiKey = 'AIzaSyAlAOsumct7IU4bO4ELk6_JedEUeIs6hEM'; 

      // 4. LUẬT CHO AI TỰ ĐỘNG CHỐT ĐƠN
      final promptContext = Content.system(
        "Bạn là Katty - nữ nhân viên tư vấn ảo gen Z dễ thương của Katinat. Hãy xưng là 'Katty' và gọi khách là 'bạn'.\n"
        "Bạn có khả năng TỰ ĐỘNG ĐẶT MÓN. Hãy làm theo đúng quy trình sau nếu khách nhờ chọn món:\n"
        "Bước 1: Dựa vào SỞ THÍCH CỦA KHÁCH (hoặc Menu), gợi ý 1 món nước + 1 voucher phù hợp.\n"
        "Bước 2: Hỏi khách xem có đồng ý đặt món đó không và muốn thanh toán bằng Tiền mặt hay ZaloPay.\n"
        "Bước 3: NẾU khách đồng ý, hãy phản hồi báo thành công VÀ BẮT BUỘC chèn đoạn mã bí mật này vào CUỐI CÙNG của tin nhắn:\n"
        "[CHOT_DON|Tên món|Giá|Phương thức thanh toán]\n"
        "Ví dụ: [CHOT_DON|Cà Phê Muối|45000|Tiền mặt] hoặc [CHOT_DON|Trà Đào|50000|ZaloPay]\n\n"
        "DỮ LIỆU:\n$dynamicMenu$dynamicVouchers$userFavorites"
      );

      _model = GenerativeModel(
        model: 'gemini-2.5-flash', 
        apiKey: apiKey,
        systemInstruction: promptContext,
      );

      _chat = _model.startChat();

      setState(() => _isAILearningData = false);
      _sendAutoGreeting(); 
      
    } catch (e) {
      setState(() {
        _isAILearningData = false;
        _messages.add({"role": "bot", "text": "Hệ thống đang bảo trì, bạn quay lại sau nhé!"});
      });
    }
  }

  void _sendAutoGreeting() {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? "bạn";
    if (name.isEmpty) name = "bạn";

    setState(() {
      _messages.add({
        "role": "bot",
        "text": "Chào $name! Katty đây! 💖\nNếu bạn lười suy nghĩ, cứ nói 'Chọn món giúp mình', Katty sẽ tự động đề xuất và lên đơn tận nơi cho bạn luôn nha!"
      });
    });
  }

  // --- HÀM APP TỰ ĐỘNG LÊN ĐƠN LÊN FIREBASE (ĐÃ FIX LỖI ĐỒNG BỘ ADMIN) ---
  Future<void> _autoPlaceOrder(String itemName, int price, String paymentMethod) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('orders')
          .add({
        'userId': user.uid,
        'customerName': user.displayName ?? 'Khách',
        'address': 'Đặt qua trợ lý ảo Katty AI',
        'phone': 'AI Auto Order',
        'paymentMethod': paymentMethod,
        'status': 'Đang xử lý',
        'total': price, // Sửa thành total cho giống Admin
        'isRated': false,
        'timestamp': FieldValue.serverTimestamp(), // Sửa thành timestamp cho giống Admin
        'items': [
          {
            'name': itemName,
            'price': price,
            'quantity': 1,
            'options': ['AI tự động chọn']
          }
        ]
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✨ Katty đã lên đơn thành công! Bạn có thể xem trong Lịch sử đơn hàng.'), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      print("Lỗi tạo đơn: $e");
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "text": text});
      _isLoading = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final response = await _chat.sendMessage(Content.text(text));
      String responseText = response.text ?? "Xin lỗi, mình chưa hiểu ý bạn.";

      // 1. QUÉT TÌM MẬT MÃ CHỐT ĐƠN TỪ AI
      final RegExp orderRegex = RegExp(r'\[CHOT_DON\|(.*?)\|(.*?)\|(.*?)\]');
      final match = orderRegex.firstMatch(responseText);

      if (match != null) {
        String itemName = match.group(1)?.trim() ?? "";
        String priceStr = match.group(2)?.trim() ?? "0";
        String paymentMethod = match.group(3)?.trim() ?? "Tiền mặt";
        
        int price = int.tryParse(priceStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

        // Xóa đoạn mã bí mật khỏi màn hình để khách không thấy
        responseText = responseText.replaceAll(orderRegex, "").trim();

        // Kích hoạt hàm đẩy lên Firebase
        _autoPlaceOrder(itemName, price, paymentMethod);
      }

      setState(() {
        String cleanText = responseText.replaceAll("**", "");
        _messages.add({"role": "bot", "text": cleanText});
      });
      _scrollToBottom();

    } catch (e) {
      setState(() => _messages.add({"role": "bot", "text": "Katty đang bị lỗi mạng một xíu, $e"}));
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB), 
      appBar: AppBar(
        backgroundColor: katinatDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                const CircleAvatar(
                  backgroundImage: NetworkImage("https://cdn-icons-png.flaticon.com/512/4712/4712035.png"), 
                  radius: 18,
                  backgroundColor: Colors.white,
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, border: Border.all(color: katinatDark, width: 2))),
                )
              ],
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Katty - Katinat AI", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text("Trợ lý tự động đặt món", style: TextStyle(fontSize: 11, color: Colors.amber)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_isAILearningData)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: katinatGold),
                    const SizedBox(height: 16),
                    Text("Katty đang học Menu...", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(top: 16, bottom: 20, left: 16, right: 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final isUser = _messages[index]["role"] == "user";
                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isUser) ...[
                            const CircleAvatar(
                              backgroundImage: NetworkImage("https://cdn-icons-png.flaticon.com/512/4712/4712035.png"),
                              radius: 14, backgroundColor: Colors.transparent,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                gradient: isUser ? LinearGradient(colors: [katinatGold, const Color(0xFFC5A880)]) : null,
                                color: isUser ? null : Colors.white,
                                borderRadius: BorderRadius.circular(20).copyWith(
                                  bottomRight: isUser ? const Radius.circular(0) : const Radius.circular(20),
                                  bottomLeft: !isUser ? const Radius.circular(0) : const Radius.circular(20),
                                ),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Text(
                                _messages[index]["text"]!,
                                style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 14, height: 1.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(left: 45, bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Katty đang gõ...", style: TextStyle(color: Colors.grey[500], fontSize: 12, fontStyle: FontStyle.italic)),
              ),
            ),
          
          if (!_isAILearningData && !_isLoading)
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _quickPrompts.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(_quickPrompts[index], style: TextStyle(color: katinatDark, fontSize: 12, fontWeight: FontWeight.bold)),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: katinatGold.withOpacity(0.8), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      onPressed: () => _sendMessage(_quickPrompts[index]),
                    ),
                  );
                },
              ),
            ),
          
          const SizedBox(height: 10),
          
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), 
            decoration: BoxDecoration(
              color: Colors.white, 
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_isAILearningData,
                      decoration: InputDecoration(
                        hintText: _isAILearningData ? "Đang chuẩn bị..." : "Nhắn tin cho Katty...",
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        filled: true,
                        fillColor: const Color(0xFFF2F2F7),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () {
                      if (!_isAILearningData) _sendMessage(_controller.text);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isAILearningData ? Colors.grey : katinatDark,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}