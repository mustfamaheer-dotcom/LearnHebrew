import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Canonical Israel Time (`Asia/Jerusalem`) utilities matching
/// `frontend/src/lib/timeUtils.ts`.
///
/// All Engrew `TimeSlot` strings (`"09:00"`) and `Lesson` dates are anchored
/// strictly to `Asia/Jerusalem` (IST UTC+2 / IDT UTC+3) with DST transitions.
abstract final class IsraelTime {
  static const String zoneId = 'Asia/Jerusalem';
  static bool _initialized = false;
  static tz.Location? _location;

  /// Must be called once during app bootstrap (safe to call repeatedly).
  static void ensureInitialized() {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    _location = tz.getLocation(zoneId);
    _initialized = true;
  }

  static tz.Location get location {
    ensureInitialized();
    return _location!;
  }

  /// Current instant represented in `Asia/Jerusalem`.
  static tz.TZDateTime now() => tz.TZDateTime.now(location);

  /// Converts any [DateTime] (UTC or local) into `Asia/Jerusalem`.
  static tz.TZDateTime fromDateTime(DateTime dateTime) =>
      tz.TZDateTime.from(dateTime.toUtc(), location);

  /// Constructs a UTC [DateTime] representing a teacher's Israel-Time slot.
  static DateTime slotToUtc({
    required int year,
    required int month,
    required int day,
    required String startTime,
  }) {
    final parts = startTime.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final israelDt = tz.TZDateTime(location, year, month, day, hour, minute);
    return israelDt.toUtc();
  }

  /// Formats a [DateTime] in 12-hour `hh:mm a` Israel Time (e.g. `06:30 PM`).
  static String format12h(DateTime dateTime) {
    final israelDt = fromDateTime(dateTime);
    return DateFormat('hh:mm a', 'en_US').format(israelDt);
  }

  /// Formats a `HH:mm` 24-hour slot string (e.g. `"18:30"`) into `"06:30 PM"`.
  static String formatSlot12h(String hhMm) {
    final parts = hhMm.split(':');
    if (parts.length < 2) return hhMm;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return hhMm;
    final reference = DateTime.utc(2026, 1, 1, hour, minute);
    return DateFormat('hh:mm a', 'en_US').format(reference);
  }

  /// Formats a [DateTime] in user's local device timezone (`hh:mm a`).
  static String formatLocal12h(DateTime dateTime) {
    return DateFormat('hh:mm a', 'en_US').format(dateTime.toLocal());
  }

  /// Formats the Israel date header (e.g. `Thu, Dec 24`).
  static String formatDateShort(DateTime dateTime, {String locale = 'en'}) {
    final israelDt = fromDateTime(dateTime);
    return DateFormat('EEE, MMM d', locale).format(israelDt);
  }

  /// Returns `IST` (UTC+2) or `IDT` (UTC+3) for the given instant.
  static String abbreviation(DateTime dateTime) {
    final offsetHours = fromDateTime(dateTime).timeZoneOffset.inHours;
    return offsetHours >= 3 ? 'IDT' : 'IST';
  }

  /// Returns `true` if the device's current UTC offset differs from Israel Time.
  static bool differsFromDeviceTime([DateTime? reference]) {
    final instant = reference ?? DateTime.now().toUtc();
    final israelOffset = fromDateTime(instant).timeZoneOffset;
    final deviceOffset = instant.toLocal().timeZoneOffset;
    return israelOffset != deviceOffset;
  }
}
