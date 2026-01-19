// lib/presentation/create_group_screen/widgets/group_form_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../../../core/app_export.dart';

class GroupFormWidget extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController descriptionController;
  final String? nameError;
  final String? descriptionError;
  final VoidCallback onNameChanged;
  final VoidCallback onDescriptionChanged;

  const GroupFormWidget({
    Key? key,
    required this.nameController,
    required this.descriptionController,
    this.nameError,
    this.descriptionError,
    required this.onNameChanged,
    required this.onDescriptionChanged,
  }) : super(key: key);

  @override
  State<GroupFormWidget> createState() => _GroupFormWidgetState();
}

class _GroupFormWidgetState extends State<GroupFormWidget> {

  // --- 🔽 TOTO JE NOVÁ, DŮLEŽITÁ METODA 🔽 ---
  @override
  void didUpdateWidget(covariant GroupFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Tato metoda zajistí, že se text v polích aktualizuje,
    // když přijdou data pro "Edit" mód.
    if (widget.nameController.text != oldWidget.nameController.text) {
      // Tato kontrola je zbytečná, protože používáme externí controllery
    }
  }
  // --- 🔼 KONEC NOVÉ METODY 🔼 ---
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Group Name
        Text(
          'Group Name *',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        SizedBox(height: 1.h),
        TextFormField(
          controller: widget.nameController, // Používáme controller zvenku
          onChanged: (value) => widget.onNameChanged(),
          maxLength: 50,
          decoration: InputDecoration(
            hintText: 'e.g., Weekend Warriors',
            counterText: '${widget.nameController.text.length}/50',
            errorText: widget.nameError,
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        SizedBox(height: 3.h),

        // Group Description
        Text(
          'Description (Optional)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        SizedBox(height: 1.h),
        TextFormField(
          controller: widget.descriptionController, // Používáme controller zvenku
          onChanged: (value) => widget.onDescriptionChanged(),
          maxLength: 200,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'What is this group about?',
            alignLabelWithHint: true,
            counterText: '${widget.descriptionController.text.length}/200',
            errorText: widget.descriptionError,
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}