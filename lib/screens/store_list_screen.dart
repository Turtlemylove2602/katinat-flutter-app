import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

// Đảm bảo bạn đã import đúng các file màn hình khác của bạn
import 'login_screen.dart';
import 'profile_screen.dart';
import 'katinat_order_screen.dart';
import 'katinat_home_screen.dart';
import 'qr_screen.dart';
import 'store_detail_screen.dart';
import 'support_screen.dart'; // <--- ĐÃ THÊM IMPORT MÀN HÌNH HỖ TRỢ

class StoreListScreen extends StatefulWidget {
  const StoreListScreen({super.key});

  @override
  State<StoreListScreen> createState() => _StoreListScreenState();
}

class _StoreListScreenState extends State<StoreListScreen> {
  final Color katinatDark = const Color(0xFF1A3C40);
  final Color katinatGold = const Color(0xFFB09777);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  bool _isMapView = false;

  String? _selectedCity;
  String? _selectedDistrict;

  // **FIX 1: Cache danh sách để tránh rebuild liên tục**
  List<QueryDocumentSnapshot>? _cachedDocs;
  bool _isLoading = true;

  final List<Map<String, dynamic>> _menuItems = [
    {'icon': Icons.home, 'label': 'Trang chủ'},
    {'icon': Icons.local_drink, 'label': 'Đặt nước'},
    {'icon': Icons.qr_code_scanner, 'label': 'QR Code'},
    {'icon': Icons.store, 'label': 'Cửa hàng'},
    {'icon': Icons.person, 'label': 'Tài khoản'},
    {'icon': Icons.help_outline, 'label': 'Hỗ trợ'},
    {'icon': Icons.confirmation_number_outlined, 'label': 'Ưu đãi'},
    {'icon': Icons.star_border, 'label': 'Membership'},
    {'icon': Icons.share, 'label': 'Giới thiệu'},
    {'icon': Icons.settings_outlined, 'label': 'Cài đặt'},
  ];

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  // **FIX 2: Load data một lần duy nhất với timeout**
  Future<void> _loadStores() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('branches')
          .limit(8) // Giảm từ 10 → 8 để an toàn hơn với ảnh assets
          .get()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Timeout loading stores'),
          );

      if (mounted) {
        setState(() {
          _cachedDocs = snapshot.docs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải dữ liệu: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _openMap(String address) async {
    if (address.isEmpty) return;
    final Uri googleUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(address)}');
    try {
      if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(googleUrl, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Không thể mở bản đồ lúc này")));
      }
    }
  }

  void _handleMenuPress(String label) {
    if (label == 'Cửa hàng') {
      Navigator.pop(context);
      return;
    }
    if (label == 'Trang chủ') {
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const KatinatHomeScreen()),
          (route) => false);
      return;
    }
    if (label == 'Đặt nước') {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => const KatinatOrderScreen()));
      return;
    }
    if (label == 'QR Code') {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => const QRScreen()));
      return;
    }
    // --- ĐÃ THÊM LOGIC CHUYỂN TRANG HỖ TRỢ ---
    if (label == 'Hỗ trợ') {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => const SupportScreen()));
      return;
    }
    if (label == 'Tài khoản') {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        Navigator.push(context,
            MaterialPageRoute(builder: (context) => const ProfileScreen()));
      } else {
        _showLoginDialog();
      }
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Tính năng $label đang cập nhật")));
  }

  void _showLoginDialog() {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: Text("YÊU CẦU ĐĂNG NHẬP",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: katinatDark)),
              content: const Text("Vui lòng đăng nhập để tiếp tục"),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("HỦY")),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: katinatDark),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const LoginScreen()));
                    },
                    child: const Text("ĐĂNG NHẬP",
                        style: TextStyle(color: Colors.white))),
              ],
            ));
  }

  Map<String, List<String>> _extractLocations(
      List<QueryDocumentSnapshot> docs) {
    Map<String, List<String>> locations = {};
    for (var doc in docs) {
      String address = (doc.data() as Map<String, dynamic>)['address'] ?? "";
      List<String> parts = address.split(',');
      if (parts.length >= 2) {
        String city = parts.last.trim();
        String district = parts[parts.length - 2].trim();
        if (!locations.containsKey(city)) locations[city] = [];
        if (!locations[city]!.contains(district)) {
          locations[city]!.add(district);
        }
      }
    }
    return locations;
  }

  // **FIX 3: Tối ưu widget ảnh - Hỗ trợ ảnh từ assets và URL**
  Widget _buildStoreImage(String? imgUrl) {
    // 1. Không có ảnh -> Hiện icon placeholder
    if (imgUrl == null || imgUrl.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: Icon(Icons.store, color: Colors.grey[400], size: 40),
      );
    }

    // **QUAN TRỌNG: Loại bỏ khoảng trắng, xuống dòng, tab**
    String cleanUrl = imgUrl.trim().replaceAll('\n', '').replaceAll('\r', '').replaceAll('\t', '');

    // 2. Ảnh từ URL (http/https)
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: cleanUrl,
        memCacheWidth: 150,
        maxWidthDiskCache: 300,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 300),
        placeholder: (context, url) => Container(
          color: Colors.grey[200],
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: katinatDark,
              ),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[200],
          child: Icon(Icons.broken_image, color: Colors.grey[400], size: 40),
        ),
      );
    }

    // 3. Ảnh từ assets - XỬ LÝ CẢ 2 TRƯỜNG HỢP:
    String assetPath = cleanUrl;
    
    // Nếu chưa có "assets/" ở đầu -> Thêm vào
    if (!assetPath.startsWith('assets/')) {
      // Nếu có "images/" -> assets/images/xxx.jpg
      if (assetPath.startsWith('images/')) {
        assetPath = 'assets/$assetPath';
      } 
      // Nếu chỉ có tên file -> assets/images/xxx.jpg
      else {
        assetPath = 'assets/images/$assetPath';
      }
    }

    return Image.asset(
      assetPath,
      cacheWidth: 150,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        // Nếu load lỗi -> Hiển thị tên file để debug
        print('❌ Lỗi load ảnh: $assetPath');
        print('   Error: $error');
        return Container(
          color: Colors.grey[200],
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.broken_image, color: Colors.grey[400], size: 30),
              const SizedBox(height: 4),
              Text(
                assetPath.split('/').last,
                style: TextStyle(fontSize: 8, color: Colors.grey[600]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          // **FIX 4: Không dùng StreamBuilder, dùng cached data**
          _isLoading
              ? Column(children: [
                  _buildHeader(),
                  const Expanded(
                      child: Center(child: CircularProgressIndicator()))
                ])
              : _buildMainContent(),
          _buildBottomMenu(),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    if (_cachedDocs == null || _cachedDocs!.isEmpty) {
      return Column(children: [
        _buildHeader(),
        const Expanded(
          child: Center(
            child: Text("Không có dữ liệu cửa hàng"),
          ),
        )
      ]);
    }

    var locationData = _extractLocations(_cachedDocs!);
    var availableCities = locationData.keys.toList();
    var availableDistricts = _selectedCity != null
        ? (locationData[_selectedCity] ?? [])
        : <String>[];

    var filteredDocs = _cachedDocs!.where((doc) {
      var data = doc.data() as Map<String, dynamic>;
      String name = (data['name'] ?? '').toString().toLowerCase();
      String address = (data['address'] ?? '').toString();

      bool matchSearch = _searchQuery.isEmpty || name.contains(_searchQuery);
      bool matchCity = _selectedCity == null || address.contains(_selectedCity!);
      bool matchDistrict =
          _selectedDistrict == null || address.contains(_selectedDistrict!);

      return matchSearch && matchCity && matchDistrict;
    }).toList();

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: _isMapView
              ? _buildMapView()
              : Column(
                  children: [
                    _buildFilters(availableCities, availableDistricts),
                    Expanded(child: _buildStoreList(filteredDocs)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 190,
            child: ClipPath(
              clipper: KatinatArchClipper(),
              child: Container(
                color: katinatDark,
                padding: const EdgeInsets.only(top: 60),
                alignment: Alignment.topCenter,
                child: const Text("KITANAT",
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 3)),
              ),
            ),
          ),
          Positioned(
            bottom: 5,
            left: 16,
            right: 16,
            child: Container(
              height: 55,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Icon(Icons.search, color: Colors.grey[400]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.toLowerCase()),
                      decoration: const InputDecoration(
                          hintText: "Tìm kiếm cửa hàng",
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.only(bottom: 12),
                          hintStyle: TextStyle(fontSize: 14)),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildToggleButton("Danh sách", !_isMapView),
                        _buildToggleButton("Bản đồ", _isMapView),
                      ],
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

  Widget _buildToggleButton(String text, bool isActive) {
    return GestureDetector(
      onTap: () => setState(() => _isMapView = (text == "Bản đồ")),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? katinatDark : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(text,
            style: TextStyle(
                color: isActive ? Colors.white : Colors.grey[600],
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildMapView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map_outlined,
              size: 80, color: katinatDark.withOpacity(0.3)),
          const SizedBox(height: 10),
          Text("Chế độ bản đồ đang cập nhật",
              style:
                  TextStyle(color: katinatDark, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildFilters(List<String> cities, List<String> districts) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              _filterChip("Gần bạn nhất", true),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCity = null;
                    _selectedDistrict = null;
                  });
                },
                child: _filterChip("Tất cả", _selectedCity == null),
              ),
              const Spacer(),
              Icon(Icons.swap_vert, color: Colors.grey[600], size: 20)
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildLuxuryDropdown(
                    hint: "Tỉnh/Thành Phố",
                    value: _selectedCity,
                    items: cities,
                    onChanged: (val) {
                      setState(() {
                        _selectedCity = val;
                        _selectedDistrict = null;
                      });
                    }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildLuxuryDropdown(
                    hint: "Quận/Huyện",
                    value: _selectedDistrict,
                    items: districts,
                    enabled: _selectedCity != null,
                    onChanged: (val) => setState(() => _selectedDistrict = val)),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(20)),
                child: const Text("Lọc",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLuxuryDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String) onChanged,
    bool enabled = true,
  }) {
    return PopupMenuButton<String>(
      enabled: enabled,
      offset: const Offset(0, 45),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      itemBuilder: (context) {
        if (items.isEmpty) {
          return [
            const PopupMenuItem(
                enabled: false,
                child: Text("Không có dữ liệu",
                    style: TextStyle(fontSize: 13, color: Colors.grey)))
          ];
        }
        return items.map((item) {
          bool isSelected = item == value;
          return PopupMenuItem<String>(
            value: item,
            height: 40,
            child: Row(
              children: [
                Expanded(
                    child: Text(item,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? katinatDark : Colors.black87))),
                if (isSelected) Icon(Icons.check, color: katinatGold, size: 18)
              ],
            ),
          );
        }).toList();
      },
      onSelected: onChanged,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: enabled
              ? (value != null ? katinatDark.withOpacity(0.05) : Colors.white)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: value != null ? katinatDark : Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
                child: Text(value ?? hint,
                    style: TextStyle(
                        fontSize: 12,
                        color: enabled ? katinatDark : Colors.grey,
                        fontWeight: value != null
                            ? FontWeight.bold
                            : FontWeight.normal),
                    overflow: TextOverflow.ellipsis)),
            Icon(Icons.keyboard_arrow_down,
                size: 18, color: enabled ? katinatDark : Colors.grey)
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? katinatDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isSelected ? katinatDark : Colors.grey.shade300),
      ),
      child: Text(label,
          style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[700],
              fontWeight: FontWeight.bold,
              fontSize: 12)),
    );
  }

  Widget _buildStoreList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return const Center(child: Text("Không tìm thấy cửa hàng nào"));
    }

    // **FIX 5: Dùng ListView.builder với key + addAutomaticKeepAlives = false**
    return ListView.builder(
      key: PageStorageKey<String>('store_list'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: docs.length,
      // Tắt auto keep alive để giảm RAM
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      // Chỉ cache 3 item trước/sau vị trí hiện tại
      cacheExtent: 500,
      itemBuilder: (context, index) {
        final data = docs[index].data() as Map<String, dynamic>;
        return _buildStoreCard(data, docs[index].id);
      },
    );
  }

  Widget _buildStoreCard(Map<String, dynamic> data, String docId) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StoreDetailScreen(storeData: data),
          ),
        );
      },
      child: Container(
        key: ValueKey(docId), // **Key để tránh rebuild**
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 100,
                      height: 100,
                      child: _buildStoreImage(data['img']),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['name'] ?? "Katinat Store",
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: katinatDark)),
                        const SizedBox(height: 4),
                        Text(data['address'] ?? "Địa chỉ đang cập nhật",
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Row(children: [
                          Text("Giờ mở cửa: ",
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: katinatDark)),
                          Text(data['openTime'] ?? "07:00",
                              style: const TextStyle(fontSize: 12))
                        ]),
                        Row(children: [
                          Text("Giờ đóng cửa: ",
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: katinatDark)),
                          Text(data['closeTime'] ?? "22:30",
                              style: const TextStyle(fontSize: 12))
                        ]),
                        const SizedBox(height: 4),
                        Text("Cách đây ${(data['distance'] ?? 0.0)}km",
                            style: TextStyle(
                                fontSize: 11,
                                color: katinatGold,
                                fontStyle: FontStyle.italic)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                  border:
                      Border(top: BorderSide(color: Colors.grey.shade100))),
              child: Row(
                children: [
                  Expanded(
                      child: TextButton.icon(
                          onPressed: () => _openMap(data['address'] ?? ''),
                          icon: Icon(Icons.navigation,
                              size: 18, color: katinatDark),
                          label: Text("Chỉ đường",
                              style: TextStyle(
                                  color: katinatDark,
                                  fontWeight: FontWeight.bold)))),
                  Container(width: 1, height: 30, color: Colors.grey.shade200),
                  Expanded(
                      child: TextButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const KatinatOrderScreen())),
                          icon: Icon(Icons.shopping_bag,
                              size: 18, color: katinatDark),
                          label: Text("Đặt món",
                              style: TextStyle(
                                  color: katinatDark,
                                  fontWeight: FontWeight.bold)))),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildBottomMenu() {
    return DraggableScrollableSheet(
      initialChildSize: 0.12,
      minChildSize: 0.12,
      maxChildSize: 0.45,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
              color: katinatDark,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, -2))
              ]),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(children: [
              const SizedBox(height: 10),
              Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                      color: Colors.white70,
                      borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 5),
              const Text("Vuốt lên để mở Menu",
                  style: TextStyle(color: Colors.white70, fontSize: 10)),
              const SizedBox(height: 10),
              // **FIX 6: Giữ GridView nhưng optimize**
              GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    childAspectRatio: 0.8,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 4),
                itemCount: _menuItems.length,
                itemBuilder: (ctx, idx) {
                  bool isSelected = _menuItems[idx]['label'] == 'Cửa hàng';
                  Color itemColor = isSelected ? katinatGold : Colors.white;
                  return InkWell(
                      onTap: () => _handleMenuPress(_menuItems[idx]['label']),
                      child: Column(children: [
                        Icon(_menuItems[idx]['icon'],
                            color: itemColor, size: 28),
                        const SizedBox(height: 4),
                        Text(_menuItems[idx]['label'],
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                                fontSize: 10,
                                color: itemColor,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal))
                      ]));
                },
              ),
              const SizedBox(height: 20)
            ]),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class KatinatArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 35);
    path.quadraticBezierTo(
        size.width / 2, size.height, size.width, size.height - 35);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}