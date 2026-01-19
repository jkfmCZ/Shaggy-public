// lib/presentation/create_group_screen/widgets/group_image_picker_widget.dart

// 1. Podmíněný import (aby to nespadlo při kompilaci na Web)
import 'dart:io' if (dart.library.io) 'dart:io';

import 'package:flutter/foundation.dart'; // Pro kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sizer/sizer.dart';

import '../../../../core/app_export.dart';
import '../../../../widgets/custom_icon_widget.dart';

class GroupImagePickerWidget extends StatefulWidget {
  final Function(XFile?) onImageSelected;
  final XFile? selectedImage;
  final String? existingImageUrl;

  const GroupImagePickerWidget({
    super.key,
    required this.onImageSelected,
    this.selectedImage,
    this.existingImageUrl,
  });

  @override
  State<GroupImagePickerWidget> createState() => _GroupImagePickerWidgetState();
}

class _GroupImagePickerWidgetState extends State<GroupImagePickerWidget> {
  final ImagePicker _picker = ImagePicker();

  Future<bool> _requestPermission(ImageSource source) async {
    // Na webu oprávnění neřešíme
    if (kIsWeb) return true;

    if (source == ImageSource.camera) {
      final cameraStatus = await Permission.camera.request();
      return cameraStatus.isGranted;
    }

    if (Platform.isAndroid) {
      final photosStatus = await Permission.photos.status;
      if (photosStatus.isGranted || photosStatus.isLimited) return true;

      final storageStatus = await Permission.storage.status;
      if (storageStatus.isGranted) return true;

      final requestPhotos = await Permission.photos.request();
      if (requestPhotos.isGranted || requestPhotos.isLimited) return true;

      final requestStorage = await Permission.storage.request();
      return requestStorage.isGranted;
    }

    if (source == ImageSource.gallery) {
       // iOS
       final photos = await Permission.photos.request();
       return photos.isGranted || photos.isLimited;
    }

    return true;
  }

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(4.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12.w,
                  height: 0.5.h,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  'Select Group Image',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                SizedBox(height: 3.h),
                ListTile(
                  leading: CustomIconWidget(
                    iconName: 'camera_alt',
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                  title: Text(
                    'Camera',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: CustomIconWidget(
                    iconName: 'photo_library',
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                  title: Text(
                    'Gallery',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (widget.selectedImage != null || (widget.existingImageUrl != null && widget.existingImageUrl!.isNotEmpty))
                  ListTile(
                    leading: CustomIconWidget(
                      iconName: 'delete',
                      color: Theme.of(context).colorScheme.error,
                      size: 24,
                    ),
                    title: Text(
                      'Remove Image',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onImageSelected(null);
                    },
                  ),
                SizedBox(height: 2.h),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final hasPermission = await _requestPermission(source);
      
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                source == ImageSource.camera 
                ? 'Camera permission is required' 
                : 'Photo library permission is required'
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              action: SnackBarAction(
                label: 'Settings',
                textColor: Colors.white,
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
        return;
      }

      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null) {
        widget.onImageSelected(image);
      }
    } catch (e) {
      print("Chyba při výběru obrázku: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to pick image. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    // 1. Zobrazení nově vybraného obrázku (Hybridní)
    if (widget.selectedImage != null) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: kIsWeb
            ? Image.network(
                widget.selectedImage!.path, // Na webu je path Blob URL
                width: 30.w,
                height: 30.w,
                fit: BoxFit.cover,
              )
            : Image.file(
                File(widget.selectedImage!.path), // Na mobilu je path cesta k souboru
                width: 30.w,
                height: 30.w,
                fit: BoxFit.cover,
              ),
      );
    } 
    // 2. Zobrazení existujícího obrázku z URL (Edit mode)
    else if (widget.existingImageUrl != null && widget.existingImageUrl!.isNotEmpty) {
       content = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          widget.existingImageUrl!,
          width: 30.w,
          height: 30.w,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Center(child: Icon(Icons.error, color: Colors.red));
          },
        ),
      );
    }
    // 3. Placeholder pro přidání
    else {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomIconWidget(
            iconName: 'add_a_photo',
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 32,
          ),
          SizedBox(height: 1.h),
          Text(
            'Add Photo',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: _showImageSourceDialog,
      child: Container(
        width: 30.w,
        height: 30.w,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1,
          ),
        ),
        child: content,
      ),
    );
  }
}