import 'package:flutter/material.dart';

class CountryFilter extends StatelessWidget {
  final String selectedCountry;
  final ValueChanged<String> onCountrySelected;

  const CountryFilter({
    super.key,
    required this.selectedCountry,
    required this.onCountrySelected,
  });

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  static const List<String> countries = [
    'All',
    'Bangladesh',
    'Philippines',
    'Pakistan',
    'India',
    'Others',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 45,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: countries.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 9);
        },
        itemBuilder: (context, index) {
          final country = countries[index];
          final isSelected = selectedCountry == country;

          return GestureDetector(
            onTap: () => onCountrySelected(country),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: isSelected ? mainGreen : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? gold : Colors.black12,
                ),
              ),
              child: Text(
                country,
                style: TextStyle(
                  color: isSelected ? Colors.white : darkGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
