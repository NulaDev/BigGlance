.pragma library

// Sunrise / sunset calculated locally (SunCalc / NOAA approximation, ~1 min accuracy).
// Returns { rise: Date, set: Date } for the day of `date`, or null for polar day/night.

var rad = Math.PI / 180;
var dayMs = 86400000, J1970 = 2440588, J2000 = 2451545, J0 = 0.0009;
var e = rad * 23.4397;

function toJulian(d) { return d.valueOf() / dayMs - 0.5 + J1970; }
function fromJulian(j) { return new Date((j + 0.5 - J1970) * dayMs); }
function toDays(d) { return toJulian(d) - J2000; }
function meanAnomaly(d) { return rad * (357.5291 + 0.98560028 * d); }
function eclipticLongitude(M) {
    var C = rad * (1.9148 * Math.sin(M) + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M));
    return M + C + rad * 102.9372 + Math.PI;
}
function declination(L) { return Math.asin(Math.sin(e) * Math.sin(L)); }
function julianCycle(d, lw) { return Math.round(d - J0 - lw / (2 * Math.PI)); }
function approxTransit(Ht, lw, n) { return J0 + (Ht + lw) / (2 * Math.PI) + n; }
function solarTransitJ(ds, M, L) { return J2000 + ds + 0.0053 * Math.sin(M) - 0.0069 * Math.sin(2 * L); }
function hourAngle(h, phi, dec) {
    return Math.acos((Math.sin(h) - Math.sin(phi) * Math.sin(dec)) / (Math.cos(phi) * Math.cos(dec)));
}

function times(date, lat, lon) {
    if (!isFinite(lat) || !isFinite(lon) || (lat === 0 && lon === 0)) return null;
    var noon = new Date(date.getTime());
    noon.setHours(12, 0, 0, 0);
    var lw = rad * -lon, phi = rad * lat;
    var d = toDays(noon);
    var n = julianCycle(d, lw);
    var ds = approxTransit(0, lw, n);
    var M = meanAnomaly(ds);
    var L = eclipticLongitude(M);
    var dec = declination(L);
    var Jnoon = solarTransitJ(ds, M, L);
    var w = hourAngle(rad * -0.833, phi, dec);
    if (isNaN(w)) return null;
    var Jset = solarTransitJ(approxTransit(w, lw, n), M, L);
    var Jrise = Jnoon - (Jset - Jnoon);
    return { rise: fromJulian(Jrise), set: fromJulian(Jset) };
}
