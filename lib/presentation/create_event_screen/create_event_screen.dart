
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; 
import 'package:sizer/sizer.dart';
import 'package:groupsync/core/api_config.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:groupsync/core/auth_service.dart';

import '../../core/app_export.dart';
import './widgets/event_form_widget.dart';
import './widgets/location_map_widget.dart';
import './widgets/voting_configuration_widget.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart'; 
class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;

  // Data pro vytvoření/úpravu
  int? _groupId;
  Map<String, dynamic>? _eventToEdit;
  bool get _isEditMode => _eventToEdit != null;


  String _eventName = '';
  String _eventDescription = '';
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _selectedLocationAddress;
  double? _selectedLatitude;
  double? _selectedLongitude;
  bool _enableAttendanceVoting = true;
  bool _enableEventTypeVoting = false;
  List<Map<String, String>> _eventTypeOptions = [];
  
  
  XFile? _selectedImageFile;

  final List<String> _stepTitles = ['Event Details', 'Location', 'Voting Setup'];

  List<Map<String, String>> _parseOptionsFromDetail(List<dynamic> rawOptions) {
    List<Map<String, String>> parsedList = [];
    


    for (var item in rawOptions) {
      if (item is Map<String, dynamic>) {
        final option = item['option'] as Map<String, dynamic>?;
        if (option != null) {
          parsedList.add({
            'title': option['Title'] as String? ?? '',
            'description': option['Description'] as String? ?? '',
            'picture_url': option['PictureURL'] as String? ?? '',
          });
        }
      }
    }
    return parsedList;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;

    if (args == null) {
      _showErrorAndPop('Error: No arguments provided.');
      return;
    }

    _groupId = args['groupId'] as int?;
    if (_groupId == null) {
      _showErrorAndPop('Error: No Group ID provided.');
      return;
    }

    _eventToEdit = args['eventToEdit'] as Map<String, dynamic>?;
    final rawOptions = args['eventTypeOptions'] as List<dynamic>?;
    
    if (_isEditMode) {
      setState(() {
        _eventName = _eventToEdit!['title'] ?? '';
        _eventDescription = _eventToEdit!['description'] ?? '';
        _selectedLocationAddress = _eventToEdit!['location'] ?? '';
        
        if (_eventToEdit!['date_iso'] != null) { 
          try {
            final DateTime parsedDate = DateTime.parse(_eventToEdit!['date_iso']); 
            _selectedDate = parsedDate;
            _selectedTime = TimeOfDay.fromDateTime(parsedDate);
          } catch (e) {
            print("Chyba parsování data při úpravě: $e");
          }
        }
        
        _enableAttendanceVoting = _eventToEdit!['enableAttendanceVoting'] ?? true;
        _enableEventTypeVoting = _eventToEdit!['enableEventTypeVoting'] ?? false;
        
        if (rawOptions != null) {
          _eventTypeOptions = _parseOptionsFromDetail(rawOptions);
        }
      });
    }
  }

  void _showErrorAndPop(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Theme.of(context).colorScheme.error),
      );
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _submitEvent();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // ZMĚNA: Upravená funkce pro odesílání (podpora Webu)
  void _submitEvent() async {
    if (!_canProceed() || _groupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill all required fields.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final token = AuthService.instance.token;
      if (token == null) throw Exception("User is not logged in.");

      final DateTime combinedDateTime = DateTime(
        _selectedDate!.year, _selectedDate!.month, _selectedDate!.day,
        _selectedTime!.hour, _selectedTime!.minute,
      );

      Uri url;
      String method;
      String successMessage;

      if (_isEditMode) {
        url = Uri.parse('${ApiConfig.apiUrl}/api/events/${_eventToEdit!['id']}');
        method = 'PUT';
        successMessage = 'Event "$_eventName" updated successfully!';
      } else {
        url = Uri.parse('${ApiConfig.apiUrl}/api/events');
        method = 'POST';
        successMessage = 'Event "$_eventName" created successfully!';
      }

      var request = http.MultipartRequest(method, url);
      request.headers['Authorization'] = 'Bearer $token';

      final optionsJson = jsonEncode(_eventTypeOptions);
      final eventDateIso = combinedDateTime.toUtc().toIso8601String();

      request.fields['group_id'] = _groupId.toString();
      request.fields['title'] = _eventName;
      request.fields['description'] = _eventDescription;
      request.fields['date'] = eventDateIso;
      request.fields['location'] = _selectedLocationAddress ?? "";
      request.fields['enable_attendance_voting'] = _enableAttendanceVoting.toString();
      request.fields['enable_event_type_voting'] = _enableEventTypeVoting.toString();
      request.fields['event_type_options'] = optionsJson;

      // ZMĚNA: Logika pro nahrání obrázku (Web vs Mobil)
      if (_selectedImageFile != null) {
        String fileName = _selectedImageFile!.name;
        String extension = fileName.split('.').last.toLowerCase();
        
        MediaType contentType = extension == 'png' 
            ? MediaType('image', 'png') 
            : MediaType('image', 'jpeg');

        if (kIsWeb) {
          // PRO WEB: Čteme bytes
          final bytes = await _selectedImageFile!.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'event_image',
              bytes,
              filename: fileName,
              contentType: contentType,
            ),
          );
        } else {
          // PRO MOBIL: Čteme z cesty (path)
          request.files.add(
            await http.MultipartFile.fromPath(
              'event_image',
              _selectedImageFile!.path,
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMessage),
              backgroundColor: Theme.of(context).colorScheme.tertiary,
            ),
          );
          Navigator.pop(context, true);
        } else {
          final errorBody = jsonDecode(response.body);
          throw Exception(errorBody['error'] ?? 'Failed to submit event');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit event: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _canProceed() {
    switch (_currentStep) {
      case 0:
        return _eventName.isNotEmpty && _selectedDate != null && _selectedTime != null;
      case 1:
        return true; 
      case 2:
        if (_enableEventTypeVoting) {
          return _eventTypeOptions.length >= 2;
        }
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Event' : 'Create Event', 
          style: Theme.of(context).textTheme.titleLarge,
        ),
        leading: IconButton(
          icon: CustomIconWidget(
            iconName: 'arrow_back',
            color: Theme.of(context).colorScheme.onSurface,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
            child: Row(
              children: List.generate(3, (index) {
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 1.w),
                    child: Column(
                      children: [
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: index <= _currentStep
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          _stepTitles[index],
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                            color: index <= _currentStep
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),

          // Page view
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                // Step 1: Event Details
                EventFormWidget(
                  eventName: _eventName,
                  eventDescription: _eventDescription,
                  selectedDate: _selectedDate,
                  selectedTime: _selectedTime,
                  // ZMĚNA: Předáváme XFile objekt místo stringu
                  selectedImageFile: _selectedImageFile,
                  onEventNameChanged: (value) =>
                      setState(() => _eventName = value),
                  onDescriptionChanged: (value) =>
                      setState(() => _eventDescription = value),
                  onDateSelected: (date) =>
                      setState(() => _selectedDate = date),
                  onTimeSelected: (time) =>
                      setState(() => _selectedTime = time),
                  // ZMĚNA: Callback vrací XFile
                  onImageSelected: (file) =>
                      setState(() => _selectedImageFile = file),
                ),

                // Step 2: Location Selection
                LocationMapWidget(
                  selectedLocationAddress: _selectedLocationAddress,
                  selectedLatitude: _selectedLatitude,
                  selectedLongitude: _selectedLongitude,
                  onLocationSelected: (address, latitude, longitude) {
                    setState(() {
                      _selectedLocationAddress = address;
                      _selectedLatitude = latitude;
                      _selectedLongitude = longitude;
                    });
                  },
                ),

                // Step 3: Voting Configuration
                VotingConfigurationWidget(
                  enableAttendanceVoting: _enableAttendanceVoting,
                  enableEventTypeVoting: _enableEventTypeVoting,
                  eventTypeOptions: _eventTypeOptions,
                  onAttendanceVotingChanged: (value) =>
                      setState(() => _enableAttendanceVoting = value),
                  onEventTypeVotingChanged: (value) =>
                      setState(() => _enableEventTypeVoting = value),
                  onEventTypeOptionsChanged: (options) =>
                      setState(() => _eventTypeOptions = options),
                ),
              ],
            ),
          ),

          // Navigation buttons
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousStep,
                      child: Text('Back'),
                    ),
                  ),
                if (_currentStep > 0) SizedBox(width: 4.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading || !_canProceed() ? null : _nextStep,
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            _currentStep < 2 
                              ? 'Next' 
                              : (_isEditMode ? 'Save Changes' : 'Create Event'),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}