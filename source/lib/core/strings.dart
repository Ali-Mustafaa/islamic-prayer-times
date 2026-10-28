import 'prayer_calc.dart';

/// Minimal two-language string table; Arabic is the default.
const _s = <String, (String, String)>{
  'app': ('صلاتي', 'Salati'),
  'salam': ('السلام عليكم', 'Assalamu Alaikum'),
  'todayTimes': ('مواقيت اليوم', "Today's Prayer Times"),
  'left': ('متبقٍّ حتى', 'left until'),
  'now': ('حان الآن', 'Now'),
  'home': ('الرئيسية', 'Home'),
  'library': ('الأدعية', 'Duas'),
  'tools': ('الأدوات', 'Tools'),
  'calendar': ('التقويم', 'Calendar'),
  'settings': ('الإعدادات', 'Settings'),
  'taqibat': ('تعقيبات الصلاة', 'Ta\'qibat'),
  'taqibatOf': ('تعقيبات صلاة', 'Ta\'qibat of'),
  'common': ('التعقيبات العامة', 'Common'),
  'special': ('الخاصة بالصلاة', 'Specific'),
  'tasbihZahra': ('تسبيح الزهراء (ع)', 'Tasbih al-Zahra'),
  'reset': ('إعادة', 'Reset'),
  'dayDua': ('دعاء اليوم', "Today's Du'a"),
  'dayZiyara': ('زيارة اليوم', "Today's Ziyara"),
  'ramadanDua': ('دعاء اليوم من شهر رمضان', "Today's Ramadan Du'a"),
  'suggested': ('مقترح الآن', 'Suggested now'),
  'continueReading': ('متابعة القراءة', 'Continue reading'),
  'duas': ('أدعية', "Du'as"),
  'ziyarat': ('زيارات', 'Ziyarat'),
  'weekdays': ('أدعية الأيام', 'Weekday Du\'as'),
  'weekdayZiyarat': ('زيارات الأيام', 'Weekday Ziyarat'),
  'favourites': ('المفضلة', 'Favourites'),
  'search': ('بحث…', 'Search…'),
  'bookmarkHint': ('اضغط مطولاً على أي فقرة لوضع علامة حيث توقفت', 'Long-press a paragraph to mark where you stopped'),
  'bookmarkSet': ('تم وضع العلامة هنا', 'Bookmark set here'),
  'bookmarkRemoved': ('أزيلت العلامة', 'Bookmark removed'),
  'goToMark': ('الانتقال إلى العلامة', 'Go to bookmark'),
  'qibla': ('اتجاه القبلة', 'Qibla Compass'),
  'qiblaSub': ('حدد اتجاه الكعبة المشرفة', 'Find the direction of the Kaaba'),
  'qiblaFound': ('أنت باتجاه القبلة', 'Qibla Defined'),
  'qiblaTurn': ('أدر الهاتف حتى يتطابق السهم', 'Rotate until the arrow lines up'),
  'noCompass': ('لا يتوفر حساس البوصلة في هذا الجهاز', 'This device has no compass sensor'),
  'tasbih': ('المسبحة', 'Tasbih Counter'),
  'tasbihSub': ('عدّاد الذكر', 'Dhikr counter'),
  'timetable': ('الإمساكية الشهرية', 'Monthly Timetable'),
  'timetableSub': ('مواقيت الشهر كاملاً', 'Times for the whole month'),
  'ramadan': ('شهر رمضان', 'Ramadan'),
  'ramadanSub': ('أدعية الأيام والإمساكية', 'Daily du\'as & imsakiya'),
  'open': ('فتح', 'Open'),
  'occasions': ('مناسبات الشهر', 'Occasions this month'),
  'noOccasions': ('لا مناسبات مسجلة في هذا الشهر', 'No occasions this month'),
  'amal': ('الأعمال', 'Recommended acts'),
  'language': ('اللغة', 'Language'),
  'location': ('الموقع', 'Location'),
  'useGps': ('استخدام موقعي الحالي', 'Use my current location'),
  'city': ('المدينة', 'City'),
  'gpsFailed': ('تعذر تحديد الموقع', 'Could not get your location'),
  'method': ('طريقة الحساب', 'Calculation method'),
  'm_lebanon': ('لبنان (مطابقة لإمساكية المنار)', 'Lebanon (matches al-Manar)'),
  'm_tehran': ('معهد الجيوفيزياء – طهران', 'Institute of Geophysics, Tehran'),
  'm_qum': ('مؤسسة ليفا – قم', 'Leva Institute, Qum'),
  'adjustments': ('تعديل المواقيت يدوياً (دقائق)', 'Manual adjustments (minutes)'),
  'hijriOffset': ('تعديل التاريخ الهجري', 'Hijri date adjustment'),
  'hijriOffsetHint': ('عدّل حسب إعلان مرجعك لبداية الشهر', 'Match the month start announced by your marja\''),
  'azan': ('الأذان', 'Azan'),
  'azanFor': ('أذان', 'Azan for'),
  'voice': ('صوت الأذان', 'Azan voice'),
  'voices': ('أصوات الأذان', 'Azan voices'),
  'addVoice': ('إضافة صوت من الهاتف', 'Add a voice from your phone'),
  'v_default': ('النغمة الافتراضية', 'Default tone'),
  'v_silent': ('إشعار بدون صوت', 'Notification only'),
  'preview': ('استماع', 'Preview'),
  'stop': ('إيقاف', 'Stop'),
  'delete': ('حذف', 'Delete'),
  'taqibReminder': ('تذكير بالتعقيبات بعد الأذان', 'Ta\'qibat reminder after azan'),
  'off': ('متوقف', 'Off'),
  'minutes': ('دقيقة', 'min'),
  'appearance': ('المظهر', 'Appearance'),
  'dark': ('الوضع الليلي', 'Dark mode'),
  'fontSize': ('حجم خط الأدعية', 'Reading font size'),
  'permissions': ('الأذونات', 'Permissions'),
  'permHint': ('ليعمل الأذان في وقته، اسمح بالإشعارات والمنبهات الدقيقة', 'For the azan to play on time, allow notifications and exact alarms'),
  'grant': ('منح الأذونات', 'Grant permissions'),
  'testAzan': ('تجربة الأذان بعد 10 ثوانٍ', 'Test azan in 10 seconds'),
  'testScheduled': ('سيصدح الأذان بعد 10 ثوانٍ', 'Azan will play in 10 seconds'),
  'azanTime': ('حان وقت صلاة', 'It is time for'),
  'taqibNotif': ('تعقيبات صلاة', 'Ta\'qibat of'),
  'taqibNotifBody': ('اضغط لقراءة تعقيبات الصلاة', 'Tap to read the ta\'qibat'),
  'month': ('الشهر', 'Month'),
  'day': ('اليوم', 'Day'),
  'times': ('مرة', 'times'),
  'tapToCount': ('اضغط للعدّ', 'Tap to count'),
  'done': ('تم', 'Done'),
  'empty': ('لا يوجد شيء بعد', 'Nothing here yet'),
  'about': ('حول التطبيق', 'About'),
  'aboutText': (
      'المواقيت محسوبة على الجهاز وفق الطريقة الجعفرية، ومعايرة على إمساكيات قناة المنار. النصوص من مفاتيح الجنان.',
      'Times are calculated on-device using the Ja\'fari method, calibrated to al-Manar\'s timetables. Texts are from Mafatih al-Jinan.'),
  'tonight': ('الليلة', 'Tonight'),
};

String tr(String key, bool ar) {
  final v = _s[key];
  if (v == null) return key;
  return ar ? v.$1 : v.$2;
}

String prayerName(Prayer p, bool ar) => switch (p) {
      Prayer.imsak => ar ? 'الإمساك' : 'Imsak',
      Prayer.fajr => ar ? 'الصبح' : 'Fajr',
      Prayer.sunrise => ar ? 'الشروق' : 'Sunrise',
      Prayer.dhuhr => ar ? 'الظهر' : 'Dhuhr',
      Prayer.asr => ar ? 'العصر' : 'Asr',
      Prayer.maghrib => ar ? 'المغرب' : 'Maghrib',
      Prayer.isha => ar ? 'العشاء' : 'Isha',
      Prayer.midnight => ar ? 'منتصف الليل' : 'Midnight',
    };

const weekdayAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const weekdayEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const gMonthsAr = ['كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'];
const gMonthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String gregorian(DateTime d, bool ar) =>
    '${(ar ? weekdayAr : weekdayEn)[d.weekday - 1]}، ${d.day} ${(ar ? gMonthsAr : gMonthsEn)[d.month - 1]} ${d.year}'
        .replaceAll('، ', ar ? '، ' : ', ');

String hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String countdown(Duration d, bool ar) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
