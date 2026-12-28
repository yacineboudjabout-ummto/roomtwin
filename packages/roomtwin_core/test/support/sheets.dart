import 'package:flutter/widgets.dart';
import 'package:roomtwin_core/src/features/export/plan_sheet.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';
import 'package:roomtwin_core/src/widgets/measure_text.dart';

PlanSheet sheetOf(
  Design design, {
  String language = 'en',
  LengthUnit unit = LengthUnit.centimetres,
  String name = 'Bedroom',
  String date = 'Dec 28, 2026',
}) => PlanSheet(
  design: design,
  name: name,
  date: date,
  format: MeasureFormat(lookupAppLocalizations(Locale(language)), unit),
  direction: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
);
