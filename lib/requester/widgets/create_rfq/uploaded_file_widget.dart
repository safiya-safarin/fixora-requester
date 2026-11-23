import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UploadedFileWidget extends StatelessWidget {
  final String filename;
  final String size;
  final VoidCallback? onDelete;
  final VoidCallback? onPreview;
  final bool isUploading;
  final double progress; // 0.0 to 1.0
  final IconData? iconData;

  const UploadedFileWidget({
    super.key,
    required this.filename,
    required this.size,
    this.onDelete,
    this.onPreview,
    this.isUploading = false,
    this.progress = 0.0,
    this.iconData,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (onPreview != null && !isUploading) {
          onPreview!();
        }
      },
      child: Container(
        height: 64,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(left: 16, right: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(
              iconData ?? Icons.insert_drive_file_outlined,
              color: Colors.grey[500],
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    filename,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F2937),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    isUploading
                        ? 'Uploading ${(progress * 100).toInt()}%'
                        : size,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            if (isUploading)
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2.5,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF0F766E),
                  ),
                  backgroundColor: const Color(0xFFE7ECF8),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F766E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                color: Color(0xFFEF4444),
                size: 20,
              ),
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}
