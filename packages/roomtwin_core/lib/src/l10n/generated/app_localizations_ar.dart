// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'RoomTwin';

  @override
  String get roomsTitle => 'الغرف';

  @override
  String get roomsEmptyTitle => 'لا توجد غرف بعد';

  @override
  String get roomsEmptyBody =>
      'افتح غرفة المثال لترى القياسات وهامش الخطأ فيها.';

  @override
  String get openSample => 'افتح غرفة المثال';

  @override
  String get sampleRoomName => 'غرفة نوم للمثال';

  @override
  String get sampleBadge => 'مثال';

  @override
  String get loadFailed => 'تعذر تحميل غرفك.';

  @override
  String get saveFailed => 'تعذر حفظ التغيير. حاول مرة أخرى.';

  @override
  String get tryAgain => 'حاول مرة أخرى';

  @override
  String get settings => 'الإعدادات';

  @override
  String get floorArea => 'مساحة الأرضية';

  @override
  String get ceilingHeight => 'ارتفاع السقف';

  @override
  String get walls => 'الجدران';

  @override
  String wallNumber(int number) {
    return 'الجدار $number';
  }

  @override
  String lengthCm(String value) {
    return '$value سم';
  }

  @override
  String marginCm(String value) {
    return '±$value سم';
  }

  @override
  String lengthIn(String value) {
    return '$value بوصة';
  }

  @override
  String marginIn(String value) {
    return '±$value بوصة';
  }

  @override
  String areaM2(String value) {
    return '$value م²';
  }

  @override
  String marginM2(String value) {
    return '±$value م²';
  }

  @override
  String areaFt2(String value) {
    return '$value قدم²';
  }

  @override
  String marginFt2(String value) {
    return '±$value قدم²';
  }

  @override
  String get marginMeaning =>
      'العلامة الصفراء هي مقدار الخطأ المحتمل في كل قياس.';

  @override
  String get deleteRoom => 'احذف الغرفة';

  @override
  String deleteRoomQuestion(String name) {
    return 'هل تريد حذف «$name»؟';
  }

  @override
  String get deleteRoomBody =>
      'سيؤدي هذا إلى حذف الغرفة وتصاميمها من هذا الهاتف. لا يمكن التراجع عن ذلك.';

  @override
  String get keepRoom => 'احتفظ بها';

  @override
  String get roomMissing => 'لم تعد هذه الغرفة موجودة.';

  @override
  String get backToRooms => 'العودة إلى الغرف';

  @override
  String get problemTooFewCorners =>
      'لهذه الغرفة أقل من ثلاث زوايا، لذا لا يمكن قياسها.';

  @override
  String get problemNotFinite =>
      'إحدى الزوايا ليس لها موضع صالح. قس الغرفة من جديد.';

  @override
  String get problemNoArea =>
      'هذه الزوايا على خط واحد، فلا توجد أرضية لقياسها.';

  @override
  String get problemUncertainty =>
      'دقة قياس هذه الغرفة غير معروفة. قسها من جديد.';

  @override
  String get language => 'اللغة';

  @override
  String get units => 'الوحدات';

  @override
  String get appearance => 'المظهر';

  @override
  String get sameAsPhone => 'مثل الهاتف';

  @override
  String get centimetres => 'سنتيمتر';

  @override
  String get inches => 'بوصة';

  @override
  String get light => 'فاتح';

  @override
  String get dark => 'داكن';

  @override
  String get startupFailedTitle => 'تعذر تشغيل RoomTwin';

  @override
  String get startupFailedBody =>
      'لم يتم تحميل جزء من التطبيق. أعد تثبيت RoomTwin. إذا لم ينجح ذلك، أبلغ عن هذه الرسالة:';
}
