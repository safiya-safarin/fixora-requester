import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';

import '../../models/rfq_draft.dart';
import '../../../shared/models/upload_file_data.dart';
import '../../providers/attachment_upload_provider.dart';
import '../../providers/submit_provider.dart';
import '../../providers/rfq_list_provider.dart';
import '../../widgets/create_rfq/rfq_step_header_widget.dart';
import 'rfq_submitted_screen.dart';

enum AttachmentCategory { photos, videos, floorPlans, additional }

class UploadedItem {
  final String id;
  final String name;
  final String size;
  final int sizeBytes;
  final String path;
  final AttachmentCategory category;
  Uint8List? bytes;
  double progress;
  bool isUploading;

  UploadedItem({
    required this.id,
    required this.name,
    required this.size,
    required this.sizeBytes,
    required this.path,
    required this.category,
    this.bytes,
    this.progress = 1.0,
    this.isUploading = false,
  });
}

class AttachmentsScreen extends StatefulWidget {
  final RfqDraft draft;

  const AttachmentsScreen({super.key, required this.draft});

  @override
  State<AttachmentsScreen> createState() => AttachmentsScreenState();
}

class AttachmentsScreenState extends State<AttachmentsScreen> {
  bool _isSubmitting = false;
  final List<UploadedItem> _uploadedFiles = [];
  final ImagePicker _imagePicker = ImagePicker();
  final Uuid _uuid = const Uuid();

  @visibleForTesting
  void addFileForTesting(
    String name,
    AttachmentCategory category, {
    String? path,
  }) {
    final effectivePath = path ?? (kIsWeb ? '' : '/mock/path/$name');
    _addFile(
      effectivePath,
      name,
      1024,
      category,
      bytes: Uint8List.fromList([1, 2, 3]),
    );
  }

  @visibleForTesting
  void removeFirstFileForTesting() {
    if (_uploadedFiles.isNotEmpty) {
      _removeFile(_uploadedFiles.first);
    }
  }

  int get _completedCategoriesCount {
    final populated = <AttachmentCategory>{};
    for (final item in _uploadedFiles) {
      if (item.name.trim().isNotEmpty &&
          (item.path.trim().isNotEmpty ||
              (item.bytes != null && item.bytes!.isNotEmpty))) {
        populated.add(item.category);
      }
    }
    return populated.length;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    var i = (log(bytes) / log(1024)).floor();
    if (i >= suffixes.length) i = suffixes.length - 1;
    return '${(bytes / pow(1024, i)).toStringAsFixed(1)} ${suffixes[i]}';
  }

  IconData _getFileIcon(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.zip') ||
        lower.endsWith('.rar') ||
        lower.endsWith('.7z')) {
      return Icons.folder_zip_outlined;
    }
    if (lower.endsWith('.pdf') ||
        lower.endsWith('.dwg') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.docx')) {
      return Icons.description_outlined;
    }
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.heic')) {
      return Icons.image_outlined;
    }
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mkv')) {
      return Icons.movie_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  void _addFile(
    String path,
    String name,
    int sizeBytes,
    AttachmentCategory category, {
    Uint8List? bytes,
  }) {
    final item = UploadedItem(
      id: _uuid.v4(),
      name: name,
      size: _formatBytes(sizeBytes),
      sizeBytes: sizeBytes,
      path: path,
      category: category,
      bytes: bytes,
      isUploading: false,
      progress: 1.0,
    );

    setState(() {
      _uploadedFiles.add(item);
    });

    widget.draft.uploadedFiles = _uploadedFiles.map((e) => e.path).toList();
  }

  void _removeFile(UploadedItem item) {
    setState(() {
      _uploadedFiles.removeWhere((e) => e.id == item.id);
    });
    widget.draft.uploadedFiles = _uploadedFiles.map((e) => e.path).toList();
  }

  Future<void> _pickImages(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final XFile? photo = await _imagePicker.pickImage(
          source: source,
          imageQuality: 80,
          maxWidth: 1920,
          maxHeight: 1920,
        );
        if (photo != null) {
          final int length = await photo.length();
          _addFile(
            photo.path,
            photo.name,
            length,
            AttachmentCategory.photos,
            bytes: kIsWeb ? await photo.readAsBytes() : null,
          );
        }
      } else {
        final List<XFile> photos = await _imagePicker.pickMultiImage(
          imageQuality: 80,
          maxWidth: 1920,
          maxHeight: 1920,
        );
        for (var photo in photos) {
          final int length = await photo.length();
          _addFile(
            photo.path,
            photo.name,
            length,
            AttachmentCategory.photos,
            bytes: kIsWeb ? await photo.readAsBytes() : null,
          );
        }
      }
    } catch (e) {
      debugPrint("Error picking images: $e");
    }
  }

  Future<void> _pickVideos(ImageSource source) async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 5),
      );
      if (video != null) {
        int length = await video.length();
        if (length > 200 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Video exceeds 200MB limit.')),
            );
          }
          return;
        }
        _addFile(
          video.path,
          video.name,
          length,
          AttachmentCategory.videos,
          bytes: kIsWeb ? await video.readAsBytes() : null,
        );
      }
    } catch (e) {
      debugPrint("Error picking videos: $e");
    }
  }

  Future<void> _pickFiles(
    AttachmentCategory category,
    FileType type, {
    List<String>? allowedExtensions,
  }) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
        withData: kIsWeb,
      );

      if (result != null) {
        for (var file in result.files) {
          String safePath = kIsWeb ? '' : (file.path ?? '');
          _addFile(safePath, file.name, file.size, category, bytes: file.bytes);
        }
      }
    } catch (e) {
      debugPrint("Error picking files: $e");
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF005C55)),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library,
                color: Color(0xFF005C55),
              ),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Cancel', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showVideoSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.videocam, color: Color(0xFF005C55)),
              title: const Text('Record Video'),
              onTap: () {
                Navigator.pop(context);
                _pickVideos(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.video_library,
                color: Color(0xFF005C55),
              ),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickVideos(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Cancel', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: const Color(0xFF94A3B8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadedFileCard(UploadedItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // File Icon Box
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getFileIcon(item.name),
              color: const Color(0xFF64748B),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Name and Size
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  item.size,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          // Checkmark Icon
          const Icon(Icons.check_rounded, color: Color(0xFF10B981), size: 20),
          const SizedBox(width: 6),
          // Delete Button
          InkWell(
            onTap: () => _removeFile(item),
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(4.0),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onContinue() async {
    if (_isSubmitting) return;

    if (widget.draft.projectRequestId == null ||
        widget.draft.projectRequestId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invalid project request. Please restart the request flow.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final fileDataList = _uploadedFiles
          .where((e) => !kIsWeb ? e.path.isNotEmpty : e.bytes != null)
          .map(
            (e) => UploadFileData(
              path: e.path,
              name: e.name,
              sizeBytes: e.sizeBytes,
              bytes: e.bytes,
            ),
          )
          .toList();

      // 1. If user provided attachments, upload them first
      if (fileDataList.isNotEmpty) {
        AttachmentUploadProvider? uploadProvider;
        try {
          uploadProvider = Provider.of<AttachmentUploadProvider>(
            context,
            listen: false,
          );
        } catch (_) {}

        if (uploadProvider != null) {
          final uploadSuccess = await uploadProvider.uploadAttachments(
            widget.draft.projectRequestId!,
            fileDataList,
          );

          if (!mounted) return;

          if (!uploadSuccess) {
            setState(() => _isSubmitting = false);
            final error =
                uploadProvider.errorMessage ?? 'Failed to upload attachments.';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error), backgroundColor: Colors.red),
            );
            return;
          }
        }
      }

      // 2. Submit Project Request
      final submitProvider = Provider.of<SubmitProvider>(
        context,
        listen: false,
      );
      final requestNumber = await submitProvider.submitProject(
        widget.draft.projectRequestId!,
      );

      if (!mounted) return;

      if (requestNumber == null || requestNumber.isEmpty) {
        setState(() => _isSubmitting = false);
        final error =
            submitProvider.errorMessage ??
            'Submission failed. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
        return;
      }

      widget.draft.requestNumber = requestNumber;

      try {
        Provider.of<RfqListProvider>(
          context,
          listen: false,
        ).fetchRfqs(force: true);
      } catch (_) {}

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RfqSubmittedScreen(draft: widget.draft),
        ),
      );
    } catch (e) {
      debugPrint('Submission error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const RfqStepHeaderWidget(
        title: 'Schedule',
        stepText: 'STEP 5 OF 6',
        currentStep: 5,
        titleColor: Color(0xFF005C55),
        showNotificationIcon: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Supporting Documents Heading Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Supporting Documents',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Upload files that help providers understand your project and prepare accurate quotations.',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2-Column Document Upload Grid (Matching reference screenshot)
              Row(
                children: [
                  Expanded(
                    child: _buildUploadTile(
                      title: 'Site Photos',
                      subtitle: 'JPG, PNG, HEIC',
                      icon: Icons.camera_alt_outlined,
                      iconBgColor: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF3B82F6),
                      onTap: _showImageSourceSheet,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildUploadTile(
                      title: 'Site video',
                      subtitle: 'MP4, MOV',
                      icon: Icons.videocam_outlined,
                      iconBgColor: const Color(0xFFFAF5FF),
                      iconColor: const Color(0xFFA855F7),
                      onTap: _showVideoSourceSheet,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildUploadTile(
                      title: 'Floor Plans',
                      subtitle: 'PDF, DWG',
                      icon: Icons.table_chart_outlined,
                      iconBgColor: const Color(0xFFFFFBEB),
                      iconColor: const Color(0xFFD97706),
                      onTap: () => _pickFiles(
                        AttachmentCategory.floorPlans,
                        FileType.custom,
                        allowedExtensions: ['pdf', 'dwg'],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildUploadTile(
                      title: 'Additional Docs',
                      subtitle: 'Risk Assessment, etc.',
                      icon: Icons.assignment_outlined,
                      iconBgColor: const Color(0xFFECFDF5),
                      iconColor: const Color(0xFF10B981),
                      onTap: () => _pickFiles(
                        AttachmentCategory.additional,
                        FileType.any,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Upload Progress Section
              Consumer<AttachmentUploadProvider>(
                builder: (context, uploadProvider, child) {
                  final isUploading = uploadProvider.isLoading;
                  final completedCategories = _completedCategoriesCount;

                  final int percent = isUploading
                      ? (uploadProvider.uploadProgress * 100).toInt()
                      : ((completedCategories / 4) * 100).toInt();

                  final String progressText = isUploading
                      ? '${(uploadProvider.uploadProgress * 4).floor()} of 4 files uploaded'
                      : '$completedCategories of 4 files uploaded';

                  final double progressValue = isUploading
                      ? uploadProvider.uploadProgress.clamp(0.0, 1.0)
                      : (completedCategories / 4.0).clamp(0.0, 1.0);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'UPLOAD PROGRESS',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: RichText(
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$percent%',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF005C55),
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' - $progressText',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progressValue,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF005C55),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              // Uploaded File List
              if (_uploadedFiles.isNotEmpty) ...[
                ..._uploadedFiles.map(_buildUploadedFileCard),
                const SizedBox(height: 10),
              ],

              // Informational Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2.0),
                      child: Icon(
                        Icons.info_outline,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Uploading more documents helps providers submit faster and more accurate quotations.',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF475569),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Bottom Continue Button
              Consumer2<AttachmentUploadProvider, SubmitProvider>(
                builder: (context, uploadProvider, submitProvider, child) {
                  final isLoading =
                      _isSubmitting ||
                      uploadProvider.isLoading ||
                      submitProvider.isLoading;

                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _onContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF005C55),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 0,
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Continue',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
