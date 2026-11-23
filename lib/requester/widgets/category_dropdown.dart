import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../shared/constants/app_colors.dart';

class CategoryDropdown extends StatefulWidget {
  final bool isMultiSelect;
  final List<String> categories;
  final List<String> selectedValues;
  final String hint;
  final ValueChanged<List<String>> onChanged;
  final String? Function(List<String>?)? validator;
  final bool showBorder;
  final Color? fillColor;
  final IconData? icon;
  final Color? iconColor;
  final bool hasError;
  final String? errorText;
  final bool isLoading;

  const CategoryDropdown({
    super.key,
    required this.isMultiSelect,
    required this.categories,
    required this.selectedValues,
    required this.hint,
    required this.onChanged,
    this.validator,
    this.showBorder = false,
    this.fillColor,
    this.icon,
    this.iconColor,
    this.hasError = false,
    this.errorText,
    this.isLoading = false,
  });

  @override
  State<CategoryDropdown> createState() => _CategoryDropdownState();
}

class _CategoryDropdownState extends State<CategoryDropdown> {
  void _showSelectionSheet(FormFieldState<List<String>> state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _CategorySelectionSheet(
          isMultiSelect: widget.isMultiSelect,
          categories: widget.categories,
          initialSelectedValues: widget.selectedValues,
          onSelectionChanged: (values) {
            widget.onChanged(values);
            state.didChange(values);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormField<List<String>>(
      initialValue: widget.selectedValues,
      validator: widget.validator,
      builder: (FormFieldState<List<String>> state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _showSelectionSheet(state),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: widget.fillColor ?? AppColors.textFieldBackground,
                  borderRadius: BorderRadius.circular(15),
                  border: (widget.hasError || state.hasError)
                      ? Border.all(color: Colors.red.shade400, width: 1)
                      : widget.showBorder
                      ? Border.all(color: Colors.grey[300]!)
                      : null,
                ),
                child: Row(
                  crossAxisAlignment:
                      widget.isMultiSelect && widget.selectedValues.isNotEmpty
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  children: [
                    Icon(
                      widget.icon ?? Icons.label_outline,
                      color: widget.iconColor ?? const Color(0xFF0F766E),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: widget.selectedValues.isEmpty
                          ? Text(
                              widget.hint,
                              style: GoogleFonts.poppins(
                                color: AppColors.hint.withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                            )
                          : widget.isMultiSelect
                          ? Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.selectedValues.map((val) {
                                return Chip(
                                  label: Text(
                                    val,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                  backgroundColor: AppColors.primary,
                                  deleteIconColor: AppColors.accent,
                                  onDeleted: () {
                                    final newValues = List<String>.from(
                                      widget.selectedValues,
                                    )..remove(val);
                                    widget.onChanged(newValues);
                                    state.didChange(newValues);
                                  },
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: EdgeInsets.zero,
                                );
                              }).toList(),
                            )
                          : Text(
                              widget.selectedValues.first,
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF1F2937),
                                fontSize: 14,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    widget.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF0F766E),
                            ),
                          )
                        : Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.hint,
                            size: 24,
                          ),
                  ],
                ),
              ),
            ),
            if (widget.hasError || state.hasError) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  widget.errorText ?? state.errorText ?? '',
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CategorySelectionSheet extends StatefulWidget {
  final bool isMultiSelect;
  final List<String> categories;
  final List<String> initialSelectedValues;
  final ValueChanged<List<String>> onSelectionChanged;

  const _CategorySelectionSheet({
    required this.isMultiSelect,
    required this.categories,
    required this.initialSelectedValues,
    required this.onSelectionChanged,
  });

  @override
  State<_CategorySelectionSheet> createState() =>
      _CategorySelectionSheetState();
}

class _CategorySelectionSheetState extends State<_CategorySelectionSheet> {
  late List<String> _selectedValues;
  String _searchQuery = '';
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _selectedValues = List.from(widget.initialSelectedValues);
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredCategories = widget.categories
        .where((cat) => cat.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search categories...',
                hintStyle: GoogleFonts.poppins(color: AppColors.hint),
                prefixIcon: const Icon(Icons.search, color: AppColors.hint),
                filled: true,
                fillColor: AppColors.textFieldBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              style: GoogleFonts.poppins(),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filteredCategories.isEmpty
                ? Center(
                    child: Text(
                      'No categories found',
                      style: GoogleFonts.poppins(
                        color: AppColors.hint,
                        fontSize: 14,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredCategories.length,
                    itemBuilder: (context, index) {
                      final category = filteredCategories[index];
                      final isSelected = _selectedValues.contains(category);

                      return ListTile(
                        title: Text(
                          category,
                          style: GoogleFonts.poppins(
                            color: AppColors.text,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: widget.isMultiSelect
                            ? Checkbox(
                                value: isSelected,
                                activeColor: AppColors.primary,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedValues.add(category);
                                    } else {
                                      _selectedValues.remove(category);
                                    }
                                  });
                                  widget.onSelectionChanged(_selectedValues);
                                },
                              )
                            : isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                              )
                            : null,
                        onTap: () {
                          if (widget.isMultiSelect) {
                            setState(() {
                              if (isSelected) {
                                _selectedValues.remove(category);
                              } else {
                                _selectedValues.add(category);
                              }
                            });
                            widget.onSelectionChanged(_selectedValues);
                          } else {
                            setState(() {
                              _selectedValues = [category];
                            });
                            widget.onSelectionChanged(_selectedValues);
                            Navigator.pop(context);
                          }
                        },
                      );
                    },
                  ),
          ),
          if (widget.isMultiSelect) ...[
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    'Done',
                    style: GoogleFonts.poppins(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
