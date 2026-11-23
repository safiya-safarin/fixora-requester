import '../constants/api_list.dart';

class ImageUrlHelper {
  static String? getProfileImageUrl(String? companyLogo) {
    if (companyLogo == null || companyLogo.trim().isEmpty) {
      return null;
    }

    if (companyLogo.startsWith('http://') ||
        companyLogo.startsWith('https://')) {
      return companyLogo;
    }

    return '${ApiList.baseUrl}${companyLogo.startsWith('/') ? '' : '/'}$companyLogo';
  }
}
