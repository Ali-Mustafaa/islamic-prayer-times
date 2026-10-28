class City {
  final String id;
  final String nameAr;
  final String nameEn;
  final double lat;
  final double lng;
  const City(this.id, this.nameAr, this.nameEn, this.lat, this.lng);
}

/// Lebanese regions match al-Manar's timetables; the rest are common Shia cities.
const cities = <City>[
  City('beirut', 'بيروت', 'Beirut', 33.8938, 35.5018),
  City('dahieh', 'الضاحية الجنوبية', 'Dahieh', 33.8530, 35.5050),
  City('tyre', 'صور', 'Tyre', 33.2705, 35.2038),
  City('saida', 'صيدا', 'Saida', 33.5571, 35.3729),
  City('nabatieh', 'النبطية', 'Nabatieh', 33.3772, 35.4836),
  City('bintjbeil', 'بنت جبيل', 'Bint Jbeil', 33.1192, 35.4336),
  City('baalbek', 'بعلبك', 'Baalbek', 34.0047, 36.2110),
  City('hermel', 'الهرمل', 'Hermel', 34.3943, 36.3846),
  City('tripoli', 'طرابلس', 'Tripoli', 34.4367, 35.8497),
  City('zahle', 'زحلة', 'Zahle', 33.8463, 35.9020),
  City('jbeil', 'جبيل', 'Byblos', 34.1230, 35.6519),
  City('damascus', 'دمشق', 'Damascus', 33.5138, 36.2765),
  City('najaf', 'النجف الأشرف', 'Najaf', 32.0259, 44.3462),
  City('karbala', 'كربلاء المقدسة', 'Karbala', 32.6160, 44.0249),
  City('baghdad', 'بغداد', 'Baghdad', 33.3152, 44.3661),
  City('qom', 'قم المقدسة', 'Qom', 34.6416, 50.8746),
  City('mashhad', 'مشهد المقدسة', 'Mashhad', 36.2605, 59.6168),
  City('tehran', 'طهران', 'Tehran', 35.6892, 51.3890),
  City('kuwait', 'الكويت', 'Kuwait City', 29.3759, 47.9774),
  City('manama', 'المنامة', 'Manama', 26.2285, 50.5860),
  City('qatif', 'القطيف', 'Qatif', 26.5196, 50.0115),
  City('makkah', 'مكة المكرمة', 'Makkah', 21.4225, 39.8262),
  City('madinah', 'المدينة المنورة', 'Madinah', 24.4672, 39.6112),
  City('dubai', 'دبي', 'Dubai', 25.2048, 55.2708),
  City('detroit', 'ديترويت', 'Detroit', 42.3314, -83.0458),
  City('london', 'لندن', 'London', 51.5072, -0.1276),
  City('sydney', 'سيدني', 'Sydney', -33.8688, 151.2093),
];

City cityById(String id) =>
    cities.firstWhere((c) => c.id == id, orElse: () => cities.first);
