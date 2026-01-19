// lib/presentation/create_event_screen/widgets/event_form_widget.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sizer/sizer.dart';
import 'dart:io';
import '../../../core/app_export.dart';

class EventFormWidget extends StatefulWidget {
  final String eventName;
  final String eventDescription;
  final DateTime? selectedDate;
  final TimeOfDay? selectedTime;
  
  // 🔽 ZMĚNA: Místo String path bereme XFile
  final XFile? selectedImageFile; 
  
  final ValueChanged<String> onEventNameChanged;
  final ValueChanged<String> onDescriptionChanged;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<TimeOfDay> onTimeSelected;
  
  // 🔽 ZMĚNA: Callback vrací XFile
  final ValueChanged<XFile?> onImageSelected; 

  const EventFormWidget({
    Key? key,
    required this.eventName,
    required this.eventDescription,
    required this.selectedDate,
    required this.selectedTime,
    required this.selectedImageFile, // 👈 Změněno
    required this.onEventNameChanged,
    required this.onDescriptionChanged,
    required this.onDateSelected,
    required this.onTimeSelected,
    required this.onImageSelected, // 👈 Změněno
  }) : super(key: key);

  @override
  State<EventFormWidget> createState() => _EventFormWidgetState();
}

class _EventFormWidgetState extends State<EventFormWidget> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.eventName;
    _descriptionController.text = widget.eventDescription;
  }

  // --- 🔽 TOTO JE KLÍČOVÁ OPRAVA 🔽 ---
  @override
  void didUpdateWidget(covariant EventFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Zkontrolujeme, jestli data přišla zvenku (z _loadInitialData)
    // a jsou jiná, než co máme v controlleru.
    if (widget.eventName != oldWidget.eventName && widget.eventName != _nameController.text) {
      _nameController.text = widget.eventName;
    }
    if (widget.eventDescription != oldWidget.eventDescription && widget.eventDescription != _descriptionController.text) {
      _descriptionController.text = widget.eventDescription;
    }
  }
  // --- 🔼 KONEC OPRAVY 🔼 ---


  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          widget.selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          // Používáme téma z kontextu, ne natvrdo darkTheme
          data: Theme.of(context), 
          child: child!,
        );
      },
    );
    if (picked != null) {
      widget.onDateSelected(picked);
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: widget.selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          // Používáme téma z kontextu
          data: Theme.of(context),
          child: child!,
        );
      },
    );
    if (picked != null) {
      widget.onTimeSelected(picked);
    }
  }

  Future<void> _selectImage() async {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select Event Image',
                style: Theme.of(context).textTheme.titleMedium, // Změna
              ),
              SizedBox(height: 3.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildImageSourceButton(
                    'Camera',
                    'camera_alt',
                    () => _pickImage(ImageSource.camera),
                  ),
                  _buildImageSourceButton(
                    'Gallery',
                    'photo_library',
                    () => _pickImage(ImageSource.gallery),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageSourceButton(
      String title, String iconName, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withAlpha(26), // Změna
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomIconWidget(
              iconName: iconName,
              color: Theme.of(context).colorScheme.primary, // Změna
              size: 32,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium, // Změna
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (image != null) {
        widget.onImageSelected(image);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to select image'),
          backgroundColor: Theme.of(context).colorScheme.error, // Změna
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour == 0 ? 12 : hour}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    // Změnil jsem všude AppTheme.darkTheme na Theme.of(context)
    return SingleChildScrollView(
      padding: EdgeInsets.all(4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Name
          Text(
            'Event Name *',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          SizedBox(height: 1.h),
          TextFormField(
            controller: _nameController,
            onChanged: widget.onEventNameChanged,
            maxLength: 50,
            decoration: InputDecoration(
              hintText: 'Enter event name',
              counterText: '${_nameController.text.length}/50',
            ),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          SizedBox(height: 3.h),

          // Event Description
          Text(
            'Description',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          SizedBox(height: 1.h),
          TextFormField(
            controller: _descriptionController,
            onChanged: widget.onDescriptionChanged,
            maxLength: 300,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Describe your event...',
              alignLabelWithHint: true,
              counterText: '${_descriptionController.text.length}/300',
            ),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          SizedBox(height: 3.h),

          // Date and Time
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date *',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    SizedBox(height: 1.h),
                    GestureDetector(
                      onTap: _selectDate,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 4.w),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CustomIconWidget(
                              iconName: 'calendar_today',
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              widget.selectedDate != null
                                  ? _formatDate(widget.selectedDate!)
                                  : 'Select date',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                color: widget.selectedDate != null
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 4.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time *',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    SizedBox(height: 1.h),
                    GestureDetector(
                      onTap: _selectTime,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 4.w),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CustomIconWidget(
                              iconName: 'access_time',
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              widget.selectedTime != null
                                  ? _formatTime(widget.selectedTime!)
                                  : 'Select time',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                color: widget.selectedTime != null
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 3.h),

          // Event Image
          Text(
            'Event Image (Optional)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          SizedBox(height: 1.h),
          GestureDetector(
            onTap: _selectImage,
            child: Container(
              width: double.infinity,
              height: 20.h,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: widget.selectedImageFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: kIsWeb 
                          ? Image.network(
                              widget.selectedImageFile!.path, // Na webu je path Blob URL
                              width: double.infinity,
                              height: 20.h,
                              fit: BoxFit.cover,
                            )
                          : Image.file(
                              File(widget.selectedImageFile!.path), // Na mobilu je to cesta
                              width: double.infinity,
                              height: 20.h,
                              fit: BoxFit.cover,
                            ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomIconWidget(
                          iconName: 'add_photo_alternate',
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 48,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Tap to add event image',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          SizedBox(height: 4.h),
        ],
      ),
    );
  }
}


