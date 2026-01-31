import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:gallery_saver/gallery_saver.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: CameraScreen(),
    );
  }
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  bool isCameraInitialized = false;
  int selectedCameraIndex = 0;
  int selectedFilterIndex = 0;

  /// ฟิลเตอร์สี
  final List<List<double>> filters = [
    // ปกติ
    [
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ],
    // ขาวดำ
    [
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0, 0, 0, 1, 0,
    ],
    // ซีเปีย
    [
      0.393, 0.769, 0.189, 0, 0,
      0.349, 0.686, 0.168, 0, 0,
      0.272, 0.534, 0.131, 0, 0,
      0, 0, 0, 1, 0,
    ],
  ];

  @override
  void initState() {
    super.initState();
    initCamera(cameras[selectedCameraIndex]);
  }

  Future<void> initCamera(CameraDescription cameraDescription) async {
    final oldController = controller;

    controller = CameraController(
      cameraDescription,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await oldController?.dispose();

    try {
      await controller!.initialize();
      if (!mounted) return;
      setState(() {
        isCameraInitialized = true;
      });
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  /// 📸 ถ่ายรูป
  Future<void> takePicture() async {
    if (controller == null || !controller!.value.isInitialized) return;

    final XFile picture = await controller!.takePicture();
    await GallerySaver.saveImage(picture.path);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('บันทึกรูปลงเครื่องแล้ว 📷')),
    );
  }

  /// 🔄 สลับกล้องหน้า-หลัง
  void switchCamera() {
    selectedCameraIndex =
        (selectedCameraIndex + 1) % cameras.length;
    initCamera(cameras[selectedCameraIndex]);
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera App'),
        actions: [
          IconButton(
            icon: const Icon(Icons.switch_camera),
            onPressed: switchCamera,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: isCameraInitialized
                ? ColorFiltered(
                    colorFilter: ColorFilter.matrix(
                      filters[selectedFilterIndex],
                    ),
                    child: CameraPreview(controller!),
                  )
                : const Center(child: CircularProgressIndicator()),
          ),

          /// 🎨 ปุ่มเลือกฟิลเตอร์
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                filterButton('ปกติ', 0),
                filterButton('ขาวดำ', 1),
                filterButton('ซีเปีย', 2),
              ],
            ),
          ),

          /// 📸 ปุ่มถ่ายรูป
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: IconButton(
              iconSize: 64,
              icon: const Icon(Icons.camera_alt),
              onPressed: takePicture,
            ),
          ),
        ],
      ),
    );
  }

  Widget filterButton(String text, int index) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          selectedFilterIndex = index;
        });
      },
      child: Text(text),
    );
  }
}
