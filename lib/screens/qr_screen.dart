import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class QRScreen extends StatefulWidget {
  const QRScreen({super.key});

  @override
  State<QRScreen> createState() => _QRScreenState();
}

class _QRScreenState extends State<QRScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  
  bool _isShowData = false;
  bool _isLoading = true;
  String _rawData = "";
  String _label = "Thông tin";
  int _points = 0; // BIẾN LƯU ĐIỂM

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      
      if (doc.exists && doc.data() != null) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        // 1. LẤY SĐT
        if (data.containsKey('phone') && data['phone'] != null && data['phone'].toString().isNotEmpty) {
          setState(() {
            _rawData = data['phone'];
            _label = "Số điện thoại";
          });
        } else {
          setState(() {
            _rawData = user.email ?? "User";
            _label = "Email đăng ký";
          });
        }

        // 2. LẤY ĐIỂM
        if (data.containsKey('points')) {
          setState(() {
            _points = data['points'];
          });
        }
      } else {
        setState(() {
          _rawData = user.email ?? "User";
          _label = "Email đăng ký";
        });
      }
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String displayString = _rawData;
    if (!_isShowData && _rawData.isNotEmpty) {
      if (_rawData.length > 6 && !_rawData.contains('@')) {
        displayString = "${_rawData.substring(0, 3)}****${_rawData.substring(_rawData.length - 3)}";
      } else if (_rawData.contains('@')) {
        int atIndex = _rawData.indexOf('@');
        if (atIndex > 2) displayString = "${_rawData.substring(0, 2)}***${_rawData.substring(atIndex)}";
      }
    }

    return Scaffold(
      backgroundColor: katinatDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("MÃ THÀNH VIÊN", style: TextStyle(color: katinatGold, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2)),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.white))
        : Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: MediaQuery.of(context).size.width * 0.85,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          child: Column(
                            children: [
                              // --- ĐÃ ĐỔI TÊN THÀNH KITANAT ---
                              Text("KITANAT", style: TextStyle(color: katinatDark, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 3)),
                              const SizedBox(height: 4),
                              
                              // HIỂN THỊ ĐIỂM KAT Ở ĐÂY
                              Container(
                                margin: const EdgeInsets.only(bottom: 15),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                decoration: BoxDecoration(
                                  color: katinatGold.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20)
                                ),
                                child: Text("$_points KAT", style: TextStyle(color: katinatDark, fontSize: 16, fontWeight: FontWeight.w900)),
                              ),
                              
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  border: Border.all(color: katinatGold, width: 2),
                                  borderRadius: BorderRadius.circular(12)
                                ),
                                child: QrImageView(
                                  data: _rawData,
                                  version: QrVersions.auto,
                                  size: 200,
                                  backgroundColor: Colors.white,
                                  foregroundColor: katinatDark,
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ĐƯỜNG CẮT (DASHED LINE)
                        Stack(
                          children: [
                            SizedBox(
                              height: 24,
                              child: Row(
                                children: List.generate(20, (index) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: Container(height: 1, color: Colors.grey[300]),
                                  ),
                                )),
                              ),
                            ),
                            Positioned(left: -12, top: -12, child: Container(height: 24, width: 24, decoration: BoxDecoration(color: katinatDark, shape: BoxShape.circle))),
                            Positioned(right: -12, top: -12, child: Container(height: 24, width: 24, decoration: BoxDecoration(color: katinatDark, shape: BoxShape.circle))),
                          ],
                        ),

                        // PHẦN DƯỚI
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
                          child: Column(
                            children: [
                              Text("Đưa mã này cho nhân viên để tích điểm", style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                              const SizedBox(height: 15),
                              
                              GestureDetector(
                                onTap: () => setState(() => _isShowData = !_isShowData),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  decoration: BoxDecoration(color: const Color(0xFFF9F9F9), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(_label.toUpperCase(), style: TextStyle(color: Colors.grey[400], fontSize: 9, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 2),
                                          Text(displayString, style: TextStyle(color: katinatDark, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                        ],
                                      ),
                                      const SizedBox(width: 20),
                                      Icon(_isShowData ? Icons.visibility : Icons.visibility_off, color: katinatGold, size: 22)
                                    ],
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  const Text("Tăng độ sáng màn hình để quét dễ hơn", style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ),
    );
  }
}