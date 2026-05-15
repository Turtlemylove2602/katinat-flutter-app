import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cached_network_image/cached_network_image.dart';

class StoreSelectionSheet extends StatefulWidget {
  const StoreSelectionSheet({super.key});

  @override
  State<StoreSelectionSheet> createState() => _StoreSelectionSheetState();
}

class _StoreSelectionSheetState extends State<StoreSelectionSheet> {
  final Color katinatDark = const Color(0xFF1A3C40);
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _currentPosition = position);
    } catch (e) {
      debugPrint("Lỗi lấy vị trí: $e");
    }
  }

  String _getDistance(int index) {
    if (_currentPosition == null) return "...";
    // Giả lập tọa độ các chi nhánh quanh HCM để test
    double lat = 10.762622 + (index * 0.01);
    double lng = 106.660172 + (index * 0.01);
    
    double dist = Geolocator.distanceBetween(_currentPosition!.latitude, _currentPosition!.longitude, lat, lng);
    return "${(dist / 1000).toStringAsFixed(1)}km";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text("Chọn cửa hàng gần bạn", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: katinatDark)),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('branches').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                var docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text("Chưa có dữ liệu cửa hàng"));

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var store = docs[index].data() as Map<String, dynamic>;
                    return GestureDetector(
                      onTap: () => Navigator.pop(context, store['name']), // Trả về tên cửa hàng
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))]),
                        child: Row(
                          children: [
                            ClipRRect(borderRadius: BorderRadius.circular(8), child: CachedNetworkImage(imageUrl: store['img'] ?? "", width: 80, height: 80, fit: BoxFit.cover, errorWidget: (_,__,___) => Container(color: Colors.grey[200], child: const Icon(Icons.store)))),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(store['name'] ?? "", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: katinatDark)),
                                const SizedBox(height: 4),
                                Text(store['address'] ?? "", style: TextStyle(fontSize: 12, color: Colors.grey[600]), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 8),
                                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(4)), child: Text("Cách bạn ${_getDistance(index)}", style: const TextStyle(fontSize: 10, color: Colors.deepOrange, fontWeight: FontWeight.bold)))
                              ]),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}