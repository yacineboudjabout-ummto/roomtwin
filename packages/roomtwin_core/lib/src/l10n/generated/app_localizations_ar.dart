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

  @override
  String get itemDesk => 'مكتب';

  @override
  String get itemDeskSmall => 'مكتب صغير';

  @override
  String get itemDeskStanding => 'مكتب قابل للرفع';

  @override
  String get itemDeskCornerLeft => 'مكتب زاوية، يسار';

  @override
  String get itemDeskCornerRight => 'مكتب زاوية، يمين';

  @override
  String get itemChairOffice => 'كرسي مكتب';

  @override
  String get itemChairDining => 'كرسي طعام';

  @override
  String get itemStool => 'كرسي بلا ظهر';

  @override
  String get itemArmchair => 'كرسي بذراعين';

  @override
  String get itemSofa2 => 'أريكة لشخصين';

  @override
  String get itemSofa3 => 'أريكة لثلاثة أشخاص';

  @override
  String get itemTableDining => 'طاولة طعام';

  @override
  String get itemTableRound => 'طاولة مستديرة';

  @override
  String get itemTableCoffee => 'طاولة قهوة';

  @override
  String get itemMonitor24 => 'شاشة 24 بوصة';

  @override
  String get itemMonitor27 => 'شاشة 27 بوصة';

  @override
  String get itemMonitor32 => 'شاشة 32 بوصة';

  @override
  String get itemMonitor34Wide => 'شاشة عريضة 34 بوصة';

  @override
  String get itemMonitor49Wide => 'شاشة عريضة 49 بوصة';

  @override
  String get itemMonitor27Arm => 'شاشة 27 بوصة على ذراع';

  @override
  String get itemPcTower => 'حاسوب مكتبي';

  @override
  String get itemLaptop => 'حاسوب محمول';

  @override
  String get itemSpeaker => 'مكبر صوت';

  @override
  String get itemBedSingle => 'سرير مفرد';

  @override
  String get itemBedDouble => 'سرير مزدوج';

  @override
  String get itemWardrobe => 'خزانة ملابس';

  @override
  String get itemBookcase => 'مكتبة كتب';

  @override
  String get itemShelfWall => 'رف جداري';

  @override
  String get itemDrawers => 'وحدة أدراج';

  @override
  String get itemTvStand => 'طاولة تلفاز';

  @override
  String get itemRug => 'سجادة';

  @override
  String get itemPlantFloor => 'نبتة أرضية';

  @override
  String get itemPlantSmall => 'نبتة صغيرة';

  @override
  String get itemLampFloor => 'مصباح أرضي';

  @override
  String get itemLampDesk => 'مصباح مكتب';

  @override
  String get itemLedStrip => 'شريط إضاءة LED';

  @override
  String get itemCustom => 'غرض';

  @override
  String get categoryWork => 'مكاتب';

  @override
  String get categorySeating => 'مقاعد';

  @override
  String get categoryTables => 'طاولات';

  @override
  String get categoryScreens => 'شاشات وأجهزة';

  @override
  String get categoryBedroom => 'أسرّة';

  @override
  String get categoryStorage => 'تخزين';

  @override
  String get categoryDecor => 'ديكور وإضاءة';

  @override
  String get addItem => 'أضف أثاثًا';

  @override
  String get customItem => 'مقاس خاص بك';

  @override
  String get customItemHint => 'اكتب العرض والعمق والارتفاع لأي شيء.';

  @override
  String get itemWidth => 'عرض الغرض';

  @override
  String get itemDepth => 'عمق الغرض';

  @override
  String get itemHeight => 'ارتفاع الغرض';

  @override
  String get itemRaised => 'الارتفاع عن الأرض';

  @override
  String get screenDiagonal => 'قطر الشاشة';

  @override
  String get typeDiagonal => 'اكتب عدد البوصات، مثل 27.';

  @override
  String get add => 'إضافة';

  @override
  String get editSize => 'المقاس';

  @override
  String get rotate => 'تدوير';

  @override
  String get lock => 'قفل';

  @override
  String get unlock => 'فتح القفل';

  @override
  String get duplicate => 'تكرار';

  @override
  String get furniture => 'الأثاث';

  @override
  String spare(String length) {
    return 'يتبقى $length';
  }

  @override
  String get spareNothing => 'لا يتبقى شيء';

  @override
  String tooWide(String length) {
    return 'أعرض بمقدار $length';
  }

  @override
  String tooDeep(String length) {
    return 'أعمق بمقدار $length';
  }

  @override
  String tooTall(String length) {
    return 'أطول بمقدار $length';
  }

  @override
  String fitYes(String detail) {
    return 'مناسب، $detail';
  }

  @override
  String fitTight(String detail) {
    return 'ضيق: $detail';
  }

  @override
  String fitNo(String detail) {
    return 'غير مناسب: $detail';
  }

  @override
  String get fitTightHelp => 'قس هذه المساحة بشريط القياس للتأكد.';

  @override
  String overlapsWall(String length) {
    return 'داخل الجدار بمقدار $length. حرّكه.';
  }

  @override
  String overlapsItem(String name, String length) {
    return 'في مكان $name نفسه. حرّكه $length.';
  }

  @override
  String get blocksDoor => 'لا يمكن فتح أحد الأبواب أو الوصول إليه.';

  @override
  String coversWindow(String length) {
    return 'يغطي $length من نافذة.';
  }

  @override
  String sticksOut(String length) {
    return 'يبرز $length عمّا يقف عليه.';
  }

  @override
  String deliveryYes(String length) {
    return 'يمر من الباب ويتبقى $length.';
  }

  @override
  String deliveryTilted(String length) {
    return 'يمر من الباب مائلًا ويتبقى $length.';
  }

  @override
  String get deliveryTight => 'قد لا يمر من الباب. الفرق أصغر من أن نجزم.';

  @override
  String deliveryNo(String length) {
    return 'أكبر من الباب بمقدار $length.';
  }

  @override
  String get deliveryNoDoor => 'أضف الباب لمعرفة إن كان يمكن إدخاله.';

  @override
  String get deliveryEstimate =>
      'تقدير لصندوق بهذا المقاس. لا يشمل الممرات والسلالم.';

  @override
  String noPlace(String name) {
    return 'لا يوجد مكان فارغ لـ $name. وُضع في الوسط مؤقتًا.';
  }

  @override
  String get problemItemSize => 'هذا المقاس غير ممكن. تحقق من الرقم والوحدة.';

  @override
  String get problemScanUnfinished => 'لم يكتمل المسح. حدّد كل الزوايا والسقف.';

  @override
  String sizeOf(String width, String depth, String height) {
    return '$width × $depth × $height';
  }
}
