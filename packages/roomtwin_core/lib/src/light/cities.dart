import 'package:flutter/foundation.dart';

import '../l10n/generated/app_localizations.dart';

/// A place to pick instead of sharing one's position. Coordinates are those of
/// the city centre, to about a tenth of a degree, which moves the sun by less
/// than half a minute.
@immutable
class City {
  const City(
    this.id,
    this.latitude,
    this.longitude,
    this.zone, {
    required this.en,
    required this.ar,
    String? fr,
  }) : fr = fr ?? en;

  /// Stored with rooms, so never change one.
  final String id;
  final double latitude;
  final double longitude;

  /// Name in the IANA time zone database. Zones that always agree share one
  /// name there, such as Dakar and Abidjan.
  final String zone;
  final String en;
  final String fr;
  final String ar;

  String name(AppLocalizations l10n) => switch (l10n.localeName) {
    'fr' => fr,
    'ar' => ar,
    _ => en,
  };

  /// Finds a city by its name in any language, or part of it.
  bool matches(String text) {
    final wanted = _plain(text);
    return [en, fr, ar].any((name) => _plain(name).contains(wanted));
  }

  static String _plain(String text) => text
      .toLowerCase()
      .trim()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâäáã]'), 'a')
      .replaceAll(RegExp('[îïí]'), 'i')
      .replaceAll(RegExp('[ôöóø]'), 'o')
      .replaceAll(RegExp('[ûüùú]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll(RegExp("[-'’]"), ' ');
}

City? cityOf(String? id) => cities.where((city) => city.id == id).firstOrNull;

const _dz = 'Africa/Algiers';

const cities = [
  City('algiers', 36.75, 3.06, _dz, en: 'Algiers', fr: 'Alger', ar: 'الجزائر'),
  City('oran', 35.70, -0.63, _dz, en: 'Oran', ar: 'وهران'),
  City('constantine', 36.37, 6.61, _dz, en: 'Constantine', ar: 'قسنطينة'),
  City('annaba', 36.90, 7.77, _dz, en: 'Annaba', ar: 'عنابة'),
  City('blida', 36.47, 2.83, _dz, en: 'Blida', ar: 'البليدة'),
  City('batna', 35.56, 6.17, _dz, en: 'Batna', ar: 'باتنة'),
  City('setif', 36.19, 5.41, _dz, en: 'Setif', fr: 'Sétif', ar: 'سطيف'),
  City('bejaia', 36.75, 5.08, _dz, en: 'Bejaia', fr: 'Béjaïa', ar: 'بجاية'),
  City('tizi-ouzou', 36.72, 4.05, _dz, en: 'Tizi Ouzou', ar: 'تيزي وزو'),
  City('tlemcen', 34.88, -1.32, _dz, en: 'Tlemcen', ar: 'تلمسان'),
  City('biskra', 34.85, 5.73, _dz, en: 'Biskra', ar: 'بسكرة'),
  City('ouargla', 31.95, 5.32, _dz, en: 'Ouargla', ar: 'ورقلة'),
  City(
    'ghardaia',
    32.49,
    3.67,
    _dz,
    en: 'Ghardaia',
    fr: 'Ghardaïa',
    ar: 'غرداية',
  ),
  City('bechar', 31.62, -2.22, _dz, en: 'Bechar', fr: 'Béchar', ar: 'بشار'),
  City('tamanrasset', 22.79, 5.52, _dz, en: 'Tamanrasset', ar: 'تمنراست'),
  City('tunis', 36.81, 10.18, 'Africa/Tunis', en: 'Tunis', ar: 'تونس'),
  City(
    'casablanca',
    33.57,
    -7.59,
    'Africa/Casablanca',
    en: 'Casablanca',
    ar: 'الدار البيضاء',
  ),
  City('rabat', 34.02, -6.84, 'Africa/Casablanca', en: 'Rabat', ar: 'الرباط'),
  City(
    'marrakesh',
    31.63,
    -8.00,
    'Africa/Casablanca',
    en: 'Marrakesh',
    fr: 'Marrakech',
    ar: 'مراكش',
  ),
  City('tripoli', 32.89, 13.19, 'Africa/Tripoli', en: 'Tripoli', ar: 'طرابلس'),
  City(
    'nouakchott',
    18.08,
    -15.98,
    'Africa/Abidjan',
    en: 'Nouakchott',
    ar: 'نواكشوط',
  ),
  City(
    'cairo',
    30.04,
    31.24,
    'Africa/Cairo',
    en: 'Cairo',
    fr: 'Le Caire',
    ar: 'القاهرة',
  ),
  City(
    'khartoum',
    15.50,
    32.56,
    'Africa/Khartoum',
    en: 'Khartoum',
    ar: 'الخرطوم',
  ),
  City('dakar', 14.72, -17.47, 'Africa/Abidjan', en: 'Dakar', ar: 'داكار'),
  City('abidjan', 5.36, -4.01, 'Africa/Abidjan', en: 'Abidjan', ar: 'أبيدجان'),
  City('lagos', 6.52, 3.38, 'Africa/Lagos', en: 'Lagos', ar: 'لاغوس'),
  City('nairobi', -1.29, 36.82, 'Africa/Nairobi', en: 'Nairobi', ar: 'نيروبي'),
  City(
    'johannesburg',
    -26.20,
    28.05,
    'Africa/Johannesburg',
    en: 'Johannesburg',
    ar: 'جوهانسبرغ',
  ),
  City(
    'beirut',
    33.89,
    35.50,
    'Asia/Beirut',
    en: 'Beirut',
    fr: 'Beyrouth',
    ar: 'بيروت',
  ),
  City(
    'damascus',
    33.51,
    36.29,
    'Asia/Damascus',
    en: 'Damascus',
    fr: 'Damas',
    ar: 'دمشق',
  ),
  City('amman', 31.95, 35.93, 'Asia/Amman', en: 'Amman', ar: 'عمّان'),
  City(
    'jerusalem',
    31.78,
    35.22,
    'Asia/Jerusalem',
    en: 'Jerusalem',
    fr: 'Jérusalem',
    ar: 'القدس',
  ),
  City(
    'baghdad',
    33.31,
    44.37,
    'Asia/Baghdad',
    en: 'Baghdad',
    fr: 'Bagdad',
    ar: 'بغداد',
  ),
  City(
    'riyadh',
    24.71,
    46.68,
    'Asia/Riyadh',
    en: 'Riyadh',
    fr: 'Riyad',
    ar: 'الرياض',
  ),
  City(
    'jeddah',
    21.49,
    39.19,
    'Asia/Riyadh',
    en: 'Jeddah',
    fr: 'Djeddah',
    ar: 'جدة',
  ),
  City(
    'kuwait',
    29.38,
    47.98,
    'Asia/Riyadh',
    en: 'Kuwait City',
    fr: 'Koweït',
    ar: 'الكويت',
  ),
  City('doha', 25.29, 51.53, 'Asia/Qatar', en: 'Doha', ar: 'الدوحة'),
  City(
    'dubai',
    25.20,
    55.27,
    'Asia/Dubai',
    en: 'Dubai',
    fr: 'Dubaï',
    ar: 'دبي',
  ),
  City(
    'istanbul',
    41.01,
    28.98,
    'Europe/Istanbul',
    en: 'Istanbul',
    ar: 'إسطنبول',
  ),
  City(
    'tehran',
    35.69,
    51.39,
    'Asia/Tehran',
    en: 'Tehran',
    fr: 'Téhéran',
    ar: 'طهران',
  ),
  City('paris', 48.86, 2.35, 'Europe/Paris', en: 'Paris', ar: 'باريس'),
  City(
    'marseille',
    43.30,
    5.37,
    'Europe/Paris',
    en: 'Marseille',
    ar: 'مرسيليا',
  ),
  City('lyon', 45.76, 4.84, 'Europe/Paris', en: 'Lyon', ar: 'ليون'),
  City('toulouse', 43.60, 1.44, 'Europe/Paris', en: 'Toulouse', ar: 'تولوز'),
  City('lille', 50.63, 3.06, 'Europe/Paris', en: 'Lille', ar: 'ليل'),
  City('bordeaux', 44.84, -0.58, 'Europe/Paris', en: 'Bordeaux', ar: 'بوردو'),
  City(
    'brussels',
    50.85,
    4.35,
    'Europe/Brussels',
    en: 'Brussels',
    fr: 'Bruxelles',
    ar: 'بروكسل',
  ),
  City(
    'geneva',
    46.20,
    6.14,
    'Europe/Zurich',
    en: 'Geneva',
    fr: 'Genève',
    ar: 'جنيف',
  ),
  City(
    'london',
    51.51,
    -0.13,
    'Europe/London',
    en: 'London',
    fr: 'Londres',
    ar: 'لندن',
  ),
  City('dublin', 53.35, -6.26, 'Europe/Dublin', en: 'Dublin', ar: 'دبلن'),
  City('madrid', 40.42, -3.70, 'Europe/Madrid', en: 'Madrid', ar: 'مدريد'),
  City(
    'barcelona',
    41.39,
    2.17,
    'Europe/Madrid',
    en: 'Barcelona',
    fr: 'Barcelone',
    ar: 'برشلونة',
  ),
  City(
    'lisbon',
    38.72,
    -9.14,
    'Europe/Lisbon',
    en: 'Lisbon',
    fr: 'Lisbonne',
    ar: 'لشبونة',
  ),
  City('rome', 41.90, 12.50, 'Europe/Rome', en: 'Rome', ar: 'روما'),
  City('berlin', 52.52, 13.41, 'Europe/Berlin', en: 'Berlin', ar: 'برلين'),
  City(
    'amsterdam',
    52.37,
    4.90,
    'Europe/Brussels',
    en: 'Amsterdam',
    ar: 'أمستردام',
  ),
  City(
    'vienna',
    48.21,
    16.37,
    'Europe/Vienna',
    en: 'Vienna',
    fr: 'Vienne',
    ar: 'فيينا',
  ),
  City(
    'athens',
    37.98,
    23.73,
    'Europe/Athens',
    en: 'Athens',
    fr: 'Athènes',
    ar: 'أثينا',
  ),
  City(
    'stockholm',
    59.33,
    18.07,
    'Europe/Berlin',
    en: 'Stockholm',
    ar: 'ستوكهولم',
  ),
  City(
    'warsaw',
    52.23,
    21.01,
    'Europe/Warsaw',
    en: 'Warsaw',
    fr: 'Varsovie',
    ar: 'وارسو',
  ),
  City(
    'moscow',
    55.76,
    37.62,
    'Europe/Moscow',
    en: 'Moscow',
    fr: 'Moscou',
    ar: 'موسكو',
  ),
  City(
    'montreal',
    45.50,
    -73.57,
    'America/Toronto',
    en: 'Montreal',
    fr: 'Montréal',
    ar: 'مونتريال',
  ),
  City(
    'toronto',
    43.65,
    -79.38,
    'America/Toronto',
    en: 'Toronto',
    ar: 'تورونتو',
  ),
  City(
    'new-york',
    40.71,
    -74.01,
    'America/New_York',
    en: 'New York',
    ar: 'نيويورك',
  ),
  City(
    'chicago',
    41.88,
    -87.63,
    'America/Chicago',
    en: 'Chicago',
    ar: 'شيكاغو',
  ),
  City(
    'los-angeles',
    34.05,
    -118.24,
    'America/Los_Angeles',
    en: 'Los Angeles',
    ar: 'لوس أنجلوس',
  ),
  City(
    'mexico-city',
    19.43,
    -99.13,
    'America/Mexico_City',
    en: 'Mexico City',
    fr: 'Mexico',
    ar: 'مكسيكو',
  ),
  City(
    'sao-paulo',
    -23.55,
    -46.63,
    'America/Sao_Paulo',
    en: 'Sao Paulo',
    fr: 'São Paulo',
    ar: 'ساو باولو',
  ),
  City(
    'buenos-aires',
    -34.60,
    -58.38,
    'America/Argentina/Buenos_Aires',
    en: 'Buenos Aires',
    ar: 'بوينس آيرس',
  ),
  City('delhi', 28.61, 77.21, 'Asia/Kolkata', en: 'Delhi', ar: 'دلهي'),
  City(
    'mumbai',
    19.08,
    72.88,
    'Asia/Kolkata',
    en: 'Mumbai',
    fr: 'Bombay',
    ar: 'مومباي',
  ),
  City(
    'singapore',
    1.35,
    103.82,
    'Asia/Singapore',
    en: 'Singapore',
    fr: 'Singapour',
    ar: 'سنغافورة',
  ),
  City('jakarta', -6.21, 106.85, 'Asia/Jakarta', en: 'Jakarta', ar: 'جاكرتا'),
  City(
    'beijing',
    39.90,
    116.41,
    'Asia/Shanghai',
    en: 'Beijing',
    fr: 'Pékin',
    ar: 'بكين',
  ),
  City(
    'seoul',
    37.57,
    126.98,
    'Asia/Seoul',
    en: 'Seoul',
    fr: 'Séoul',
    ar: 'سيول',
  ),
  City('tokyo', 35.68, 139.69, 'Asia/Tokyo', en: 'Tokyo', ar: 'طوكيو'),
  City('sydney', -33.87, 151.21, 'Australia/Sydney', en: 'Sydney', ar: 'سيدني'),
];
