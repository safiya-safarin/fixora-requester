import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/utils/responsive_helper.dart';
import '../../../shared/widgets/custom_button.dart';

class MapSelectionScreen extends StatefulWidget {
  const MapSelectionScreen({super.key});

  @override
  State<MapSelectionScreen> createState() => _MapSelectionScreenState();
}

class _MapSelectionScreenState extends State<MapSelectionScreen> {
  GoogleMapController? _mapController;
  LatLng? _currentLocation;
  LatLng? _selectedLocation;
  String _selectedAddress = "Select Address";
  String _selectedCity = "";
  String _selectedState = "";
  String _selectedCountry = "";
  String _selectedPostalCode = "";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _requestPermissionAndFetchLocation();
  }

  Future<void> _requestPermissionAndFetchLocation() async {
    final status = await Permission.location.request();
    if (status.isGranted) {
      try {
        Position position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        if (!mounted) return;
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _selectedLocation = _currentLocation;
          _isLoading = false;
        });
        await _getAddressFromLatLng(_currentLocation!);
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_currentLocation!, 15),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get current location: $e')),
        );
      }
    } else {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permission denied.')),
      );
    }
  }

  static const String _googleMapsApiKey =
      "AIzaSyDmZquu7oN4Z3vMXBq_9go84gL3Mo1VzRU";

  Future<void> _getAddressFromLatLng(LatLng position) async {
    print('Selected Latitude: ${position.latitude}');
    print('Selected Longitude: ${position.longitude}');
    try {
      List<Placemark> placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        // Filter out null or empty strings and join with commas
        List<String> addressParts =
            [
                  place.street,
                  place.subLocality,
                  place.locality,
                  place.administrativeArea,
                  place.postalCode,
                  place.country,
                ]
                .where((part) => part != null && part.isNotEmpty)
                .cast<String>()
                .toList();

        String formattedAddress = addressParts.join(', ');
        print('Formatted Address: $formattedAddress');

        setState(() {
          _selectedAddress = formattedAddress.isEmpty
              ? "Selected Location"
              : formattedAddress;
          _selectedCity = place.locality ?? '';
          _selectedState = place.administrativeArea ?? '';
          _selectedCountry = place.country ?? '';
          _selectedPostalCode = place.postalCode ?? '';
        });
        return;
      } else {
        print('Formatted Address: null (No placemarks found)');
      }
    } catch (e) {
      print(
        'Native geocoding failed: error ($e). Attempting Google API fallback...',
      );
    }

    try {
      final response = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${position.latitude},${position.longitude}',
          'key': _googleMapsApiKey,
        },
      );

      if (response.data['status'] == 'OK' &&
          (response.data['results'] as List).isNotEmpty) {
        String formattedAddress =
            response.data['results'][0]['formatted_address'];
        print('Formatted Address (Fallback): $formattedAddress');
        if (mounted) {
          final results = response.data['results'] as List;
          // Extract individual components from the first result
          String city = '';
          String state = '';
          String country = '';
          String postalCode = '';
          if (results[0]['address_components'] != null) {
            for (var component in results[0]['address_components']) {
              List types = component['types'];
              if (types.contains('locality')) {
                city = component['long_name'];
              } else if (types.contains('administrative_area_level_1')) {
                state = component['long_name'];
              } else if (types.contains('country')) {
                country = component['long_name'];
              } else if (types.contains('postal_code')) {
                postalCode = component['long_name'];
              }
            }
          }
          setState(() {
            _selectedAddress = formattedAddress;
            _selectedCity = city;
            _selectedState = state;
            _selectedCountry = country;
            _selectedPostalCode = postalCode;
          });
        }
      } else {
        print(
          'Formatted Address: null (Fallback API returned ${response.data['status']})',
        );
        if (mounted) {
          setState(() {
            _selectedAddress = "Selected Location";
          });
        }
      }
    } catch (e) {
      print('Fallback API error: $e');
      if (mounted) {
        setState(() {
          _selectedAddress = "Selected Location";
        });
      }
    }
  }

  void _onCameraMove(CameraPosition position) {
    setState(() {
      _selectedLocation = position.target;
    });
  }

  void _onCameraIdle() {
    if (_selectedLocation != null) {
      _getAddressFromLatLng(_selectedLocation!);
    }
  }

  void _moveToCurrentLocation() {
    if (_currentLocation != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentLocation!, 15),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Select Location',
          style: GoogleFonts.poppins(
            color: Colors.black, // fallback if AppColors.text is missing
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Stack(
        children: [
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_currentLocation != null)
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _currentLocation!,
                zoom: 15,
              ),
              onMapCreated: (controller) {
                _mapController = controller;
              },
              onCameraMove: _onCameraMove,
              onCameraIdle: _onCameraIdle,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            )
          else
            const Center(child: Text("Could not determine location.")),

          // Center Marker
          if (!_isLoading && _currentLocation != null)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: 40.0,
                ), // Adjust to point to exact center
                child: Icon(
                  Icons.location_on,
                  size: 40,
                  color: AppColors.primary,
                ),
              ),
            ),

          // Floating Button to go to current location
          if (!_isLoading && _currentLocation != null)
            Positioned(
              right: 16,
              bottom: 180,
              child: FloatingActionButton(
                onPressed: _moveToCurrentLocation,
                backgroundColor: AppColors.white,
                child: const Icon(Icons.my_location, color: AppColors.primary),
              ),
            ),

          // Bottom Sheet with Address
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: ResponsiveHelper.constrainedCentered(
                  maxWidth: ResponsiveHelper.kMaxFormWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selected Address',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: AppColors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedAddress,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      CustomButton(
                        title: 'Select Location',
                        onPressed: () {
                          if (_selectedLocation != null) {
                            Navigator.pop(context, {
                              'address': _selectedAddress,
                              'latitude': _selectedLocation!.latitude,
                              'longitude': _selectedLocation!.longitude,
                              'city': _selectedCity,
                              'state': _selectedState,
                              'country': _selectedCountry,
                              'postalCode': _selectedPostalCode,
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
