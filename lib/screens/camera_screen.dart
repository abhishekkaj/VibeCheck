import 'package:flutter/material.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../core/theme.dart';
import 'result_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  CameraController? _controller;
  List<CameraDescription>? _cameras;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  void _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      _controller = CameraController(_cameras![0], ResolutionPreset.high);
      await _controller!.initialize();
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _showCameraError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Emulator camera acting mid? Try picking a photo from the gallery!', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.obsidianDark)),
        backgroundColor: AppTheme.neonLime,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _pickFromGallery() async {
    // Request permissions before opening gallery to prevent Android 14+ crashes
    PermissionStatus status;
    if (Platform.isAndroid) {
      // For Android 14+, check photos or partial video read access
      // We check photos directly as the standard request
      status = await Permission.photos.request();
    } else {
      status = await Permission.photos.request();
    }
    
    // We proceed if granted or limited (which is valid for Android 14+)
    if (status.isGranted || status.isLimited) {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        _proceedWithImage(image.path);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo access is required to choose an image.')),
      );
    }
  }

  void _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      _showCameraError();
      return;
    }
    final XFile file = await _controller!.takePicture();
    _proceedWithImage(file.path);
  }

  void _proceedWithImage(String path) async {
    bool canVibrate = await Haptics.canVibrate();
    if (canVibrate) {
      await Haptics.vibrate(HapticsType.selection);
    }
    
    // Smooth transition using page route builder for Hero animation to look great
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, animation, secondaryAnimation) => ResultScreen(imagePath: path),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview
          Container(
            color: Colors.black,
            child: (_controller != null && _controller!.value.isInitialized)
                ? CameraPreview(_controller!)
                : const Center(
                    child: CircularProgressIndicator(color: AppTheme.neonLime),
                  ),
          ),
          
          // UI Overlay
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'VIBE CHECK',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppTheme.neonLime,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Shutter Button
                Padding(
                  padding: const EdgeInsets.only(bottom: 40.0),
                  child: GestureDetector(
                    onTap: _takePicture,
                    child: Hero(
                      tag: 'shutter_button',
                      child: Container(
                        height: 80,
                        width: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.neonLime, width: 4),
                          color: AppTheme.neonLime.withOpacity(0.2),
                        ),
                        child: Center(
                          child: Container(
                            height: 60,
                            width: 60,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.neonLime,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Gallery Fallback Button
          Positioned(
            left: 24,
            bottom: 40,
            child: IconButton(
              icon: const Icon(Icons.photo_library, color: Colors.white, size: 32),
              onPressed: _pickFromGallery,
            ),
          ),
        ],
      ),
    );
  }
}
