import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF9F9F9);

  int _currentStep = 0;
  bool _isLoading = false;
  bool _isResending = false; 

  String _verificationId = ""; 

  final _phoneController = TextEditingController();
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());

  // --- LOGIC BƯỚC 1: GỬI SMS ---
  void _sendSms() async {
    String phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.length < 10 || phone.length > 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đúng số điện thoại (10-11 số)"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    String internationalPhone = phone;
    if (phone.startsWith('0')) {
      internationalPhone = '+84${phone.substring(1)}';
    }

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: internationalPhone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          setState(() {
            _isLoading = false;
            _currentStep = 2; 
          });
        },
        verificationFailed: (FirebaseAuthException e) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Lỗi gửi SMS: ${e.message}"), backgroundColor: Colors.red),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
            _currentStep = 1; 
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Đã gửi mã OTP qua SMS!"), backgroundColor: Colors.green),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi hệ thống: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // --- LOGIC GỬI LẠI SMS ---
  void _resendSms() {
    setState(() => _isResending = true); 
    for (var controller in _otpControllers) {
      controller.clear();
    }
    _sendSms();
    setState(() => _isResending = false); 
  }

  // --- LOGIC BƯỚC 2: XÁC THỰC MÃ OTP ---
  void _verifyOtp() async {
    String otp = _otpControllers.map((c) => c.text).join();
    if (otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đủ 6 số OTP"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: otp,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      setState(() {
        _isLoading = false;
        _currentStep = 2; // Qua bước 3
      });

    } on FirebaseAuthException {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Mã OTP không chính xác hoặc đã hết hạn!"), backgroundColor: Colors.red),
      );
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // --- LOGIC BƯỚC 3 (ĐÃ SỬA CHUẨN FIREBASE): GỬI LINK RESET VÀO EMAIL ---
  void _sendResetEmail() async {
    setState(() => _isLoading = true);

    try {
      // Tìm Email của khách hàng dựa vào Số điện thoại trong Firestore
      var query = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: _phoneController.text.trim())
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        String userEmail = query.docs.first.data()['email'];

        // Dùng chuẩn Firebase gửi link vào Email
        await FirebaseAuth.instance.sendPasswordResetEmail(email: userEmail);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Thành công! Vui lòng kiểm tra hộp thư $userEmail để tạo mật khẩu mới."), 
            backgroundColor: Colors.green, 
            duration: const Duration(seconds: 4)
          ),
        );

        // Đăng xuất tài khoản SĐT ra để không bị kẹt phiên
        await FirebaseAuth.instance.signOut();
        Navigator.pop(context);

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Không tìm thấy tài khoản nào liên kết với SĐT này!"), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  // --- UI GIAO DIỆN ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: katinatDark, size: 20),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--); 
            } else {
              Navigator.pop(context); 
            }
          },
        ),
        title: Text(
          _currentStep == 0 ? "QUÊN MẬT KHẨU" 
          : _currentStep == 1 ? "XÁC THỰC OTP" 
          : "GỬI LIÊN KẾT BẢO MẬT", // Đã đổi Tiêu đề
          style: TextStyle(color: katinatDark, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _buildCurrentStepView(),
        ),
      ),
    );
  }

  Widget _buildCurrentStepView() {
    switch (_currentStep) {
      case 0: return _buildStep1Phone();
      case 1: return _buildStep2OTP();
      case 2: return _buildStep3ResetEmail();
      default: return const SizedBox();
    }
  }

  Widget _buildStep1Phone() {
    return Padding(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Icon(Icons.lock_reset_rounded, size: 80, color: katinatGold.withOpacity(0.5)),
          const SizedBox(height: 20),
          Text(
            "Vui lòng nhập số điện thoại đã đăng ký.\nChúng tôi sẽ gửi mã OTP để xác thực.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 40),
          
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            maxLength: 11,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
            decoration: InputDecoration(
              counterText: "", 
              hintText: "Nhập số điện thoại",
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.normal),
              prefixIcon: Icon(Icons.phone_android, color: katinatDark),
              filled: true,
              fillColor: bgGrey,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          
          const Spacer(),
          _buildActionButton(
            text: "GỬI MÃ SMS", 
            onPressed: _sendSms
          ),
        ],
      ),
    );
  }

  Widget _buildStep2OTP() {
    return Padding(
      key: const ValueKey(2),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Text(
            "Mã xác thực đã được gửi đến số\n${_phoneController.text}",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 40),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              return SizedBox(
                width: 45, height: 55,
                child: TextField(
                  controller: _otpControllers[index],
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: katinatDark),
                  decoration: InputDecoration(
                    counterText: "",
                    filled: true,
                    fillColor: bgGrey,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: katinatDark, width: 2)),
                  ),
                  onChanged: (value) {
                    if (value.isNotEmpty && index < 5) FocusScope.of(context).nextFocus();
                    if (value.isEmpty && index > 0) FocusScope.of(context).previousFocus();
                  },
                ),
              );
            }),
          ),
          
          const SizedBox(height: 30),
          TextButton(
            onPressed: _isResending ? null : _resendSms, 
            child: _isResending 
              ? SizedBox(
                  height: 20, width: 20, 
                  child: CircularProgressIndicator(color: katinatGold, strokeWidth: 2)
                )
              : Text(
                  "Chưa nhận được mã? Gửi lại", 
                  style: TextStyle(color: katinatGold, fontWeight: FontWeight.bold)
                ),
          ),

          const Spacer(),
          _buildActionButton(
            text: "XÁC NHẬN OTP", 
            onPressed: _verifyOtp
          ),
        ],
      ),
    );
  }

  // --- UI BƯỚC 3 ĐÃ SỬA ĐỔI ---
  Widget _buildStep3ResetEmail() {
    return Padding(
      key: const ValueKey(3),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Icon(Icons.mark_email_read_rounded, size: 80, color: katinatGold.withOpacity(0.5)),
          const SizedBox(height: 20),
          Text(
            "Xác thực OTP thành công!\n\nDo quy định bảo mật hệ thống, chúng tôi sẽ gửi một liên kết đổi mật khẩu an toàn đến Email đăng ký của bạn.",
            textAlign: TextAlign.center,
            style: TextStyle(color: katinatDark, fontSize: 15, height: 1.5),
          ),
          
          const Spacer(),
          _buildActionButton(
            text: "GỬI LINK VÀO EMAIL", 
            onPressed: _sendResetEmail
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({required String text, required VoidCallback onPressed}) {
    return SizedBox(
      width: double.infinity, height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: katinatDark, 
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 5,
          shadowColor: katinatDark.withOpacity(0.4),
        ),
        onPressed: _isLoading ? null : onPressed,
        child: _isLoading 
          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1)),
      ),
    );
  }
}