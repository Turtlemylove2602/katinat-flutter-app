import 'package:flutter/material.dart';

class TasteProfileScreen extends StatefulWidget {
  const TasteProfileScreen({super.key});

  @override
  State<TasteProfileScreen> createState() => _TasteProfileScreenState();
}

class _TasteProfileScreenState extends State<TasteProfileScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);
  final Color bgGrey = const Color(0xFFF9F9F9);

  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Cấu trúc dữ liệu cho các câu hỏi
  final List<Map<String, dynamic>> _questions = [
    {
      'title': 'LOẠI ĐỒ UỐNG MÀ BẠN\nYÊU THÍCH NHẤT?',
      'type': 'grid', // Hiển thị dạng lưới (có icon)
      'options': [
        {'label': 'Cà phê', 'icon': Icons.coffee},
        {'label': 'Đá xay', 'icon': Icons.ac_unit},
        {'label': 'Yogurt', 'icon': Icons.icecream},
        {'label': 'Trà trái cây', 'icon': Icons.local_drink},
        {'label': 'Trà sữa', 'icon': Icons.emoji_food_beverage},
      ]
    },
    {
      'title': 'BẠN BIẾT ĐẾN KATINAT\nQUA ĐÂU?',
      'type': 'grid',
      'options': [
        {'label': 'Facebook', 'icon': Icons.facebook},
        {'label': 'Instagram', 'icon': Icons.camera_alt_outlined},
        {'label': 'TikTok', 'icon': Icons.tiktok},
        {'label': 'Bạn bè, người thân', 'icon': Icons.people_outline},
        {'label': 'Tin tức', 'icon': Icons.article_outlined},
      ]
    },
    {
      'title': 'BẠN THƯỜNG CHỌN\nQUÁN DỰA TRÊN TIÊU CHÍ GÌ?',
      'type': 'list', // Hiển thị dạng danh sách dọc
      'options': [
        {'label': 'Không gian đẹp, thoải mái'},
        {'label': 'Chất lượng sản phẩm (ngon, đa dạng)'},
        {'label': 'Chất lượng dịch vụ (nhân viên nhiệt tình)'},
        {'label': 'Giá cả hợp lý'},
        {'label': 'Chương trình ưu đãi hấp dẫn'},
      ]
    },
    {
      'title': 'BẠN BIẾT ĐẾN\nỨNG DỤNG NÀY TỪ ĐÂU?',
      'type': 'grid',
      'options': [
        {'label': 'Từ cửa hàng KATINAT', 'icon': Icons.storefront},
        {'label': 'Nền tảng mạng xã hội', 'icon': Icons.public},
        {'label': 'Bạn bè giới thiệu', 'icon': Icons.groups_outlined},
      ]
    },
    {
      'title': 'BẠN MONG CHỜ ĐIỀU GÌ NHẤT\nKHI SỬ DỤNG ỨNG DỤNG?',
      'type': 'list',
      'options': [
        {'label': 'Quyền lợi dành riêng cho Thành viên'},
        {'label': 'Thông tin món mới cập nhật liên tục'},
        {'label': 'Sử dụng dịch vụ tiện lợi hơn (Order, Voucher)'},
      ]
    },
    {
      'title': 'HÌNH THỨC LỢI ÍCH BẠN\nMONG MUỐN TỪ KATINAT?',
      'type': 'grid',
      'options': [
        {'label': 'Hoạt động thành viên', 'icon': Icons.emoji_events_outlined},
        {'label': 'Tặng Merchandise', 'icon': Icons.shopping_bag_outlined},
        {'label': 'Thử sản phẩm miễn phí', 'icon': Icons.local_cafe_outlined},
        {'label': 'Chương trình ưu đãi', 'icon': Icons.local_activity_outlined},
        {'label': 'Tích điểm đổi quà', 'icon': Icons.monetization_on_outlined},
      ]
    },
  ];

  // Lưu trữ các câu trả lời (Dùng Set để cho phép chọn nhiều)
  final Map<int, Set<String>> _answers = {};
  final Map<int, TextEditingController> _otherControllers = {};

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _questions.length; i++) {
      _answers[i] = {};
      _otherControllers[i] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (var controller in _otherControllers.values) {
      controller.dispose();
    }
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _questions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      // Xử lý hoàn thành khảo sát (Lưu vào Firebase hoặc chuyển trang)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Cảm ơn bạn đã chia sẻ gu của mình!"),
          backgroundColor: Colors.green,
        )
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressBar(),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Khóa vuốt tay để bắt buộc bấm nút
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemCount: _questions.length,
                itemBuilder: (context, index) {
                  return _buildPageContent(index);
                },
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HEADER (BACK & SKIP) ---
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: katinatDark, size: 22),
            onPressed: () {
              if (_currentPage > 0) {
                _pageController.previousPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Bỏ qua",
              style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 16),
            ),
          )
        ],
      ),
    );
  }

  // --- WIDGET PROGRESS BAR SANG TRỌNG ---
  Widget _buildProgressBar() {
    double progress = (_currentPage + 1) / _questions.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                "0${_currentPage + 1}",
                style: TextStyle(color: katinatGold, fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                " / 0${_questions.length}",
                style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: bgGrey,
              valueColor: AlwaysStoppedAnimation<Color>(katinatGold),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET NỘI DUNG CÂU HỎI ---
  Widget _buildPageContent(int pageIndex) {
    final question = _questions[pageIndex];
    final isGrid = question['type'] == 'grid';
    final options = question['options'] as List<Map<String, dynamic>>;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question['title'],
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: katinatDark,
              height: 1.4,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 40),
          
          if (isGrid) 
            _buildGridOptions(pageIndex, options)
          else 
            _buildListOptions(pageIndex, options),

          const SizedBox(height: 30),
          _buildOtherTextField(pageIndex),
        ],
      ),
    );
  }

  // --- WIDGET LỰA CHỌN DẠNG LƯỚI (GRID) ---
  Widget _buildGridOptions(int pageIndex, List<Map<String, dynamic>> options) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.1,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        final isSelected = _answers[pageIndex]!.contains(option['label']);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _answers[pageIndex]!.remove(option['label']);
              } else {
                _answers[pageIndex]!.add(option['label']);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected ? katinatDark : bgGrey,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? katinatGold : Colors.transparent,
                width: 2,
              ),
              boxShadow: isSelected ? [BoxShadow(color: katinatDark.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))] : [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  option['icon'],
                  size: 36,
                  color: isSelected ? katinatGold : Colors.grey[600],
                ),
                const SizedBox(height: 12),
                Text(
                  option['label'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : katinatDark,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- WIDGET LỰA CHỌN DẠNG DANH SÁCH (LIST) ---
  Widget _buildListOptions(int pageIndex, List<Map<String, dynamic>> options) {
    return Column(
      children: options.map((option) {
        final isSelected = _answers[pageIndex]!.contains(option['label']);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _answers[pageIndex]!.remove(option['label']);
              } else {
                _answers[pageIndex]!.add(option['label']);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              color: isSelected ? katinatDark : bgGrey,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? katinatGold : Colors.transparent,
                width: 2,
              ),
              boxShadow: isSelected ? [BoxShadow(color: katinatDark.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))] : [],
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  color: isSelected ? katinatGold : Colors.grey[400],
                  size: 24,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    option['label'],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : katinatDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // --- WIDGET NHẬP LÝ DO "KHÁC" ---
  Widget _buildOtherTextField(int pageIndex) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: _otherControllers[pageIndex],
        decoration: InputDecoration(
          hintText: "Ý kiến khác của bạn...",
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  // --- NÚT ĐIỀU HƯỚNG DƯỚI CÙNG ---
  Widget _buildBottomButton() {
    bool isLastPage = _currentPage == _questions.length - 1;
    
    // Kiểm tra xem trang hiện tại đã được chọn đáp án chưa (hoặc có nhập text khác)
    bool hasAnswer = _answers[_currentPage]!.isNotEmpty || _otherControllers[_currentPage]!.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, -5))
        ]
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: hasAnswer ? katinatDark : Colors.grey[300],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: hasAnswer ? 5 : 0,
              shadowColor: katinatDark.withOpacity(0.5),
            ),
            onPressed: hasAnswer ? _nextPage : null,
            child: Text(
              isLastPage ? "HOÀN THÀNH" : "TIẾP TỤC",
              style: TextStyle(
                color: hasAnswer ? katinatGold : Colors.grey[500],
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}