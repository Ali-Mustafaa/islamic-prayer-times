import 'package:hijri/hijri_calendar.dart';

const hijriMonthsAr = [
  'محرّم', 'صفر', 'ربيع الأول', 'ربيع الثاني', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'شهر رمضان', 'شوّال', 'ذو القعدة', 'ذو الحجة',
];
const hijriMonthsEn = [
  'Muharram', 'Safar', "Rabi' al-Awwal", "Rabi' al-Thani", 'Jumada al-Ula',
  'Jumada al-Akhira', 'Rajab', "Sha'ban", 'Ramadan', 'Shawwal',
  "Dhu al-Qa'da", 'Dhu al-Hijja',
];

class HDate {
  final int year, month, day;
  const HDate(this.year, this.month, this.day);

  String monthName(bool ar) => (ar ? hijriMonthsAr : hijriMonthsEn)[month - 1];
  String format(bool ar) => ar ? '$day ${monthName(ar)} $year هـ' : '$day ${monthName(ar)} $year AH';
}

/// Umm al-Qura shifted by the user's [offset] days, so it can follow the
/// moon-sighting announced by their marja'.
HDate toHijri(DateTime date, int offset) {
  // calendar arithmetic, not 24h steps, so DST changes can't skip a day
  final h = HijriCalendar.fromDate(DateTime(date.year, date.month, date.day + offset));
  return HDate(h.hYear, h.hMonth, h.hDay);
}

/// Gregorian date of the given Hijri day under the same [offset].
DateTime fromHijri(int year, int month, int day, int offset) {
  final g = HijriCalendar().hijriToGregorian(year, month, day);
  return DateTime(g.year, g.month, g.day - offset);
}

int hijriMonthLength(int year, int month) {
  final h = HijriCalendar()
    ..hYear = year
    ..hMonth = month
    ..hDay = 1;
  return h.getDaysInMonth(year, month);
}

/// Occasion kinds drive the colour of the calendar dot.
enum OccasionKind { joy, grief, worship }

class Occasion {
  final int month, day;
  final String ar, en;
  final OccasionKind kind;

  /// Library text ids recommended for this day.
  final List<String> texts;
  final String? amalAr;
  const Occasion(this.month, this.day, this.ar, this.en, this.kind,
      {this.texts = const [], this.amalAr});
}

const occasions = <Occasion>[
  Occasion(1, 1, 'رأس السنة الهجرية', 'Islamic New Year', OccasionKind.worship),
  Occasion(1, 2, 'وصول الإمام الحسين (ع) إلى كربلاء', 'Imam Husayn arrives in Karbala', OccasionKind.grief),
  Occasion(1, 9, 'تاسوعاء', "Tasu'a", OccasionKind.grief),
  Occasion(1, 10, 'عاشوراء – استشهاد الإمام الحسين (ع)', 'Ashura – martyrdom of Imam Husayn', OccasionKind.grief,
      texts: ['ashura', 'warith'], amalAr: 'زيارة الإمام الحسين (ع)، والإمساك عن الطعام والشراب إلى ما بعد العصر حزناً'),
  Occasion(1, 25, 'استشهاد الإمام زين العابدين (ع)', 'Martyrdom of Imam al-Sajjad', OccasionKind.grief),
  Occasion(2, 7, 'استشهاد الإمام الحسن المجتبى (ع) (رواية)', 'Martyrdom of Imam al-Hasan (one narration)', OccasionKind.grief),
  Occasion(2, 20, 'أربعين الإمام الحسين (ع)', 'Arbaeen of Imam Husayn', OccasionKind.grief,
      texts: ['arbaeen'], amalAr: 'زيارة الأربعين'),
  Occasion(2, 28, 'وفاة النبي (ص) واستشهاد الإمام الحسن (ع)', 'Demise of the Prophet & martyrdom of Imam al-Hasan', OccasionKind.grief),
  Occasion(2, 30, 'استشهاد الإمام الرضا (ع)', 'Martyrdom of Imam al-Rida', OccasionKind.grief),
  Occasion(3, 8, 'استشهاد الإمام الحسن العسكري (ع)', 'Martyrdom of Imam al-Askari', OccasionKind.grief),
  Occasion(3, 9, 'بداية إمامة الإمام المهدي (عج)', 'Start of the Imamate of Imam al-Mahdi', OccasionKind.joy),
  Occasion(3, 17, 'المولد النبوي الشريف وولادة الإمام الصادق (ع)', 'Birth of the Prophet & Imam al-Sadiq', OccasionKind.joy,
      amalAr: 'يستحب الصوم والغسل وزيارة النبي (ص) وأمير المؤمنين (ع)'),
  Occasion(4, 8, 'ولادة الإمام الحسن العسكري (ع)', 'Birth of Imam al-Askari', OccasionKind.joy),
  Occasion(5, 5, 'ولادة السيدة زينب (ع)', 'Birth of Sayyida Zaynab', OccasionKind.joy),
  Occasion(5, 13, 'استشهاد السيدة فاطمة الزهراء (ع) (رواية 75 يوماً)', 'Martyrdom of Sayyida Fatima (75-day narration)', OccasionKind.grief),
  Occasion(6, 3, 'استشهاد السيدة فاطمة الزهراء (ع)', 'Martyrdom of Sayyida Fatima', OccasionKind.grief),
  Occasion(6, 20, 'ولادة السيدة فاطمة الزهراء (ع)', 'Birth of Sayyida Fatima', OccasionKind.joy),
  Occasion(7, 1, 'ولادة الإمام الباقر (ع)', 'Birth of Imam al-Baqir', OccasionKind.joy),
  Occasion(7, 3, 'استشهاد الإمام الهادي (ع)', 'Martyrdom of Imam al-Hadi', OccasionKind.grief),
  Occasion(7, 10, 'ولادة الإمام الجواد (ع)', 'Birth of Imam al-Jawad', OccasionKind.joy),
  Occasion(7, 13, 'ولادة أمير المؤمنين علي (ع)', 'Birth of Imam Ali', OccasionKind.joy,
      amalAr: 'أول الأيام البيض – أعمال أم داود'),
  Occasion(7, 15, 'وفاة السيدة زينب (ع)', 'Demise of Sayyida Zaynab', OccasionKind.grief),
  Occasion(7, 25, 'استشهاد الإمام موسى الكاظم (ع)', 'Martyrdom of Imam al-Kazim', OccasionKind.grief),
  Occasion(7, 27, 'المبعث النبوي الشريف', "The Prophet's Mission (Mab'ath)", OccasionKind.joy,
      amalAr: 'يستحب الغسل والصوم وزيارة النبي (ص) وأمير المؤمنين (ع)'),
  Occasion(8, 3, 'ولادة الإمام الحسين (ع)', 'Birth of Imam Husayn', OccasionKind.joy),
  Occasion(8, 4, 'ولادة أبي الفضل العباس (ع)', 'Birth of al-Abbas', OccasionKind.joy),
  Occasion(8, 5, 'ولادة الإمام زين العابدين (ع)', 'Birth of Imam al-Sajjad', OccasionKind.joy),
  Occasion(8, 11, 'ولادة علي الأكبر (ع)', 'Birth of Ali al-Akbar', OccasionKind.joy),
  Occasion(8, 15, 'ولادة الإمام المهدي (عج)', 'Birth of Imam al-Mahdi', OccasionKind.joy,
      texts: ['kumayl', 'al_yasin'], amalAr: 'إحياء ليلة النصف من شعبان، دعاء كميل، وزيارة الإمام الحسين (ع)'),
  Occasion(9, 1, 'بداية شهر رمضان المبارك', 'Start of Ramadan', OccasionKind.worship,
      texts: ['iftitah']),
  Occasion(9, 10, 'وفاة السيدة خديجة (ع)', 'Demise of Sayyida Khadija', OccasionKind.grief),
  Occasion(9, 15, 'ولادة الإمام الحسن المجتبى (ع)', 'Birth of Imam al-Hasan', OccasionKind.joy),
  Occasion(9, 19, 'ليلة القدر الأولى وضربة أمير المؤمنين (ع)', 'First Night of Qadr; Imam Ali struck', OccasionKind.worship,
      amalAr: 'إحياء الليلة، الغسل، صلاة ركعتين، دعاء الجوشن الكبير، رفع المصاحف'),
  Occasion(9, 21, 'ليلة القدر الثانية واستشهاد أمير المؤمنين (ع)', 'Second Night of Qadr; martyrdom of Imam Ali', OccasionKind.grief,
      amalAr: 'إحياء الليلة، الغسل، دعاء الجوشن الكبير، رفع المصاحف'),
  Occasion(9, 23, 'ليلة القدر الثالثة', 'Third Night of Qadr', OccasionKind.worship,
      amalAr: 'إحياء الليلة، الغسل، قراءة سورتي العنكبوت والروم، والدخان'),
  Occasion(10, 1, 'عيد الفطر السعيد', 'Eid al-Fitr', OccasionKind.joy,
      amalAr: 'الغسل، زكاة الفطرة قبل الصلاة، صلاة العيد'),
  Occasion(10, 25, 'استشهاد الإمام جعفر الصادق (ع)', 'Martyrdom of Imam al-Sadiq', OccasionKind.grief),
  Occasion(11, 1, 'ولادة السيدة فاطمة المعصومة (ع)', "Birth of Sayyida Fatima al-Ma'suma", OccasionKind.joy),
  Occasion(11, 11, 'ولادة الإمام علي الرضا (ع)', 'Birth of Imam al-Rida', OccasionKind.joy),
  Occasion(11, 29, 'استشهاد الإمام محمد الجواد (ع)', 'Martyrdom of Imam al-Jawad', OccasionKind.grief),
  Occasion(12, 1, 'زواج الإمام علي والسيدة فاطمة (ع)', 'Marriage of Imam Ali and Sayyida Fatima', OccasionKind.joy),
  Occasion(12, 7, 'استشهاد الإمام محمد الباقر (ع)', 'Martyrdom of Imam al-Baqir', OccasionKind.grief),
  Occasion(12, 9, 'يوم عرفة', 'Day of Arafa', OccasionKind.worship,
      texts: ['arafa'], amalAr: 'دعاء الإمام الحسين (ع) يوم عرفة، وزيارة الإمام الحسين (ع)'),
  Occasion(12, 10, 'عيد الأضحى المبارك', 'Eid al-Adha', OccasionKind.joy),
  Occasion(12, 15, 'ولادة الإمام علي الهادي (ع)', 'Birth of Imam al-Hadi', OccasionKind.joy),
  Occasion(12, 18, 'عيد الغدير الأغر', 'Eid al-Ghadir', OccasionKind.joy,
      texts: ['aminullah'], amalAr: 'الصوم، الغسل، زيارة أمين الله، والتهنئة بالولاية'),
  Occasion(12, 24, 'يوم المباهلة', 'Day of Mubahala', OccasionKind.joy),
];

List<Occasion> occasionsOn(HDate h) =>
    occasions.where((o) => o.month == h.month && o.day == h.day).toList();
