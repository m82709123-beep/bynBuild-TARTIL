import 'dart:math' as math;

class PrayerMoment {
  const PrayerMoment(this.name, this.time);
  final String name;
  final DateTime time;
}

class PrayerSchedule {
  const PrayerSchedule(this.moments);
  final List<PrayerMoment> moments;

  PrayerMoment? get next {
    final now = DateTime.now();
    for (final moment in moments) {
      if (moment.name != 'الشروق' && moment.time.isAfter(now)) return moment;
    }
    return null;
  }

  Duration? timeUntilNext() {
    final item = next;
    if (item != null) return item.time.difference(DateTime.now());
    if (moments.isEmpty) return null;
    final tomorrow = moments.first.time.add(const Duration(days: 1));
    return tomorrow.difference(DateTime.now());
  }
}

class IslamicCalculations {
  static double _rad(double deg) => deg * math.pi / 180;
  static double _deg(double rad) => rad * 180 / math.pi;

  /// A local solar-position approximation using 18° Fajr and 17° Isha.
  /// The selected method is intentionally stated in the UI; fine local offsets
  /// may be needed to match a regional authority's published timetable.
  static PrayerSchedule prayerTimes(DateTime date, double latitude, double longitude) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    final gamma = 2 * math.pi / 365 * (dayOfYear - 1);
    final eqTime = 229.18 * (0.000075 +
        0.001868 * math.cos(gamma) -
        0.032077 * math.sin(gamma) -
        0.014615 * math.cos(2 * gamma) -
        0.040849 * math.sin(2 * gamma));
    final decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final lat = _rad(latitude);
    final declination = decl;
    final timezoneMinutes = date.timeZoneOffset.inMinutes;
    final solarNoon = 720 - 4 * longitude - eqTime + timezoneMinutes;

    double? hourAngleForAltitude(double altitudeDegrees) {
      final altitude = _rad(altitudeDegrees);
      final denominator = math.cos(lat) * math.cos(declination);
      if (denominator.abs() < 1e-9) return null;
      final cosHour = (math.sin(altitude) - math.sin(lat) * math.sin(declination)) / denominator;
      if (cosHour < -1 || cosHour > 1) return null;
      return _deg(math.acos(cosHour));
    }

    final sunriseAngle = hourAngleForAltitude(-0.833);
    final fajrAngle = hourAngleForAltitude(-18);
    final ishaAngle = hourAngleForAltitude(-17);
    final asrAltitude = math.atan(1 / (1 + math.tan((lat - declination).abs())));
    final asrAngle = hourAngleForAltitude(_deg(asrAltitude));
    if (sunriseAngle == null || fajrAngle == null || ishaAngle == null || asrAngle == null) {
      return const PrayerSchedule([]);
    }

    DateTime at(double minutes) {
      return DateTime(date.year, date.month, date.day).add(Duration(minutes: minutes.round()));
    }

    return PrayerSchedule([
      PrayerMoment('الفجر', at(solarNoon - fajrAngle * 4)),
      PrayerMoment('الشروق', at(solarNoon - sunriseAngle * 4)),
      PrayerMoment('الظهر', at(solarNoon)),
      PrayerMoment('العصر', at(solarNoon + asrAngle * 4)),
      PrayerMoment('المغرب', at(solarNoon + sunriseAngle * 4)),
      PrayerMoment('العشاء', at(solarNoon + ishaAngle * 4)),
    ]);
  }

  static double qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.422487;
    const kaabaLon = 39.826206;
    final lat1 = _rad(latitude);
    final lat2 = _rad(kaabaLat);
    final deltaLon = _rad(kaabaLon - longitude);
    final y = math.sin(deltaLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(deltaLon);
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  /// Civil tabular Hijri date estimate. It is not an official moon-sighting date.
  static ({int day, int month, int year}) hijriEstimate(DateTime date) {
    final a = (14 - date.month) ~/ 12;
    final y = date.year + 4800 - a;
    final m = date.month + 12 * a - 3;
    final julian = date.day + ((153 * m + 2) ~/ 5) + 365 * y + (y ~/ 4) -
        (y ~/ 100) + (y ~/ 400) - 32045;
    var l = julian - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;
    return (day: day, month: month, year: year);
  }
}
