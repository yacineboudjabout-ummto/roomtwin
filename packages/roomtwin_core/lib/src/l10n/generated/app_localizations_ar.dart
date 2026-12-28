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
      'امسح غرفتك بالكاميرا، أو ارسمها بكتابة أبعادها.';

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

  @override
  String get scanRoom => 'امسح غرفة';

  @override
  String get scanIntroTitle => 'قِس بكاميرا هاتفك';

  @override
  String get scanStep1 => 'قف داخل الغرفة وحرّك الهاتف ببطء حتى يجد الأرضية.';

  @override
  String get scanStep2 =>
      'قف حيث ترى زوايا الأرضية. ضع العلامة على كل زاوية وحدّدها، ثم عد إلى الأولى. إذا أخفى الأثاث زاوية، فصوّب نحو مكانها المتوقع.';

  @override
  String get scanStep3 =>
      'صوّب نحو التقاء جدار بالسقف لقياس الارتفاع. يمكنك أيضًا كتابته.';

  @override
  String get scanAccuracy =>
      'المسح أقل دقة من شريط القياس. قياس جدار واحد بعد ذلك يصحّح الغرفة كلها.';

  @override
  String get scanPrivacy =>
      'تبقى صورة الكاميرا على هذا الهاتف ولا تُحفظ أبدًا.';

  @override
  String get arNotice =>
      'يعمل هذا التطبيق باستخدام خدمات Google Play للواقع المعزّز (ARCore)، المقدَّمة من Google LLC والخاضعة لسياسة خصوصية Google.';

  @override
  String get googlePrivacyPolicy => 'سياسة خصوصية Google';

  @override
  String get startScan => 'ابدأ المسح';

  @override
  String get scanUnsupportedTitle => 'لا يستطيع هذا الهاتف مسح الغرف';

  @override
  String get scanUnsupportedBody =>
      'لا يدعم الواقع المعزّز. قِس بشريط القياس وارسم الغرفة بدلًا من ذلك.';

  @override
  String get scanNeedsArTitle => 'ينقص جزء واحد';

  @override
  String get scanNeedsArBody =>
      'يحتاج المسح إلى خدمات Google Play للواقع المعزّز. وهي مجانية ومتوفرة على Google Play.';

  @override
  String get install => 'تثبيت';

  @override
  String get cameraDeniedTitle => 'يحتاج RoomTwin إلى الكاميرا';

  @override
  String get cameraDeniedBody =>
      'فهي تجد الأرضية وتتابع حركتك. لا تُحفظ أي صور.';

  @override
  String get allowCamera => 'اسمح بالكاميرا';

  @override
  String get cameraBlockedBody =>
      'الكاميرا متوقفة لتطبيق RoomTwin. فعّلها من إعدادات الهاتف ضمن الأذونات.';

  @override
  String get openPhoneSettings => 'افتح إعدادات الهاتف';

  @override
  String get cameraBusyTitle => 'الكاميرا قيد الاستخدام';

  @override
  String get cameraBusyBody =>
      'أغلق التطبيقات الأخرى التي تستخدمها أو أنهِ مكالمتك، ثم حاول مجددًا.';

  @override
  String get scanFailedTitle => 'توقف المسح';

  @override
  String get scanFailedBody =>
      'توقفت الكاميرا عن العمل ففُقدت الزوايا المحددة. يمكنك البدء من جديد.';

  @override
  String get hintMoveSlowly => 'حرّك الهاتف ببطء من جانب إلى آخر.';

  @override
  String get hintSlowDown => 'تمهّل.';

  @override
  String get hintTooDark => 'المكان مظلم. أشعل ضوءًا.';

  @override
  String get hintTooPlain => 'صوّب نحو شيء فيه تفاصيل أكثر، مثل حافة الأرضية.';

  @override
  String get hintLost => 'ضاع التتبّع. صوّب مجددًا نحو المكان السابق.';

  @override
  String get hintFindFloor => 'صوّب نحو الأرضية وتحرّك ببطء.';

  @override
  String get hintPointAtFloor => 'صوّب إلى الأسفل نحو زاوية في الأرضية.';

  @override
  String get hintStepCloser => 'اقترب من الزاوية.';

  @override
  String get hintHoldStill => 'اثبت مكانك.';

  @override
  String get hintMarkCorner =>
      'ضع علامة التصويب على زاوية في الأرضية ثم حدّدها.';

  @override
  String get hintCloseRoom => 'هذه هي الزاوية الأولى. أغلق الغرفة.';

  @override
  String get hintPointAtCeiling => 'صوّب الآن نحو التقاء جدار بالسقف.';

  @override
  String get hintAimAboveCorner => 'صوّب نحو الحافة بين الجدار والسقف.';

  @override
  String get hintMarkCeiling =>
      'ضع علامة التصويب حيث يلتقي الجدار بالسقف ثم حدّد.';

  @override
  String get hintFinished => 'اكتمل القياس.';

  @override
  String get markCorner => 'حدّد الزاوية';

  @override
  String get closeRoom => 'أغلق الغرفة';

  @override
  String get markCeiling => 'حدّد السقف';

  @override
  String get typeHeight => 'اكتب الارتفاع';

  @override
  String get refusedMoving => 'كان الهاتف يتحرك. اثبت وحاول مجددًا.';

  @override
  String get refusedTooFar => 'المسافة بعيدة جدًا لقياس جيد. اقترب أكثر.';

  @override
  String get refusedTooClose => 'هذه الزاوية محددة بالفعل.';

  @override
  String get refusedNoFloor =>
      'لم يُعثر على الأرضية بعد. صوّب نحوها وتحرّك ببطء.';

  @override
  String get refusedNotOnFloor => 'صوّب نحو الأرضية لتحديد زاوية.';

  @override
  String get refusedNotTracking => 'لا يعرف الهاتف مكانه بعد. حرّكه ببطء.';

  @override
  String get scanHot => 'هاتفك يسخن. أنهِ المسح قريبًا أو دعه يبرد.';

  @override
  String get scanMap => 'خريطة الزوايا المحددة';

  @override
  String get leaveScanTitle => 'هل تريد مغادرة المسح؟';

  @override
  String get leaveScanBody => 'ستفقد الزوايا التي حدّدتها.';

  @override
  String get keepScanning => 'واصل المسح';

  @override
  String get leave => 'غادر';

  @override
  String cornersMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زاوية',
      many: '$count زاوية',
      few: '$count زوايا',
      two: 'زاويتان',
      one: 'زاوية واحدة',
      zero: 'لا زوايا بعد',
    );
    return '$_temp0';
  }

  @override
  String get measureOneWall => 'قِس جدارًا واحدًا';

  @override
  String get measureOneWallHint =>
      'هذه الغرفة ممسوحة. قِس جدارًا واحدًا بالشريط لتصبح كلها أدق.';

  @override
  String get wallChange => 'ما الذي يُصحَّح';

  @override
  String get wholeRoom => 'الغرفة كلها';

  @override
  String get onlyThisWall => 'هذا الجدار فقط';

  @override
  String calibrationFar(int percent, int number) {
    return 'هذا يبعد $percent% عن المسح. تحقّق من الشريط ومن أن هذا هو الجدار $number. احفظ مرة أخرى لاستخدامه.';
  }

  @override
  String measureWall(int number) {
    return 'قِس الجدار $number';
  }

  @override
  String fitTightWall(int number) {
    return 'قِس الجدار $number بالشريط للتأكد.';
  }

  @override
  String get problemNotEnoughSeen =>
      'لم يُرَ من الغرفة ما يكفي. تجوّل وأرِ الهاتف كل الجدران.';

  @override
  String get problemWallsNotClosed =>
      'لا تشكّل الجدران غرفة مغلقة بعد. أرِ الهاتف الجانب الناقص.';

  @override
  String get autoLookAround => 'امشِ ببطء وأرِ الهاتف كل جدار حتى السقف.';

  @override
  String get autoShowGuessed =>
      'الجدران المتقطعة تخمين. أرِها من مسافة أقرب أو أنهِ الآن.';

  @override
  String get autoComplete => 'عُثر على الغرفة كلها. يمكنك الإنهاء.';

  @override
  String get useThisRoom => 'استخدم هذه الغرفة';

  @override
  String get markCornersInstead => 'حدّد الزوايا بدلًا من ذلك';

  @override
  String get lookingForRoom => 'جارٍ البحث عن الغرفة';

  @override
  String get guessedWall => 'لم ترَ الكاميرا هذا الجدار جيدًا. موضعه تخمين.';

  @override
  String get wallIsRight => 'إنه صحيح';

  @override
  String get guessedWallsHint =>
      'الجدران المتقطعة تخمين. المس أحدها للتحقق منه.';

  @override
  String get guessedMark => 'تخمين';

  @override
  String get autoNoDepth =>
      'لا تصل أي مسافات بعد. واصل الحركة أو حدّد الزوايا بدلًا من ذلك.';

  @override
  String get autoLookHigher => 'وجّه الهاتف إلى أعلى، نحو الجدران فوق الأثاث.';

  @override
  String get problemNoSuchPlace =>
      'هذا المكان غير موجود. خط العرض من -90 إلى 90 وخط الطول من -180 إلى 180.';

  @override
  String get north => 'الشمال';

  @override
  String get northEast => 'الشمال الشرقي';

  @override
  String get east => 'الشرق';

  @override
  String get southEast => 'الجنوب الشرقي';

  @override
  String get south => 'الجنوب';

  @override
  String get southWest => 'الجنوب الغربي';

  @override
  String get west => 'الغرب';

  @override
  String get northWest => 'الشمال الغربي';

  @override
  String get lightUnknownTitle => 'شاهد ضوء الشمس الحقيقي';

  @override
  String get lightUnknownBody =>
      'يحتاج RoomTwin إلى معرفة مكان الغرفة واتجاهها.';

  @override
  String get setPlace => 'حدّد المكان';

  @override
  String get setDirection => 'حدّد الاتجاه';

  @override
  String get ownPlace => 'مكان مكتوب';

  @override
  String planTopFaces(String direction) {
    return 'أعلى المخطط: $direction';
  }

  @override
  String sunAt(int degrees, String direction) {
    return 'الشمس بارتفاع $degrees°، $direction';
  }

  @override
  String get twilight => 'الشفق';

  @override
  String get sunIsDown => 'غربت الشمس';

  @override
  String get morning => 'صباحًا';

  @override
  String get noon => 'ظهرًا';

  @override
  String get evening => 'مساءً';

  @override
  String get night => 'ليلًا';

  @override
  String glareSun(String screen, String times) {
    return 'الشمس على $screen: $times';
  }

  @override
  String glareReflection(String screen, String times) {
    return 'تنعكس نافذة في $screen: $times';
  }

  @override
  String glareSunHere(String times) {
    return 'شمس مباشرة على الشاشة: $times';
  }

  @override
  String glareReflectionHere(String times) {
    return 'تنعكس نافذة في الشاشة: $times';
  }

  @override
  String fromTo(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String get whereIsRoom => 'أين توجد هذه الغرفة؟';

  @override
  String get searchCity => 'المدينة';

  @override
  String get cityHelp => 'اختر أقرب مدينة. لا يستخدم RoomTwin موقعك.';

  @override
  String get noCity => 'المدينة غير موجودة في القائمة';

  @override
  String get typeCoordinates => 'اكتب الإحداثيات';

  @override
  String get pickCity => 'اختر مدينة';

  @override
  String get latitude => 'خط العرض';

  @override
  String get longitude => 'خط الطول';

  @override
  String get coordinatesHelp =>
      'بالدرجات. الجنوب والغرب سالبان. تتبع الأوقات ساعة هذا الهاتف.';

  @override
  String get whichWay => 'إلى أي اتجاه تطل الغرفة؟';

  @override
  String get lookAtWall => 'انظر مباشرة إلى هذا الجدار';

  @override
  String get directionHelp => 'حدّد الاتجاه الذي تنظر إليه، أو استخدم البوصلة.';

  @override
  String get useCompass => 'استخدم البوصلة';

  @override
  String get holdDirection => 'احتفظ بهذا الاتجاه';

  @override
  String get compassHelp =>
      'أمسك الهاتف أفقيًا وأعلاه نحو الجدار، بعيدًا عن المعادن. كثيرًا ما تخطئ البوصلة في الداخل، فقارن بخريطة.';

  @override
  String get noCompass =>
      'لا توجد بوصلة تعمل في هذا الهاتف. حدّد الاتجاه يدويًا.';

  @override
  String get changeLight => 'غيّر الضوء';

  @override
  String get lightOn => 'الضوء مضاء';

  @override
  String brightness(int lumens) {
    return 'السطوع: $lumens لومن';
  }

  @override
  String warmth(int kelvin) {
    return 'الأبيض: $kelvin كلفن';
  }

  @override
  String get lightColor => 'اللون';

  @override
  String get stripPlace => 'ألصقه';

  @override
  String get stripDesk => 'خلف المكتب';

  @override
  String get stripScreen => 'خلف الشاشة';

  @override
  String get stripCeiling => 'على طول السقف';

  @override
  String get noDeskOrScreen => 'أضف مكتبًا أو شاشة أولًا.';

  @override
  String get colorWhite => 'أبيض';

  @override
  String get colorRed => 'أحمر';

  @override
  String get colorOrange => 'برتقالي';

  @override
  String get colorGreen => 'أخضر';

  @override
  String get colorTurquoise => 'فيروزي';

  @override
  String get colorBlue => 'أزرق';

  @override
  String get colorPurple => 'بنفسجي';

  @override
  String get colorPink => 'وردي';

  @override
  String get lightWhen => 'يضيء من الغروب إلى الفجر';

  @override
  String get layouts => 'الترتيبات';

  @override
  String get suggestLayouts => 'اقترح ترتيبات';

  @override
  String get layoutNow => 'الحالي';

  @override
  String get focusBalanced => 'متوازن';

  @override
  String get focusWork => 'للعمل';

  @override
  String get focusOpen => 'مساحة للحركة';

  @override
  String get focusCalm => 'مظهر مرتّب';

  @override
  String get searchingLayouts => 'جارٍ تجربة ترتيبات كثيرة';

  @override
  String get stopSearch => 'إيقاف';

  @override
  String get searchStopped => 'توقف البحث.';

  @override
  String get tryOthers => 'جرّب غيرها';

  @override
  String get fewLayouts => 'لم يُعثر على ترتيب آخر مختلف حقًا.';

  @override
  String get noLayoutTitle => 'لم يُعثر على أي ترتيب';

  @override
  String obstacleOverlap(String item) {
    return 'لم يبقَ مكان خالٍ لهذا العنصر: $item. أزل شيئًا أو ألغِ قفله.';
  }

  @override
  String obstacleOutside(String item) {
    return 'هذا العنصر لا يتسع بين الجدران: $item.';
  }

  @override
  String obstacleDoor(String item) {
    return 'هذا العنصر يسد بابًا أينما وُضع: $item.';
  }

  @override
  String obstacleWindow(String item) {
    return 'هذا العنصر يحجب نافذة أينما وُضع: $item.';
  }

  @override
  String obstacleWay(String item) {
    return 'لم يبقَ ممر واسع يكفي للوصول إلى هذا العنصر: $item. أزل شيئًا أو ألغِ قفله.';
  }

  @override
  String obstacleTall(String item) {
    return 'هذا العنصر أعلى من سقف الغرفة: $item.';
  }

  @override
  String get nothingToMove =>
      'لا يوجد ما يمكن نقله. أضف أثاثًا أو ألغِ قفل بعضه.';

  @override
  String get scoreErgonomics => 'راحة العمل';

  @override
  String get scoreMovement => 'الحركة';

  @override
  String get scoreLight => 'الإضاءة';

  @override
  String get scoreAirflow => 'تقدير تدفق الهواء';

  @override
  String get scoreAppearance => 'المظهر';

  @override
  String scoreAlone(String name, int value) {
    return '$name: $value من 100';
  }

  @override
  String scoreAgainst(String name, int value, int now) {
    return '$name: $value من 100، والآن $now';
  }

  @override
  String get scoreLegend => 'العلامة الفارغة تبيّن الغرفة كما هي الآن.';

  @override
  String get better => 'أفضل من الآن';

  @override
  String get worse => 'أسوأ من الآن';

  @override
  String get sameAsNow => 'كل شيء في مكانه الحالي.';

  @override
  String spotWindow(String item, String change) {
    return '$item بجانب نافذة: $change';
  }

  @override
  String spotCorner(String item, String change) {
    return '$item في زاوية: $change';
  }

  @override
  String spotWall(String item, String change) {
    return '$item عند جدار: $change';
  }

  @override
  String spotMiddle(String item, String change) {
    return '$item بعيدًا عن الجدران: $change';
  }

  @override
  String glareLess(String before, String after) {
    return 'يقل الوهج من $before إلى $after في اليوم';
  }

  @override
  String glareMore(String before, String after) {
    return 'يزيد الوهج من $before إلى $after في اليوم';
  }

  @override
  String get sideLightMore => 'يصل ضوء أكثر من جانب الشاشة';

  @override
  String get sideLightLess => 'يصل ضوء أقل من جانب الشاشة';

  @override
  String chairSpaceMore(String before, String after) {
    return 'تزيد المساحة المتاحة للكرسي من $before إلى $after';
  }

  @override
  String chairSpaceLess(String before, String after) {
    return 'تقل المساحة المتاحة للكرسي من $before إلى $after';
  }

  @override
  String eyesToScreen(String before, String after) {
    return 'تتغير المسافة من العين إلى الشاشة من $before إلى $after';
  }

  @override
  String walkwayMore(String before, String after) {
    return 'يتسع أضيق ممر من $before إلى $after';
  }

  @override
  String walkwayLess(String before, String after) {
    return 'يضيق أضيق ممر من $before إلى $after';
  }

  @override
  String openFloorMore(int before, int after) {
    return 'تزيد الأرضية الخالية من $before% إلى $after%';
  }

  @override
  String openFloorLess(int before, int after) {
    return 'تقل الأرضية الخالية من $before% إلى $after%';
  }

  @override
  String get daylightMore => 'يصل إلى المكتب ضوء نهار أكثر';

  @override
  String get daylightLess => 'يصل إلى المكتب ضوء نهار أقل';

  @override
  String get airMore => 'يُتوقع أن يمر الهواء بسهولة أكبر بين الفتحات (تقدير)';

  @override
  String get airLess => 'يُتوقع أن يمر الهواء بصعوبة أكبر بين الفتحات (تقدير)';

  @override
  String get viewMore => 'ترى من الباب مدى أبعد داخل الغرفة';

  @override
  String get viewLess => 'ترى من الباب مدى أقصر داخل الغرفة';

  @override
  String solvedProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يحل $count مشكلة في الغرفة الحالية',
      few: 'يحل $count مشكلات في الغرفة الحالية',
      two: 'يحل مشكلتين في الغرفة الحالية',
      one: 'يحل مشكلة واحدة في الغرفة الحالية',
    );
    return '$_temp0';
  }

  @override
  String get problems => 'المشكلات';

  @override
  String brokenOverlap(String item) {
    return '$item: يتداخل مع شيء آخر';
  }

  @override
  String brokenOutside(String item) {
    return '$item: يدخل في جدار';
  }

  @override
  String brokenDoor(String item) {
    return '$item: يسد بابًا';
  }

  @override
  String brokenWindow(String item) {
    return '$item: يحجب نافذة';
  }

  @override
  String brokenWay(String item) {
    return '$item: لا يصل إليه ممر واسع يكفي';
  }

  @override
  String brokenTall(String item) {
    return '$item: أعلى من سقف الغرفة';
  }

  @override
  String measureBeforeMoving(String items) {
    return 'يتسع بصعوبة، فقِس قبل النقل: $items';
  }

  @override
  String get glareNotCounted =>
      'لم يُحسب الوهج بعد. حدّد مكان الغرفة واتجاهها في العرض ثلاثي الأبعاد.';

  @override
  String get glareAveraged => 'الوهج متوسط على مدى سنة من الأيام الصافية.';

  @override
  String get useLayout => 'استخدم هذا الترتيب';

  @override
  String get keepLayout => 'احتفظ به لوقت لاحق';

  @override
  String get layoutUsed => 'نُقل الأثاث.';

  @override
  String layoutKept(String name) {
    return 'تم الاحتفاظ به: $name';
  }

  @override
  String get keepIt => 'احتفظ به';

  @override
  String get ownLayout => 'ترتيبي';

  @override
  String get deleteLayout => 'احذف الترتيب';

  @override
  String deleteLayoutQuestion(String name) {
    return 'هل تريد حذف الترتيب $name؟';
  }

  @override
  String hoursOnly(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ساعة',
      few: '$hours ساعات',
      two: 'ساعتين',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String minutesOnly(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      few: '$minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String hoursAndMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get export => 'حفظ أو مشاركة';

  @override
  String get exportPdf => 'مخطط PDF';

  @override
  String get exportPicture => 'صورة';

  @override
  String get exportModel => 'نموذج ثلاثي الأبعاد';

  @override
  String exportPdfHelp(String scale) {
    return 'المخطط بمقياس $scale، مع قائمة بكل القياسات. اطبعه بحجم 100%.';
  }

  @override
  String get exportPictureHelp =>
      'المخطط كصورة PNG. يسهل إرسالها، لكنها ليست بمقياس محدد.';

  @override
  String get exportModelHelp =>
      'الغرفة والأثاث بالحجم الحقيقي في ملف GLB لبرامج التصميم ثلاثي الأبعاد.';

  @override
  String get saveToPhone => 'حفظ على الهاتف';

  @override
  String get share => 'مشاركة';

  @override
  String get makingFile => 'جارٍ إنشاء الملف';

  @override
  String fileSaved(String name) {
    return 'تم الحفظ: $name';
  }

  @override
  String get exportFailed =>
      'تعذر إنشاء الملف أو حفظه. تأكد من وجود مساحة فارغة في الهاتف ثم حاول مرة أخرى.';

  @override
  String get exportPrivacy =>
      'يحتوي الملف على قياسات غرفتك. لا يرسله RoomTwin إلى أي مكان من تلقاء نفسه.';

  @override
  String get planScale => 'المقياس';

  @override
  String get planDate => 'التاريخ';

  @override
  String printHint(String length) {
    return 'اطبع بحجم 100%. يجب أن يكون طول الشريط $length على الورق.';
  }

  @override
  String get planNote => 'لترتيب الأثاث فقط. أعد القياس قبل البناء أو القص.';

  @override
  String pageOf(int page, int count) {
    return 'صفحة $page من $count';
  }

  @override
  String widthByHeight(String width, String height) {
    return '$width × $height';
  }

  @override
  String aboveFloor(String height) {
    return 'على ارتفاع $height من الأرض';
  }

  @override
  String get saveView => 'حفظ هذا المنظر';

  @override
  String get move => 'تحريك';

  @override
  String get moveDone => 'تم';

  @override
  String moveStep(String length) {
    return 'كل ضغطة تحركه $length، ويلتصق بالجدران والأثاث القريب.';
  }

  @override
  String get moveLeft => 'حرك يسارًا';

  @override
  String get moveRight => 'حرك يمينًا';

  @override
  String get moveUp => 'حرك إلى أعلى المخطط';

  @override
  String get moveDown => 'حرك إلى أسفل المخطط';

  @override
  String get moveAway => 'أبعده عنك';

  @override
  String get moveCloser => 'قربه منك';

  @override
  String get viewLeft => 'أدر المنظر يسارًا';

  @override
  String get viewRight => 'أدر المنظر يمينًا';

  @override
  String get viewCloser => 'اقترب';

  @override
  String get viewFurther => 'ابتعد';

  @override
  String get licences => 'التراخيص';

  @override
  String get startOver => 'ابدأ من جديد';

  @override
  String get hintNewStart =>
      'فقد الهاتف مكانه. وجهه نحو الزوايا الأولى، أو ابدأ من جديد.';

  @override
  String get hintRoomIsSafe =>
      'تم قياس الجدران وحفظها. فقد الهاتف مكانه، فاكتب ارتفاع السقف أو وجهه نحو الزوايا من جديد.';

  @override
  String get tipEdges =>
      'أبقِ الحواف أو الأثاث أو الزوايا في الصورة. الجدران والأسقف الخالية تجعل الهاتف يفقد مكانه.';

  @override
  String get tryAutomatic => 'جرّب المسح التلقائي';

  @override
  String get assistant => 'المساعد الذكي';

  @override
  String get assistantIsOff => 'متوقف. كل شيء في التطبيق يعمل من دونه.';

  @override
  String get assistantIsOn => 'يعمل. يحوّل رغباتك إلى ترتيبات.';

  @override
  String get assistantIntro =>
      'قل بكلماتك ما تريده، مثل «غرفة دافئة ومساحة أرضية أكبر». يحوّل الذكاء الاصطناعي ذلك إلى إعدادات، ويبقى هذا الهاتف هو من يقرر مكان كل شيء.';

  @override
  String get sentTitle => 'ما يخرج من هذا الهاتف';

  @override
  String get sentWish => 'الكلمات التي تكتبها';

  @override
  String get sentRoom => 'طول الغرفة وعرضها وعدد أبوابها ونوافذها';

  @override
  String get sentItems =>
      'نوع كل قطعة أثاث ومقاسها، وهل هي مقفلة، وهل هي عند نافذة أو جدار أو في زاوية أو في الوسط';

  @override
  String get sentReasons =>
      'عندما تطلب كلمات بسيطة: الأسباب المعروضة لذلك الترتيب';

  @override
  String get notSentTitle => 'ما لا يخرج منه أبدًا';

  @override
  String get notSentPictures => 'صور الكاميرا وعمليات المسح';

  @override
  String get notSentNames => 'الأسماء التي أعطيتها للغرف والأثاث';

  @override
  String get notSentPlace => 'مكانك واتجاه الغرفة';

  @override
  String get whoGetsItTitle => 'من يستلمه';

  @override
  String get whoGetsIt =>
      'يمرّره الخادم الذي تكتبه أدناه إلى Claude، وهو ذكاء اصطناعي من شركة Anthropic. تحتفظ به Anthropic مدة 30 يومًا، وأطول إذا نبّه إليه فحص أمان. لا تكتب شيئًا خاصًا.';

  @override
  String get serverAddress => 'عنوان الخادم';

  @override
  String get accessCode => 'رمز الدخول';

  @override
  String get serverHint => 'تحصل على كليهما ممن يدير خادم RoomTwin.';

  @override
  String get addressWrong => 'أدخل عنوانًا يبدأ بـ https://';

  @override
  String get accessCodeMissing => 'أدخل رمز الدخول';

  @override
  String get agreeAndTurnOn => 'أوافق، شغّله';

  @override
  String get turnOff => 'أوقفه';

  @override
  String get assistantOffline =>
      'لا يمكن الوصول إلى الخادم. تحقق من الإنترنت ومن العنوان.';

  @override
  String get assistantWrongCode => 'لا يقبل الخادم رمز الدخول هذا.';

  @override
  String get assistantNotSetUp =>
      'الخادم يعمل، لكن الذكاء الاصطناعي لا يسمح له بالدخول. على من يديره أن يتحقق من المفتاح.';

  @override
  String get assistantBusy => 'الذكاء الاصطناعي مشغول. حاول بعد دقيقة.';

  @override
  String get assistantTooMany =>
      'هذا أقصى عدد من الأسئلة يسمح به الخادم. حاول لاحقًا.';

  @override
  String get assistantRefused =>
      'لم يجب الذكاء الاصطناعي عن هذا. جرّب كلمات أخرى.';

  @override
  String get assistantUnusable =>
      'أعطى الذكاء الاصطناعي جوابًا لا يمكن استعماله. حاول ثانية أو غيّر كلماتك.';

  @override
  String get wishLabel => 'ماذا تريد؟';

  @override
  String get wishExample => 'غرفة دافئة ومساحة أرضية أكبر';

  @override
  String get wishAsk => 'اسأل الذكاء الاصطناعي';

  @override
  String get wishAsking => 'الذكاء الاصطناعي يقرأ رغبتك';

  @override
  String get wishForget => 'انسَ هذه الرغبة';

  @override
  String get seeWhatIsSent => 'انظر ما الذي يُرسل';

  @override
  String get understood => 'ما فهمه الذكاء الاصطناعي';

  @override
  String get understoodNothing => 'لا شيء هنا يغيّر الترتيبات.';

  @override
  String countsMore(String names) {
    return 'أهم من المعتاد: $names';
  }

  @override
  String countsLess(String names) {
    return 'أقل أهمية من المعتاد: $names';
  }

  @override
  String wishStay(String item) {
    return '$item: يبقى في مكانه';
  }

  @override
  String wishAtWindow(String item) {
    return '$item: عند نافذة';
  }

  @override
  String wishAtCorner(String item) {
    return '$item: في زاوية';
  }

  @override
  String wishAtWall(String item) {
    return '$item: بمحاذاة جدار';
  }

  @override
  String wishAtMiddle(String item) {
    return '$item: بعيدًا عن الجدران';
  }

  @override
  String wishNotWindow(String item) {
    return '$item: ليس عند نافذة';
  }

  @override
  String wishNotCorner(String item) {
    return '$item: ليس في زاوية';
  }

  @override
  String wishNotWall(String item) {
    return '$item: ليس بمحاذاة جدار';
  }

  @override
  String wishNotMiddle(String item) {
    return '$item: ليس في الوسط';
  }

  @override
  String wishNear(String item, String other) {
    return '$item: قريب من: $other';
  }

  @override
  String wishApart(String item, String other) {
    return '$item: بعيد عن: $other';
  }

  @override
  String wishMissed(String wish) {
    return '$wish. هذا الترتيب لا يحقق ذلك.';
  }

  @override
  String get sayItSimply => 'قلها بكلمات بسيطة';

  @override
  String get sayingItSimply => 'الذكاء الاصطناعي يكتب';

  @override
  String get writtenByAi => 'كتبه الذكاء الاصطناعي. الأسباب الدقيقة في الأسفل.';

  @override
  String get problemWish => 'هذه الرغبات لا تطابق أثاث هذه الغرفة.';
}
