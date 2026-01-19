
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sizer/sizer.dart';
import 'package:universal_html/html.dart' as html;

import '../../core/app_export.dart';
import './widgets/photo_grid_widget.dart';
import './widgets/photo_upload_bottom_sheet.dart';
import './widgets/photo_viewer_widget.dart';

class PhotoGalleryScreen extends StatefulWidget {
  const PhotoGalleryScreen({super.key});

  @override
  State<PhotoGalleryScreen> createState() => _PhotoGalleryScreenState();
}

class _PhotoGalleryScreenState extends State<PhotoGalleryScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isLoading = false;
  bool _isRefreshing = false;

  // Mock data for group photos
  final List<Map<String, dynamic>> _groupPhotos = [
    {
      "id": 1,
      "url":
          "https://images.unsplash.com/photo-1718479632101-7ca6587bc956",
      "semanticLabel":
          "Group of friends laughing and enjoying a picnic in a sunny park with green grass and trees in the background",
      "uploaderName": "Sarah Johnson",
      "uploadDate": "Nov 3, 2025",
      "uploaderId": "user_1"
    },
    {
      "id": 2,
      "url":
          "https://images.unsplash.com/photo-1599905166689-cd6d85ac07a7",
      "semanticLabel":
          "Happy group of young adults taking a selfie together at a beach during golden hour with ocean waves in the background",
      "uploaderName": "Mike Chen",
      "uploadDate": "Nov 2, 2025",
      "uploaderId": "user_2"
    },
    {
      "id": 3,
      "url":
          "https://images.unsplash.com/photo-1713085155480-674f18d7ade9",
      "semanticLabel":
          "Team celebration photo with everyone raising their hands in victory pose inside a modern office conference room",
      "uploaderName": "Emma Davis",
      "uploadDate": "Nov 1, 2025",
      "uploaderId": "user_3"
    },
    {
      "id": 4,
      "url":
          "https://images.unsplash.com/photo-1670736611438-65c8e11f4f1e",
      "semanticLabel":
          "Group hiking adventure photo showing friends with backpacks standing on a mountain trail with scenic valley view",
      "uploaderName": "Alex Rodriguez",
      "uploadDate": "Oct 30, 2025",
      "uploaderId": "user_4"
    },
    {
      "id": 5,
      "url":
          "https://images.unsplash.com/photo-1605976719469-f76b007c28f6",
      "semanticLabel":
          "Birthday party group photo with colorful balloons and cake, everyone wearing party hats and smiling in a decorated room",
      "uploaderName": "Lisa Wang",
      "uploadDate": "Oct 28, 2025",
      "uploaderId": "user_5"
    },
    {
      "id": 6,
      "url":
          "https://images.unsplash.com/photo-1733850263707-e39ced539708",
      "semanticLabel":
          "Sports team group photo after winning a match, wearing matching jerseys and holding a trophy on a grass field",
      "uploaderName": "David Kim",
      "uploadDate": "Oct 25, 2025",
      "uploaderId": "user_6"
    }
  ];

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        final camera = kIsWeb
            ? _cameras.firstWhere(
                (c) => c.lensDirection == CameraLensDirection.front,
                orElse: () => _cameras.first)
            : _cameras.firstWhere(
                (c) => c.lensDirection == CameraLensDirection.back,
                orElse: () => _cameras.first);

        _cameraController = CameraController(
            camera, kIsWeb ? ResolutionPreset.medium : ResolutionPreset.high);
        await _cameraController!.initialize();

        // Apply platform-specific settings
        try {
          await _cameraController!.setFocusMode(FocusMode.auto);
        } catch (e) {
          // Focus mode not supported on some platforms
        }

        if (!kIsWeb) {
          try {
            await _cameraController!.setFlashMode(FlashMode.auto);
          } catch (e) {
            // Flash not supported on some devices
          }
        }
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
    }
  }

  Future<bool> _requestCameraPermission() async {
    if (kIsWeb) return true;

    final status = await Permission.camera.request();
    return status.isGranted;
  }

  Future<void> _takePhoto() async {
    if (!await _requestCameraPermission()) {
      _showSnackBar('Camera permission is required to take photos');
      return;
    }

    try {
      setState(() => _isLoading = true);

      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        await _processNewPhoto(photo);
      }
    } catch (e) {
      _showSnackBar('Failed to take photo. Please try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _chooseFromGallery() async {
    try {
      setState(() => _isLoading = true);

      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        await _processNewPhoto(photo);
      }
    } catch (e) {
      _showSnackBar('Failed to select photo. Please try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _processNewPhoto(XFile photo) async {
    // In a real app, this would upload to server
    // For now, we'll simulate adding to the local list
    final newPhoto = {
      "id": _groupPhotos.length + 1,
      "url": photo.path, // In real app, this would be server URL
      "semanticLabel":
          "New photo added by current user showing group activity or memorable moment",
      "uploaderName": "You",
      "uploadDate": "Just now",
      "uploaderId": "current_user"
    };

    setState(() {
      _groupPhotos.insert(0, newPhoto);
    });

    _showSnackBar('Photo added successfully!');
  }

  Future<void> _refreshPhotos() async {
    setState(() => _isRefreshing = true);

    // Simulate network refresh
    await Future.delayed(const Duration(seconds: 1));

    setState(() => _isRefreshing = false);
    _showSnackBar('Photos refreshed');
  }

  void _openPhotoViewer(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PhotoViewerWidget(
          photos: _groupPhotos,
          initialIndex: index,
          onShare: _sharePhoto,
          onDownload: _downloadPhoto,
          onDelete: _deletePhoto,
        ),
      ),
    );
  }

  void _showPhotoOptions(int index) {
    final photo = _groupPhotos[index];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(4.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12.w,
              height: 0.5.h,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 3.h),
            ListTile(
              leading: CustomIconWidget(
                iconName: 'share',
                size: 6.w,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              title: Text('Share Photo'),
              onTap: () {
                Navigator.pop(context);
                _sharePhoto(index);
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                iconName: 'download',
                size: 6.w,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              title: Text('Download Photo'),
              onTap: () {
                Navigator.pop(context);
                _downloadPhoto(index);
              },
            ),
            if (photo['uploaderId'] == 'current_user')
              ListTile(
                leading: CustomIconWidget(
                  iconName: 'delete',
                  size: 6.w,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete Photo',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _deletePhoto(index);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sharePhoto(int index) async {
    try {
      final photo = _groupPhotos[index];
      if (kIsWeb) {
        // Web sharing using Web Share API or clipboard
        await html.window.navigator.share({
          'title': 'Group Photo',
          'text': 'Check out this photo from our group!',
          'url': photo['url'] as String,
        });
      } else {
        // Mobile sharing
        await Share.share(
          'Check out this photo from our group!',
          subject: 'Group Photo',
        );
      }
    } catch (e) {
      _showSnackBar('Sharing not available on this device');
    }
  }

  Future<void> _downloadPhoto(int index) async {
    try {
      final photo = _groupPhotos[index];
      final url = photo['url'] as String;

      if (kIsWeb) {
        // Web download
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', 'group_photo_${photo['id']}.jpg')
          ..click();
      } else {
        // Mobile download - would typically save to gallery
        final directory = await getApplicationDocumentsDirectory();
        // In real app, would download and save the actual image file
        _showSnackBar('Photo saved to device');
      }
    } catch (e) {
      _showSnackBar('Failed to download photo');
    }
  }

  void _deletePhoto(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Photo'),
        content: Text(
            'Are you sure you want to delete this photo? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _groupPhotos.removeAt(index);
              });
              _showSnackBar('Photo deleted');
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showUploadOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => PhotoUploadBottomSheet(
        onTakePhoto: _takePhoto,
        onChooseFromGallery: _chooseFromGallery,
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(4.w),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Adventure Squad Photos'),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: CustomIconWidget(
            iconName: 'arrow_back',
            size: 6.w,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _refreshPhotos,
            icon: _isRefreshing
                ? SizedBox(
                    width: 5.w,
                    height: 5.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                : CustomIconWidget(
                    iconName: 'refresh',
                    size: 6.w,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _refreshPhotos,
            child: PhotoGridWidget(
              photos: _groupPhotos,
              onPhotoTap: _openPhotoViewer,
              onPhotoLongPress: _showPhotoOptions,
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: Center(
                child: Container(
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Processing photo...',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showUploadOptions,
        child: CustomIconWidget(
          iconName: 'add_a_photo',
          size: 7.w,
          color: Colors.white,
        ),
      ),
    );
  }
}
