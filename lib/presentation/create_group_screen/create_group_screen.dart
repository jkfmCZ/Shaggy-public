import 'package:flutter/foundation.dart'; 
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sizer/sizer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:groupsync/core/auth_service.dart';
import 'package:groupsync/core/api_config.dart';


import 'dart:io';
import 'dart:typed_data'; 
import 'package:http_parser/http_parser.dart';

import '../../core/app_export.dart';
import './widgets/group_form_widget.dart';
import './widgets/group_image_picker_widget.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _descriptionFocusNode = FocusNode();

  XFile? _selectedImage;
  String? _nameError;
  String? _descriptionError;
  String? _existingImageUrl;
  bool _isLoading = false;
  bool _hasUnsavedChanges = false;

  Map<String, dynamic>? _groupToEdit;
  bool get _isEditMode => _groupToEdit != null;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFormChanged);
    _descriptionController.addListener(_onFormChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    final args = ModalRoute.of(context)!.settings.arguments;

    if (args != null && args is Map<String, dynamic>) {
      _groupToEdit = args;
      setState(() {
        _nameController.text = _groupToEdit!['name'] ?? '';
        _descriptionController.text = _groupToEdit!['description'] ?? '';
        _existingImageUrl = _groupToEdit!['image_url'];
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _nameFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  void _onFormChanged() {
    setState(() {
      _hasUnsavedChanges = _nameController.text.isNotEmpty ||
          _descriptionController.text.isNotEmpty ||
          _selectedImage != null;
    });
  }

  void _validateForm() {
    setState(() {
      _nameError = null;
      _descriptionError = null;
      if (_nameController.text.trim().isEmpty) {
        _nameError = 'Group name is required';
      } else if (_nameController.text.trim().length < 2) {
        _nameError = 'Group name must be at least 2 characters';
      }
      if (_descriptionController.text.length > 200) {
        _descriptionError = 'Description cannot exceed 200 characters';
      }
    });
  }

  bool _isFormValid() {
    return _nameController.text.trim().isNotEmpty &&
        _nameController.text.trim().length >= 2 &&
        _descriptionController.text.length <= 200;
  }


  Future<void> _submitGroup() async {
    _validateForm();
    if (!_isFormValid()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final token = AuthService.instance.token;
      if (token == null) throw Exception("User not logged in");

      Uri url;
      String method;

      if (_isEditMode) {
        url = Uri.parse('${ApiConfig.apiUrl}/api/groups/${_groupToEdit!['id']}');
        method = 'PUT';
      } else {
        url = Uri.parse('${ApiConfig.apiUrl}/api/groups');
        method = 'POST';
      }

      var request = http.MultipartRequest(method, url);
      request.headers['Authorization'] = 'Bearer $token';

      request.fields['name'] = _nameController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();

      // 🔽 HYBRIDNÍ UPLOAD (Web vs Mobil) 🔽
      if (_selectedImage != null) {
        final String fileName = _selectedImage!.name;
        final String extension = fileName.split('.').last.toLowerCase();
        
        MediaType contentType;
        if (extension == 'jpg' || extension == 'jpeg') {
          contentType = MediaType('image', 'jpeg');
        } else {
          contentType = MediaType('image', 'png');
        }

        if (kIsWeb) {
          // --- WEB: Čteme bajty (readAsBytes) ---
          final Uint8List imageBytes = await _selectedImage!.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'group_image',
              imageBytes,
              filename: fileName,
              contentType: contentType,
            ),
          );
        } else {
          // --- MOBIL: Čteme z cesty (fromPath) ---
          // Šetří RAM u velkých fotek
          request.files.add(
            await http.MultipartFile.fromPath(
              'group_image',
              _selectedImage!.path,
              filename: fileName,
              contentType: contentType,
            ),
          );
        }
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          final responseData = jsonDecode(response.body);

          String successMessage = _isEditMode
              ? 'Group "${responseData['name']}" updated!'
              : 'Group "${responseData['name']}" created!';

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMessage),
              backgroundColor: Theme.of(context).colorScheme.tertiary,
            ),
          );

          // Návrat na seznam skupin
          Navigator.pushReplacementNamed(
            context, 
            AppRoutes.groupsList, 
          );
        } else {
          print("❌ Chyba serveru: ${response.body}");
          final errorBody = jsonDecode(response.body);
          throw Exception(errorBody['error'] ?? 'Failed to submit group');
        }
      }
    } catch (e) {
      print("💥 Chyba v aplikaci: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit group: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) {
      return true;
    }
    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Discard Changes?',
            style: Theme.of(context).textTheme.titleLarge),
        content: Text(
            'You have unsaved changes. Are you sure you want to leave?',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Discard',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    return shouldPop ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Group' : 'Create Group'),
          leading: IconButton(
            onPressed: () async {
              if (await _onWillPop()) {
                Navigator.of(context).pop();
              }
            },
            icon: CustomIconWidget(
              iconName: 'close',
              color: Theme.of(context).colorScheme.onSurface,
              size: 24,
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isFormValid() && !_isLoading ? _submitGroup : null,
              child: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    )
                  : Text(
                      _isEditMode ? 'Save' : 'Create',
                      style: TextStyle(
                        color: _isFormValid()
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
            SizedBox(width: 2.w),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(4.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditMode ? 'Edit Your Group' : 'Create a New Group',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                SizedBox(height: 1.h),
                Text(
                  _isEditMode
                      ? 'Update the details for your group'
                      : 'Bring people together around shared interests',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                SizedBox(height: 4.h),

                Center(
                  child: Column(
                    children: [
                      // Widget pro výběr obrázku (předáváme XFile)
                      GroupImagePickerWidget(
                        selectedImage: _selectedImage,
                        existingImageUrl: _existingImageUrl,
                        onImageSelected: (image) {
                          setState(() {
                            _selectedImage = image;
                            _onFormChanged();
                          });
                        },
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Add a group photo (optional)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4.h),

                GroupFormWidget(
                  nameController: _nameController,
                  descriptionController: _descriptionController,
                  nameError: _nameError,
                  descriptionError: _descriptionError,
                  onNameChanged: () {
                    setState(() {
                      _nameError = null;
                    });
                    _onFormChanged();
                  },
                  onDescriptionChanged: () {
                    setState(() {
                      _descriptionError = null;
                    });
                    _onFormChanged();
                  },
                ),
                
                // ... (zbytek layoutu, tlačítek a textů beze změn) ...
                SizedBox(height: 6.h),
                SizedBox(
                  width: double.infinity,
                  height: 6.h,
                  child: ElevatedButton(
                    onPressed: _isFormValid() && !_isLoading ? _submitGroup : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isFormValid()
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      foregroundColor: _isFormValid()
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    child: _isLoading
                        ? Row() // Prázdný řádek při načítání (nebo loader)
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CustomIconWidget(
                                iconName: _isEditMode ? 'save' : 'group_add',
                                color: _isFormValid()
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                                size: 20,
                              ),
                              SizedBox(width: 2.w),
                              Text(
                                _isEditMode ? 'Save Changes' : 'Create Group',
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: _isFormValid()
                                          ? Colors.white
                                          : Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                  ),
                ),
                SizedBox(height: 2.h),
                Container(
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomIconWidget(
                        iconName: 'info',
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Group Guidelines',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            SizedBox(height: 0.5.h),
                            Text(
                              'Choose a clear, descriptive name that reflects your group\'s purpose. You can always edit these details later.',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}