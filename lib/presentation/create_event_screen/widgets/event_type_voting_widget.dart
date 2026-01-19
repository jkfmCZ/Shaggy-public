// lib/presentation/create_event_screen/widgets/event_type_voting_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class EventTypeVotingWidget extends StatefulWidget {
  // 🔽 ZMĚNA: Očekáváme Map<String, String> 🔽
  final List<Map<String, String>> eventTypeOptions;
  final ValueChanged<List<Map<String, String>>> onOptionsChanged;

  const EventTypeVotingWidget({
    super.key,
    required this.eventTypeOptions,
    required this.onOptionsChanged,
  });

  @override
  State<EventTypeVotingWidget> createState() => _EventTypeVotingWidgetState();
}

class _EventTypeVotingWidgetState extends State<EventTypeVotingWidget> {
  // 🔽 PŘIDÁNY NOVÉ CONTROLLERY 🔽
  final TextEditingController _optionController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _pictureUrlController = TextEditingController();

  @override
  void dispose() {
    _optionController.dispose();
    _descriptionController.dispose();
    _pictureUrlController.dispose();
    super.dispose();
  }

  // 🔽 FUNKCE UPRAVENA PRO NOVÁ POLE 🔽
  void _addOption() {
    if (_optionController.text.trim().isNotEmpty) {
      final newOption = {
        'title': _optionController.text.trim(),
        'description': _descriptionController.text.trim(),
        'picture_url': _pictureUrlController.text.trim(),
      };

      final updatedOptions =
          List<Map<String, String>>.from(widget.eventTypeOptions);
      updatedOptions.add(newOption);

      widget.onOptionsChanged(updatedOptions);

      _optionController.clear();
      _descriptionController.clear();
      _pictureUrlController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Option added successfully'),
          backgroundColor: Theme.of(context).colorScheme.tertiary, // Použito téma
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _removeOption(int index) {
    final updatedOptions =
        List<Map<String, String>>.from(widget.eventTypeOptions);
    updatedOptions.removeAt(index);
    widget.onOptionsChanged(updatedOptions);
  }

  // 🔽 DIALOG KOMPLETNĚ PŘEPSÁN 🔽
  void _showAddOptionDialog() {
    // Musíme vyčistit stará data
    _optionController.clear();
    _descriptionController.clear();
    _pictureUrlController.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: EdgeInsets.all(4.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add Voting Option',
                      style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      icon: CustomIconWidget(
                        iconName: 'close',
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 24,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                SizedBox(height: 3.h),
                TextFormField(
                  controller: _optionController,
                  decoration: InputDecoration(
                    labelText: 'Option Title *',
                    hintText:
                        'e.g., Indoor Activities, Outdoor Fun',
                  ),
                  maxLength: 50,
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'Provide more details...',
                    alignLabelWithHint: true,
                  ),
                  maxLines: 2,
                  maxLength: 150,
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: _pictureUrlController,
                  decoration: InputDecoration(
                    labelText: 'Image URL (Optional)',
                    hintText: 'https://example.com/image.png',
                  ),
                ),
                SizedBox(height: 3.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _addOption();
                          Navigator.pop(context);
                        },
                        child: Text('Add Option'),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Všechny AppTheme.darkTheme nahrazeny za Theme.of(context)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Voting Options',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton.icon(
              onPressed: _showAddOptionDialog,
              icon: CustomIconWidget(
                iconName: 'add',
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              label: Text('Add Option'),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        if (widget.eventTypeOptions.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                CustomIconWidget(
                  iconName: 'ballot',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 32,
                ),
                SizedBox(height: 2.h),
                Text(
                  'No voting options yet',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  'Add at least two options to enable this voting type', // Upraven text
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ] else ...[
          // 🔽 ZOBRAZÍME NOVÁ DATA (VČETNĚ OBRÁZKU) 🔽
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.eventTypeOptions.length,
            itemBuilder: (context, index) {
              final option = widget.eventTypeOptions[index];
              final pictureUrl = option['picture_url'];

              return Container(
                margin: EdgeInsets.only(bottom: 2.h),
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Row(
                  children: [
                    // Obrázek nebo číslo
                    if (pictureUrl != null && pictureUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CustomImageWidget(
                          imageUrl: pictureUrl,
                          width: 12.w,
                          height: 12.w,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        width: 12.w,
                        height: 12.w,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondary.withAlpha(26),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Theme.of(context).colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option['title'] ?? '',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (option['description']?.isNotEmpty == true) ...[
                            SizedBox(height: 0.5.h),
                            Text(
                              option['description']!,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: CustomIconWidget(
                        iconName: 'delete',
                        color: Theme.of(context).colorScheme.error,
                        size: 20,
                      ),
                      onPressed: () => _removeOption(index),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        // ... (zbytek souboru - Example, atd. - je stejný)
      ],
    );
  }
}