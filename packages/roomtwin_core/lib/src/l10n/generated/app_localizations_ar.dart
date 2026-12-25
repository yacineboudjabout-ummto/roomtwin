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
      'ارسم غرفتك بكتابة أبعادها، أو افتح المثال لتتجول فيه.';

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

  @override
  String get drawRoom => 'ارسم غرفة';

  @override
  String get newRoom => 'غرفة جديدة';

  @override
  String get createRoom => 'أنشئ الغرفة';

  @override
  String get defaultRoomName => 'غرفتي';

  @override
  String get roomName => 'الاسم';

  @override
  String get shape => 'الشكل';

  @override
  String get shapeRectangle => 'مستطيل';

  @override
  String get shapeL => 'شكل L';

  @override
  String get roomWidth => 'العرض';

  @override
  String get roomDepth => 'العمق';

  @override
  String get cutWidth => 'عرض الزاوية الناقصة';

  @override
  String get cutDepth => 'عمق الزاوية الناقصة';

  @override
  String get previewEmpty => 'يظهر مخططك هنا أثناء الكتابة.';

  @override
  String get unitCm => 'سم';

  @override
  String get unitIn => 'بوصة';

  @override
  String get typeCm => 'اكتب رقمًا، مثل 420.';

  @override
  String get typeIn => 'اكتب طولًا، مثل 165 1/2.';

  @override
  String get viewPlan => 'مخطط';

  @override
  String get view3d => 'ثلاثي الأبعاد';

  @override
  String get viewList => 'قائمة';

  @override
  String get undo => 'تراجع';

  @override
  String get redo => 'إعادة';

  @override
  String get more => 'المزيد';

  @override
  String get rename => 'إعادة التسمية';

  @override
  String get save => 'حفظ';

  @override
  String get planHint => 'اضغط على جدار لكتابة طوله. اسحب زاوية لتحريكها.';

  @override
  String get planDescription =>
      'مخطط الغرفة. تحتوي القائمة على القياسات نفسها كنص.';

  @override
  String get sceneDescription =>
      'عرض ثلاثي الأبعاد للغرفة. اسحب للدوران حولها، وقرّب بإصبعين.';

  @override
  String get sceneHint =>
      'اسحب للدوران حول الغرفة. استخدم إصبعين للتحريك والتقريب.';

  @override
  String get sceneFailed => 'تعذر تشغيل العرض الثلاثي الأبعاد.';

  @override
  String get typeLength => 'اكتب الطول';

  @override
  String wallLength(int number) {
    return 'طول الجدار $number';
  }

  @override
  String get addOpening => 'أضف فتحة';

  @override
  String get addCorner => 'أضف زاوية';

  @override
  String get removeCorner => 'احذف الزاوية';

  @override
  String cornerNumber(int number) {
    return 'الزاوية $number';
  }

  @override
  String get change => 'تعديل';

  @override
  String get remove => 'حذف';

  @override
  String get openings => 'الأبواب والنوافذ';

  @override
  String get door => 'باب';

  @override
  String get window => 'نافذة';

  @override
  String get passage => 'ممر';

  @override
  String get openingWidth => 'عرض الفتحة';

  @override
  String get openingHeight => 'ارتفاع الفتحة';

  @override
  String get openingSill => 'الارتفاع عن الأرض';

  @override
  String get openingOffset => 'من الطرف الأيسر';

  @override
  String get openingOffsetHelp => 'عند النظر إلى الجدار من داخل الغرفة.';

  @override
  String get hinge => 'المفصلة';

  @override
  String get hingeLeft => 'يسار';

  @override
  String get hingeRight => 'يمين';

  @override
  String get opens => 'يفتح';

  @override
  String get opensInward => 'إلى الداخل';

  @override
  String get opensOutward => 'إلى الخارج';

  @override
  String get problemWallTooShort =>
      'أحد الجدران أقصر من 10 سم. تحقق من الرقم والوحدة.';

  @override
  String get problemWallTooLong =>
      'أحد الجدران أطول من 50 م. تحقق من الرقم والوحدة.';

  @override
  String get problemWallsCross => 'ستتقاطع هذه الجدران.';

  @override
  String get problemCeiling =>
      'يجب أن يكون السقف بين 1.5 م و10 م. تحقق من الرقم والوحدة.';

  @override
  String get problemOpeningOutsideWall => 'باب أو نافذة لا يتسع لها الجدار.';

  @override
  String get problemOpeningTooTall => 'باب أو نافذة أعلى من السقف.';

  @override
  String get problemOpeningsOverlap => 'فتحتان في المكان نفسه.';

  @override
  String get problemCornerHoldsOpening =>
      'هناك باب أو نافذة في الطريق. انقلها أولًا.';

  @override
  String get problemNoSuchPart => 'لم يعد هذا الجزء من الغرفة موجودًا.';
}
