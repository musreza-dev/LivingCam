import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const LivingCamApp());
}

class LivingCamApp extends StatelessWidget {
  const LivingCamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LivingCam',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F1115),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E676),
          secondary: Color(0xFF00C853),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class CameraModel {
  String name;
  String rtspUrl;
  CameraModel({required this.name, required this.rtspUrl});

  Map<String, dynamic> toJson() => {'name': name, 'rtspUrl': rtspUrl};
  factory CameraModel.fromJson(Map<String, dynamic> json) =>
      CameraModel(name: json['name'], rtspUrl: json['rtspUrl']);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<CameraModel> cameras = [];
  bool isPro = false; // Set true jika user sudah membeli versi Bebas Iklan
  int crossAxisCount = 2; // Default Grid 2x2
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadBannerAd();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    isPro = prefs.getBool('is_pro') ?? false;
    final String? camData = prefs.getString('cameras');
    if (camData != null) {
      final List decoded = jsonDecode(camData);
      setState(() {
        cameras = decoded.map((e) => CameraModel.fromJson(e)).toList();
      });
    } else {
      // Contoh kamera default (silakan ganti dengan IP CCTV Anda)
      cameras = [
        CameraModel(
          name: 'Kamera Depan',
          rtspUrl: 'rtsp://admin:123456@192.168.1.101:554/stream1',
        ),
      ];
    }
  }

  Future<void> _saveCameras() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'cameras',
      jsonEncode(cameras.map((c) => c.toJson()).toList()),
    );
  }

  void _loadBannerAd() {
    if (isPro) return;
    _bannerAd = BannerAd(
      // ID Test resmi Google AdMob (ganti dengan ID AdMob Anda saat rilis di Play Store)
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => setState(() => _isAdLoaded = true),
        onAdFailedToLoad: (ad, err) => ad.dispose(),
      ),
    )..load();
  }

  void _showAddCameraDialog() {
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController(
      text: 'rtsp://admin:password@192.168.1.102:554/stream1',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF171A21),
        title: const Text('Tambah Kamera CCTV'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Kamera'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(labelText: 'URL RTSP (LAN/WLAN)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty || urlCtrl.text.trim().isEmpty) return;
              setState(() {
                cameras.add(CameraModel(
                  name: nameCtrl.text.trim(),
                  rtspUrl: urlCtrl.text.trim(),
                ));
              });
              _saveCameras();
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF171A21),
        title: const Row(
          children: [
            Icon(Icons.videocam, color: Color(0xFF00E676)),
            SizedBox(width: 8),
            Text('LivingCam', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ubah Grid (1 / 2 / 3)',
            icon: Icon(crossAxisCount == 1
                ? Icons.grid_view
                : Icons.view_stream),
            onPressed: () {
              setState(() {
                crossAxisCount = crossAxisCount == 2 ? 1 : (crossAxisCount == 1 ? 3 : 2);
              });
            },
          ),
          IconButton(
            tooltip: 'Tambah Kamera',
            icon: const Icon(Icons.add_circle, color: Color(0xFF00E676)),
            onPressed: _showAddCameraDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: cameras.isEmpty
                ? const Center(child: Text('Belum ada kamera. Tekan tombol + di atas.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(6),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                      childAspectRatio: 16 / 10,
                    ),
                    itemCount: cameras.length,
                    itemBuilder: (ctx, index) {
                      final cam = cameras[index];
                      return CameraTile(
                        camera: cam,
                        onDelete: () {
                          setState(() => cameras.removeAt(index));
                          _saveCameras();
                        },
                      );
                    },
                  ),
          ),
          // Slot Banner Iklan di bagian bawah (hilang otomatis jika isPro == true)
          if (!isPro && _isAdLoaded && _bannerAd != null)
            SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
        ],
      ),
    );
  }
}

class CameraTile extends StatefulWidget {
  final CameraModel camera;
  final VoidCallback onDelete;
  const CameraTile({super.key, required this.camera, required this.onDelete});

  @override
  State<CameraTile> createState() => _CameraTileState();
}

class _CameraTileState extends State<CameraTile> {
  late VlcPlayerController _vlcController;

  @override
  void initState() {
    super.initState();
    _vlcController = VlcPlayerController.network(
      widget.camera.rtspUrl,
      hwAcc: HwAcc.full,
      autoPlay: true,
      options: VlcPlayerOptions(),
    );
  }

  @override
  void dispose() {
    _vlcController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: () {
        // Buka Fullscreen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FullscreenCamPage(camera: widget.camera),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: Colors.black,
              child: VlcPlayer(
                controller: _vlcController,
                aspectRatio: 16 / 9,
                placeholder: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF00E676)),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.black54,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.camera.name,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: widget.onDelete,
                      child: const Icon(Icons.close, size: 16, color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullscreenCamPage extends StatefulWidget {
  final CameraModel camera;
  const FullscreenCamPage({super.key, required this.camera});

  @override
  State<FullscreenCamPage> createState() => _FullscreenCamPageState();
}

class _FullscreenCamPageState extends State<FullscreenCamPage> {
  late VlcPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VlcPlayerController.network(
      widget.camera.rtspUrl,
      hwAcc: HwAcc.full,
      autoPlay: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.camera.name),
      ),
      body: Center(
        child: VlcPlayer(
          controller: _controller,
          aspectRatio: 16 / 9,
          placeholder: const CircularProgressIndicator(color: Color(0xFF00E676)),
        ),
      ),
    );
  }
}

