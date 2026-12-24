import 'package:dio/dio.dart';
import '../../../core/utils/phone_validator.dart';

Map<String, String> addressSuggestion(Map data, {required bool separateArea}) {
  final features = data['features'] as List?;
  final properties = features?.firstOrNull?['properties'] as Map?;
  if (properties == null) return {};
  String part(String key) => properties[key]?.toString().trim() ?? '';
  String first(List<String> keys) =>
      keys.map(part).where((s) => s.isNotEmpty).firstOrNull ?? '';
  final city = first(['city', 'town', 'village', 'locality']);
  final area = first(['district', 'neighbourhood', 'suburb']);
  final pin = PhoneValidator.asciiDigits(part('postcode'));
  final street = [
    part('housenumber'),
    part('street'),
    if (!separateArea && area != city) area,
  ].where((s) => s.isNotEmpty).toSet().join(', ');
  return {
    if (street.isNotEmpty && street.length <= 500) 'lines': street,
    if (separateArea && area.isNotEmpty && area != city && area.length <= 100)
      'area': area,
    if (city.isNotEmpty && city.length <= 100) 'city': city,
    if (RegExp(r'^[1-9]\d{5}$').hasMatch(pin)) 'pincode': pin,
  };
}

Future<Map<String, String>> reverseAddress(
  double lat,
  double lon, {
  required bool separateArea,
}) async {
  // Keep business credentials and the API client's interceptors out of this request.
  final client = Dio();
  try {
    final result = await client
        .get<Map>(
          'https://photon.komoot.io/reverse',
          queryParameters: {
            'lat': lat.toStringAsFixed(5),
            'lon': lon.toStringAsFixed(5),
            'limit': 1,
          },
        )
        .timeout(const Duration(seconds: 6));
    return addressSuggestion(result.data ?? {}, separateArea: separateArea);
  } finally {
    client.close(force: true);
  }
}
