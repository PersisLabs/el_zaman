// ═══════════════════════════════════════════════════════════════════
// FILE: lib/pages/display/services/falak_realtime.dart
//
// Posisi Matahari & Bulan saat ini (dihitung di isolate). Dipakai panel
// info (template Sidebar) dan strip info layar Minimalis.
// ═══════════════════════════════════════════════════════════════════

import 'package:persis_times/persis_times.dart';

// ═══════════════════════════════════════════════════════════════════
// REALTIME ISOLATE — Posisi Matahari & Bulan
// ═══════════════════════════════════════════════════════════════════

class RealtimeInput {
  final int day, month, year;
  final double hour;
  final double gLon, gLat, elev, tmZn;

  const RealtimeInput({
    required this.day,
    required this.month,
    required this.year,
    required this.hour,
    required this.gLon,
    required this.gLat,
    required this.elev,
    required this.tmZn,
  });
}

class RealtimeResult {
  final double sunAz, sunAlt;
  final double sunTopoRA, sunTopoDec, sunTopoLHA;
  final double sunTopoSD, sunEoT;
  final double moonAz, moonAlt, moonElong;
  final double moonTopoRA, moonTopoDec;
  final double moonTopoSD, moonTopoIllum;
  final String? moonRise, moonTransit, moonSet;

  const RealtimeResult({
    required this.sunAz,
    required this.sunAlt,
    required this.sunTopoRA,
    required this.sunTopoDec,
    required this.sunTopoLHA,
    required this.sunTopoSD,
    required this.sunEoT,
    required this.moonAz,
    required this.moonAlt,
    required this.moonElong,
    required this.moonTopoRA,
    required this.moonTopoDec,
    required this.moonTopoSD,
    required this.moonTopoIllum,
    this.moonRise,
    this.moonTransit,
    this.moonSet,
  });
}

RealtimeResult hitungRealtimeIsolate(RealtimeInput input) {
  final jdCalc = JulianDay();
  final dtCalc = DynamicalTime();
  final mf = MathFunction();
  final sunFunc = SunFunction();
  final moonFunc = MoonFunction();

  final jd =
      jdCalc.kmjd(input.day, input.month, input.year, input.hour, input.tmZn);
  final dT = dtCalc.deltaT(jd);

  final lon = input.gLon;
  final lat = input.gLat;
  final elev = input.elev;
  final tz = input.tmZn;
  final d = input.day;
  final m = input.month;
  final y = input.year;

  final sunTopoAz = sunFunc.sunTopocentricAzimuth(jd, dT, lon, lat, elev);
  final sunTopoAlt = sunFunc.sunTopocentricAltitude(
      jd, dT, lon, lat, elev, 1010.0, 10.0, 'htoc');
  final sunTopoRA =
      sunFunc.sunTopocentricRightAscension(jd, dT, lon, lat, elev);
  final sunTopoDec = sunFunc.sunTopocentricDeclination(jd, dT, lon, lat, elev);
  final sunTopoLHA =
      sunFunc.sunTopocentricLocalHourAngel(jd, dT, lon, lat, elev);
  final sunTopoSD = sunFunc.sunTopocentricSemidiameter(jd, dT, lon, lat, elev);
  final sunEoT = sunFunc.equationOfTime(jd, dT);

  final moonTopoAz = moonFunc.moonTopocentricAzimuth(jd, dT, lon, lat, elev);
  final moonTopoAlt = moonFunc.moonTopocentricAltitude(
      jd, dT, lon, lat, elev, 1010.0, 10.0, 'htoc');
  final moonGeoElong = moonFunc.moonSunGeocentricElongation(jd, dT);
  final moonTopoRA =
      moonFunc.moonTopocentricRightAscension(jd, dT, lon, lat, elev);
  final moonTopoDec =
      moonFunc.moonTopocentricDeclination(jd, dT, lon, lat, elev);
  final moonTopoSD =
      moonFunc.moonTopocentricSemidiameter(jd, dT, lon, lat, elev);
  final moonTopoIllum =
      moonFunc.moonTopocentricDiskIlluminatedFraction(jd, dT, lon, lat, elev) /
          100.0;

  String? moonRise, moonTransit, moonSet;
  try {
    final jd0 = jdCalc.kmjd(d, m, y, 0.0, 0.0);
    final rise =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'RISE', 3);
    final transit =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'TRANSIT', 3);
    final set =
        moonFunc.moonTransitRiseSet(d, m, y, lon, lat, elev, tz, 'SET', 3);
    String fmtRts(double val) {
      final jamDes =
          double.parse(jdCalc.jdkm(jd0 + (val - tz) / 24.0, tz, 'JAMDES'));
      return mf.dhhms(jamDes,
          optResult: 'HH:MM:SS', secDecPlaces: 0, posNegSign: '');
    }

    if (rise > 0) moonRise = fmtRts(rise);
    if (transit > 0) moonTransit = fmtRts(transit);
    if (set > 0) moonSet = fmtRts(set);
  } catch (_) {}

  return RealtimeResult(
    sunAz: sunTopoAz,
    sunAlt: sunTopoAlt,
    sunTopoRA: sunTopoRA,
    sunTopoDec: sunTopoDec,
    sunTopoLHA: sunTopoLHA,
    sunTopoSD: sunTopoSD,
    sunEoT: sunEoT,
    moonAz: moonTopoAz,
    moonAlt: moonTopoAlt,
    moonElong: moonGeoElong,
    moonTopoRA: moonTopoRA,
    moonTopoDec: moonTopoDec,
    moonTopoSD: moonTopoSD,
    moonTopoIllum: moonTopoIllum,
    moonRise: moonRise,
    moonTransit: moonTransit,
    moonSet: moonSet,
  );
}
