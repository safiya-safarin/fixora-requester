import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:country_picker/country_picker.dart';

class RfqCountryDropdownWidget extends StatelessWidget {
  final String selectedCountry;
  final Function(String) onCountrySelected;

  const RfqCountryDropdownWidget({
    super.key,
    required this.selectedCountry,
    required this.onCountrySelected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showCountryPicker(
          context: context,
          showPhoneCode: false,
          onSelect: (Country country) {
            onCountrySelected(country.name);
          },
          countryListTheme: CountryListThemeData(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24.0),
              topRight: Radius.circular(24.0),
            ),
            inputDecoration: InputDecoration(
              hintText: 'Search country',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderSide: BorderSide(
                  color: Colors.grey.withValues(alpha: 0.2),
                ),
              ),
            ),
          ),
        );
      },
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD9E4F5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selectedCountry.isEmpty ? 'Select Country' : selectedCountry,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: selectedCountry.isEmpty
                    ? const Color(0xFF6B7280)
                    : Colors.black87,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }
}
