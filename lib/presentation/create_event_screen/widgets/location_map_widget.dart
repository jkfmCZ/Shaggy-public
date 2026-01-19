import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';
import '../../../core/api_config.dart';
import '../../../core/auth_service.dart';
import '../../../widgets/custom_icon_widget.dart';
import 'package:geocoding/geocoding.dart';

class LocationMapWidget extends StatefulWidget {
  final String? selectedLocationAddress;
  final double? selectedLatitude;
  final double? selectedLongitude;
  final Function(String address, double latitude, double longitude)
      onLocationSelected;

  const LocationMapWidget({
    super.key,
    required this.selectedLocationAddress,
    required this.selectedLatitude,
    required this.selectedLongitude,
    required this.onLocationSelected,
  });

  @override
  State<LocationMapWidget> createState() => _LocationMapWidgetState();
}

class _LocationMapWidgetState extends State<LocationMapWidget> {
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();

  LatLng? _currentPosition;
  LatLng? _selectedPosition;

  List<Map<String, dynamic>> _nearbyLocations = [];
  List<dynamic> _placePredictions = [];

  bool _isLoadingPlaces = false;
  Timer? _debounce;

  // Default Praha
  static const LatLng _kDefaultCenter = LatLng(50.0755, 14.4378);
  static const double _kDefaultZoom = 14;
  void _onLocationCardTapped(String address, LatLng pos) {
    setState(() {
      _selectedPosition = pos;
    });
    widget.onLocationSelected(address, pos.latitude, pos.longitude);
  }
  @override
  void initState() {
    super.initState();

    if (widget.selectedLatitude != null && widget.selectedLongitude != null) {
      final pos = LatLng(widget.selectedLatitude!, widget.selectedLongitude!);
      _selectedPosition = pos;
      _fetchNearbyPlaces(pos);
      Future.delayed(Duration(milliseconds: 300), () {
        _moveCameraTo(pos);
      });
    } else {
      _getCurrentLocation();
    }
  }

  // ---------------- GPS ----------------
  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position pos = await Geolocator.getCurrentPosition();
      final latLng = LatLng(pos.latitude, pos.longitude);

      setState(() {
        _currentPosition = latLng;
      });

      if (widget.selectedLatitude == null) {
        _moveCameraTo(latLng);
        _fetchNearbyPlaces(latLng);
      }
    } catch (e) {
      print("GPS ERROR: $e");
    }
  }

  // ---------------- Nearby spots ----------------
  Future<void> _fetchNearbyPlaces(LatLng pos) async {
    setState(() => _isLoadingPlaces = true);

    try {
      final token = AuthService.instance.token;
      if (token == null) return;

      final url =
          '${ApiConfig.apiUrl}/api/places/nearby?lat=${pos.latitude}&lng=${pos.longitude}';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<Map<String, dynamic>> places = [];
        
        final results = data['results'] as List?;
        if (results == null) return; 

        for (var place in results.take(10)) {
          
          String placeType = '';
          var rawTypes = place['types']; 
          
          // ZCELA ROBUSTNÍ LOGIKA PARSOVÁNÍ TYPŮ:
          if (rawTypes != null) {
            if (rawTypes is String && rawTypes.isNotEmpty) {
              // 1. Zpracuje případ, kdy Go vrátí String (např. "civic")
              placeType = rawTypes;
            } else if (rawTypes is List && rawTypes.isNotEmpty) {
              // 2. Zpracuje případ, kdy Go vrátí List (pro budoucí kompatibilitu)
              placeType = rawTypes.first.toString(); 
            }
          }
          // Poznámka: Pokud je rawTypes null, placeType zůstane '' (prázdný string)
          // a nedojde k chybě.

          // Adresa pro uložení: Celý obsah pole 'vicinity'
          final fullAddress = place['vicinity'] ?? place['name'] ?? 'Neznámé místo';
          
          // Název pro zobrazení
          final placeName = place['name'] ?? 'Neznámé místo';

          places.add({
            'name': placeName, 
            'full_address': fullAddress, // Úplná adresa pro onLocationSelected
            'display_type': _mapGoogleTypeToReadable(placeType), // Typ pro Subtitle
            'latitude': double.parse(place['geometry']['location']['lat'].toString()),
            'longitude': double.parse(place['geometry']['location']['lng'].toString()),
          });
        }

        setState(() {
          _nearbyLocations = places;
        });
      }
    } catch (e) {
      print("Nearby error: $e");
    }
  }

  // ---------------- Search ----------------
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (query.isEmpty) {
      setState(() => _placePredictions = []);
      return;
    }

    _debounce = Timer(Duration(milliseconds: 500), () {
      _fetchSuggestions(query);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    try {
      final token = AuthService.instance.token;
      if (token == null) return;

      final url = '${ApiConfig.apiUrl}/api/places/autocomplete?input=$query';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          _placePredictions = data['predictions'] ?? [];
        });
      }
    } catch (e) {
      print("Autocomplete error: $e");
    }
  }

  // ---------------- Suggestion Selected ----------------
  void _onSuggestionSelected(int index) {
    final p = _placePredictions[index];

    setState(() {
      _searchController.text = p['description'];
      _placePredictions = [];
    });

    if (p['lat'] != null && p['lng'] != null) {
      final pos = LatLng(
        double.parse(p['lat'].toString()),
        double.parse(p['lng'].toString()),
      );

      _onMapTapped(pos);
      _moveCameraTo(pos);
    }
  }

  // ---------------- Map interaction ----------------
  void _moveCameraTo(LatLng pos) {
    _mapController.move(pos, 15);
  }


  // Future<void> getAddressFromLatLng() async {

  //   final lat = 50.736985;
  //   final lon = 13.992160;

  //   final url = Uri.parse(
  //     "https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&addressdetails=1"
  //   );

  //   final response = await http.get(
  //     url,
  //     headers: {
  //       'User-Agent': 'flutter-web-app', // Nominatim to vyžaduje
  //     },
  //   );

  //   if (response.statusCode == 200) {
  //     final data = jsonDecode(response.body);

  //     final address = data["display_name"];
  //     print("Adresa: $address");
  //   } else {
  //     print("Chyba: ${response.statusCode}");
  //   }
  // }

  Future<void> _onMapTapped(LatLng pos) async {
    setState(() {
      _selectedPosition = pos;
    });

    _fetchNearbyPlaces(pos); 

    // 1. Výchozí fallback adresa se souřadnicemi.
    String address = "Souřadnice: ${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}";

    try {
      // 2. Volání Nominatim Reverse Geocoding API
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18&addressdetails=1&accept-language=cs'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // 3. Zpracování adresy z Nominatim
        if (data['display_name'] != null) {
          // display_name je nejčastěji celá formátovaná adresa.
          String finalAddress = data['display_name'];

          // Zkusíme sestavit lepší formát z addressdetails, pokud je k dispozici
          final addressDetails = data['address'] as Map<String, dynamic>?;
          if (addressDetails != null) {
              
              // Sestavíme adresu z klíčových Nominatim polí
              List<String> parts = [];
              
              // Ulice a číslo
              final street = addressDetails['road'] ?? addressDetails['street'];
              final houseNumber = addressDetails['house_number'];
              if (street != null) {
                  parts.add(street);
                  if (houseNumber != null) {
                      parts.add(houseNumber); // Přidáme číslo popisné/orientační k ulici
                  }
              }

              // Lokalita/Město
              final city = addressDetails['city'] ?? addressDetails['town'] ?? addressDetails['village'];
              if (city != null) {
                  parts.add(city);
              }

              // Stát/Země (jako poslední)
              final country = addressDetails['country'];
              if (country != null) {
                  parts.add(country);
              }
              
              // Pokud se podařilo sestavit, použijeme tuto verzi
              if (parts.isNotEmpty) {
                  address = parts.join(', ');
              } else {
                  // Fallback na display_name
                  address = finalAddress;
              }
          } else {
              // Použijeme display_name
              address = finalAddress;
          }
        } else {
            // Nemáme display_name
            print("Nominatim: No display_name found.");
        }
      } else {
        print("Nominatim API failed with status: ${response.statusCode}");
      }
    } catch (e) {
      print("Nominatim Reverse geocoding FAILED: $e");
    }

    // Tuto adresu předáme zpět rodičovskému widgetu
    widget.onLocationSelected(address, pos.latitude, pos.longitude);
  }
  
  


String _mapGoogleTypeToReadable(String type) {
    switch (type.toLowerCase()) {
      case 'pub': return 'Bar';
      case 'restaurant': return 'Restaurant';
      case 'cafe': return 'Café';
      case 'gym': return 'Gym';
      case 'park': return 'Park';

      default: 
        if (type.isEmpty) return 'Místo';
        // Vrací první písmeno velké (pro neznámé typy)
        return type.substring(0, 1).toUpperCase() + type.substring(1);
    }
  }
  String _iconForType(String t) {
    switch (t) {
      case 'Gym':
        return 'fitness_center';
      case 'Pool':
        return 'pool';
      case 'Bar':
        return 'local_bar';
      case 'Cafe':
        return 'local_cafe';
      case 'Restaurant':
        return 'restaurant';
      case 'Park':
        return 'park';
      default:
        return 'place';
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestionsVisible =
        _searchController.text.isNotEmpty && _placePredictions.isNotEmpty;

    return SingleChildScrollView(
      padding: EdgeInsets.all(4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // MAPA
          Container(
            width: double.infinity,
            height: 35.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter:
                      _selectedPosition ?? _currentPosition ?? _kDefaultCenter,
                  initialZoom: _kDefaultZoom,
                  onTap: (tapPos, latLng) => _onMapTapped(latLng),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                    userAgentPackageName: "com.example.app",
                  ),
                  if (_selectedPosition != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedPosition!,
                          width: 40,
                          height: 40,
                          child: Icon(Icons.location_pin, size: 40),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          SizedBox(height: 2.h),

          if (widget.selectedLocationAddress != null)
            Row(
              children: [
                Icon(Icons.location_on),
                SizedBox(width: 2.w),
                Expanded(
                  child: Text(
                    widget.selectedLocationAddress!,
                    maxLines: 2,
                  ),
                ),
              ],
            ),

          SizedBox(height: 3.h),

          // SEARCH INPUT
          TextFormField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: "Search for city or place...",
              prefixIcon: Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
            ),
          ),

          // AUTOCOMPLETE
          if (suggestionsVisible)
            Container(
              margin: EdgeInsets.only(top: 1.h),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: _placePredictions.length,
                separatorBuilder: (_, __) => Divider(height: 1),
                itemBuilder: (_, index) {
                  final p = _placePredictions[index];
                  return ListTile(
                    leading: Icon(Icons.place),
                    title: Text(p['structured_formatting']['main_text']),
                    subtitle: p['structured_formatting']['secondary_text'] != null
                        ? Text(p['structured_formatting']['secondary_text'])
                        : null,
                    onTap: () => _onSuggestionSelected(index),
                  );
                },
              ),
            )
          else
            ..._buildNearbySection(),
        ],
      ),
    );
  }

  List<Widget> _buildNearbySection() {
    return [
      SizedBox(height: 1.h),
      Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            'Hangout Spots Nearby',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          if (_isLoadingPlaces)
            const SizedBox(width: 16),
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
      SizedBox(height: 2.h),
      if (_nearbyLocations.isEmpty && !_isLoadingPlaces)
        Text("Tap on map to find places.", style: TextStyle(color: Colors.grey))
      else
        ..._nearbyLocations.map(_buildLocationCard),
    ];
  }

  Widget _buildLocationCard(Map<String, dynamic> loc) {
    final pos = LatLng(loc['latitude'], loc['longitude']);

    final isSelected = _selectedPosition != null &&
        (_selectedPosition!.latitude - pos.latitude).abs() < 0.0001;

    return Container(
      margin: EdgeInsets.only(bottom: 2.h),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? Colors.blue : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () {
          _moveCameraTo(pos);
          // ZMĚNA: Použijeme známou adresu z Nearby Spot
          _onLocationCardTapped(loc['full_address'], pos);
        },
        leading: Icon(Icons.place),
        title: Text(loc['name']),
        subtitle: Text(loc['display_type']?.toString().toUpperCase() ?? 'Místo', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
        // trailing: Text(loc['rating']?.toString() ?? ''),
        // trailing: loc['rating'] != null && loc['rating'] > 0
        //     ? Row(
        //         mainAxisSize: MainAxisSize.min,
        //         children: [
        //           Icon(Icons.star, color: Colors.amber),
        //           Text(loc['rating'].toString()),
        //         ],
        //       )
        //     : null,
        trailing: (double.tryParse(loc['rating']?.toString() ?? '0') ?? 0) > 0
          ? Row(
              mainAxisSize: MainAxisSize.min, // Důležité: aby se Row neroztáhl přes celý řádek
              children: [
                Icon(Icons.star, color: Colors.amber, size: 20), // Trochu menší ikona
                SizedBox(width: 4), // Mezera mezi ikonou a textem
                Text(
                  loc['rating'].toString(),
                  style: TextStyle(fontWeight: FontWeight.bold), // Tučné písmo pro lepší čitelnost
                ),
              ],
            )
          : null,
      ),
    );
  }
}
