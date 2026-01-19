import 'dart:async';
import 'dart:convert'; // Přidáno pro JSON decode
import 'package:http/http.dart' as http; // Přidáno pro HTTP request
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sizer/sizer.dart';

import 'package:groupsync/core/app_export.dart';

class EventHeroWidget extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventHeroWidget({
    super.key,
    required this.event,
  });

  @override
  State<EventHeroWidget> createState() => _EventHeroWidgetState();
}

class _EventHeroWidgetState extends State<EventHeroWidget> {
  final MapController _mapController = MapController();

  LatLng? _finalPosition;
  bool _isResolvingLocation = false;

  @override
  void initState() {
    super.initState();
    _resolveLocation();
  }

  Future<void> _resolveLocation() async {
    // 1) Zkusíme použít souřadnice přímo z DB, pokud existují
    double? lat = _parseDouble(widget.event['latitude']);
    double? lng = _parseDouble(widget.event['longitude']);

    if (lat != null && lng != null && lat != 0 && lng != 0) {
      if (mounted) {
        setState(() {
          _finalPosition = LatLng(lat, lng);
        });
      }
      return;
    }

    // 2) Pokud souřadnice nemáme, zkusíme geocoding podle adresy (String)
    final String? address = widget.event['location'];
    if (address != null && address.isNotEmpty) {
      if (mounted) setState(() => _isResolvingLocation = true);

      try {
        // Použijeme Nominatim API (stejné jako v location_map_widget, ale endpoint 'search')
        // Místo nespolehlivého balíčku geocoding
        final url = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=$address&format=json&limit=1',
        );

        final response = await http.get(
          url,
          headers: {
            'User-Agent': 'groupsync_app', // Nominatim vyžaduje User-Agent
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          
          if (data is List && data.isNotEmpty) {
            final firstResult = data.first;
            final double lat = double.parse(firstResult['lat']);
            final double lon = double.parse(firstResult['lon']);

            if (mounted) {
              setState(() {
                _finalPosition = LatLng(lat, lon);
              });
            }
          } else {
             print("Nominatim: Žádné výsledky pro adresu: $address");
          }
        } else {
          print("Nominatim Error: ${response.statusCode}");
        }
      } catch (e) {
        print("Geocoding failed: $e");
      } finally {
        if (mounted) setState(() => _isResolvingLocation = false);
      }
    }
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final imageUrl = widget.event['image'] as String?;
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;

    // Zobrazíme mapu, pokud nemáme obrázek a máme pozici
    final showMap = !hasImage && _finalPosition != null;

    return SizedBox(
      width: double.infinity,
      height: 30.h,
      child: Stack(
        children: [
          // Background (image or map or placeholder)
          Container(
            width: double.infinity,
            height: 30.h,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(20)),
              color: colorScheme.surfaceContainerHighest,
            ),
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(20)),
              child: _buildContent(hasImage, showMap, imageUrl),
            ),
          ),

          // Gradient overlay
          if (hasImage || showMap)
            Container(
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(20)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                ),
              ),
            ),

          // Text content
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.all(4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // DATE BUBBLE
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _formatDateTime(
                          widget.event['date'], widget.event['time']),
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: colorScheme.onSurface),
                    ),
                  ),
                  SizedBox(height: 2.h),

                  // LOCATION TEXT
                  if (widget.event['location'] != null)
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            color: Colors.white, size: 20),
                        SizedBox(width: 2.w),
                        Expanded(
                          child: Text(
                            widget.event['location'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool hasImage, bool showMap, String? imageUrl) {
    if (hasImage) {
      return CustomImageWidget(imageUrl: imageUrl!, fit: BoxFit.cover);
    } else if (showMap) {
      // ⭐⭐ Flutter Map verze ⭐⭐
      return FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _finalPosition!,
          initialZoom: 15,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.drag |
                InteractiveFlag.pinchZoom |
                InteractiveFlag.doubleTapZoom,
          ),
        ),
        children: [
          TileLayer(
            // free OSM tile server
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.groupsync.app',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: _finalPosition!,
                width: 40,
                height: 40,
                child: Icon(Icons.location_on,
                    size: 40, color: Colors.redAccent),
              ),
            ],
          ),
        ],
      );
    } else {
      // Placeholder
      if (_isResolvingLocation) {
        return const Center(child: CircularProgressIndicator());
      }
      return _buildMapPlaceholder(context);
    }
  }

  Widget _buildMapPlaceholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomIconWidget(iconName: 'map', color: colorScheme.primary, size: 48),
          const SizedBox(height: 10),
          Text(
            "No location data",
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(dynamic date, dynamic time) =>
      "$date • $time";
}