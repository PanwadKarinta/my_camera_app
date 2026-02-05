import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:gallery_saver/gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: CameraPage(),
    );
  }
}

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? controller;
  bool isCameraReady = false;
  int cameraIndex = 0;
  int filterIndex = 0; // 0=ปกติ 1=ขาวดำ 2=ซีเปีย

  @override
  void initState() {
    super.initState();
    initCamera(cameras[cameraIndex]);
  }

  Future<void> initCamera(CameraDescription camera) async {
    final oldController = controller;

    controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await oldController?.dispose();

    try {
      await controller!.initialize();
      if (!mounted) return;
      setState(() => isCameraReady = true);
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  /// 📸 ถ่ายและบันทึกรูป
  Future<void> takePicture() async {
    if (controller == null || !controller!.value.isInitialized) return;

    final permission = await Permission.photos.request();
    if (!permission.isGranted) return;

    final XFile file = await controller!.takePicture();
    await GallerySaver.saveImage(file.path);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('บันทึกรูปลงเครื่องแล้ว 📷')),
    );
  }

  /// 🔄 สลับกล้อง
  void switchCamera() {
    cameraIndex = (cameraIndex + 1) % cameras.length;
    initCamera(cameras[cameraIndex]);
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
          )
        ],
      ),
      body: Column(
        children: [
          /// 📷 Preview + Filter
          Expanded(
            child: isCameraReady
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller!),

                      if (filterIndex == 1)
                        Container(color: Colors.grey.withOpacity(0.5)),

                      if (filterIndex == 2)
                        Container(color: Colors.brown.withOpacity(0.3)),
                    ],
                  )
                : const Center(child: CircularProgressIndicator()),
          ),

          const SizedBox(height: 10),

          /// 🎨 ปุ่มฟิลเตอร์
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              filterButton('ปกติ', 0),
              filterButton('ขาวดำ', 1),
              filterButton('ซีเปีย', 2),
            ],
          ),

          const SizedBox(height: 10),

          /// 📸 ปุ่มถ่ายรูป
          IconButton(
            iconSize: 70,
            icon: const Icon(Icons.camera_alt),
            onPressed: takePicture,
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget filterButton(String text, int index) {
    return ElevatedButton(
      onPressed: () {
        setState(() => filterIndex = index);
      },
      child: Text(text),
    );
  }
}
