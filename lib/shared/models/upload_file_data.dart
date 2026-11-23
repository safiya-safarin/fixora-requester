import 'dart:math';
import 'dart:typed_data';

class UploadFileData {
  final String path;
  final String name;
  final int sizeBytes;
  final Uint8List? bytes;
  final String? customMimeType;

  UploadFileData({
    required this.path,
    required this.name,
    required this.sizeBytes,
    this.bytes,
    this.customMimeType,
  });

  String get extension {
    final parts = name.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  String get mimeType {
    if (customMimeType != null && customMimeType!.isNotEmpty) {
      return customMimeType!;
    }
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
      case 'heif':
        return 'image/heic';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'xls':
      case 'xlsx':
        return 'application/vnd.ms-excel';
      case 'zip':
        return 'application/zip';
      default:
        return 'application/octet-stream';
    }
  }

  String get formattedSize {
    if (sizeBytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var i = (log(sizeBytes) / log(1024)).floor();
    if (i >= suffixes.length) i = suffixes.length - 1;
    return '${(sizeBytes / pow(1024, i)).toStringAsFixed(1)} ${suffixes[i]}';
  }
}
