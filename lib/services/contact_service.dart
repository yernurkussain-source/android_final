import 'package:url_launcher/url_launcher.dart';

class ContactService {
  const ContactService();

  Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: _clean(phone)));

  Future<bool> sms(String phone, String text) => _open(
        Uri(
          scheme: 'sms',
          path: _clean(phone),
          queryParameters: {'body': text},
        ),
      );

  Future<bool> navigate(double lat, double lng) => _open(
        Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '$lat,$lng',
          'travelmode': 'driving',
        }),
      );

  static String _clean(String phone) => phone.replaceAll(RegExp(r'[^\d+]'), '');

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
