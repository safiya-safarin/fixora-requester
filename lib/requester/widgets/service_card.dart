import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_strings.dart';
import '../models/category_model.dart';
import 'category_item.dart';

class ServiceGrid extends StatelessWidget {
  ServiceGrid({super.key});

  final List<CategoryModel> categories = [
    CategoryModel(
      name: AppStrings.cleaning,
      icon: Icons.cleaning_services_outlined,
    ),
    CategoryModel(name: AppStrings.plumbing, icon: Icons.plumbing_outlined),
    CategoryModel(
      name: AppStrings.electrical,
      icon: Icons.electrical_services_outlined,
    ),
    CategoryModel(name: AppStrings.carpentry, icon: Icons.handyman_outlined),
    CategoryModel(name: AppStrings.painting, icon: Icons.format_paint_outlined),
    CategoryModel(name: AppStrings.gardening, icon: Icons.park_outlined),
    CategoryModel(
      name: AppStrings.applianceRepair,
      icon: Icons.kitchen_outlined,
    ),
    CategoryModel(name: AppStrings.hvac, icon: Icons.ac_unit_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.services,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 8,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 20,
              crossAxisSpacing: 10,
              childAspectRatio: 0.75,
            ),
            itemBuilder: (context, index) {
              return CategoryItem(category: categories[index]);
            },
          ),
        ],
      ),
    );
  }
}
