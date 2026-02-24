import 'package:shamsi_date/shamsi_date.dart';

String toPersianDigits(String input) {
  const en = ['0','1','2','3','4','5','6','7','8','9'];
  const fa = ['۰','۱','۲','۳','۴','۵','۶','۷','۸','۹'];
  var out = input;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(en[i], fa[i]);
  }
  return out;
}

String formatJalaliDate(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  final m = j.month.toString().padLeft(2, '0');
  final d = j.day.toString().padLeft(2, '0');
  return toPersianDigits('${j.year}/$m/$d');
}

String formatJalaliDateTime(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  final m = j.month.toString().padLeft(2, '0');
  final d = j.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return toPersianDigits('${j.year}/$m/$d  $hh:$mm');
}

String formatCountdown(DateTime deadline, DateTime now) {
  final diff = deadline.difference(now);
  if (diff.isNegative) return 'پایان یافته';

  final totalMinutes = diff.inMinutes;
  final days = totalMinutes ~/ (24 * 60);
  final hours = (totalMinutes % (24 * 60)) ~/ 60;
  final minutes = totalMinutes % 60;

  if (days > 0) {
    return toPersianDigits('$days روز و $hours ساعت');
  }
  if (hours > 0) {
    return toPersianDigits('$hours ساعت و $minutes دقیقه');
  }
  return toPersianDigits('$minutes دقیقه');
}

String formatDaysToEvent(DateTime event, DateTime now) {
  final diff = DateTime(event.year, event.month, event.day)
      .difference(DateTime(now.year, now.month, now.day));
  final d = diff.inDays;
  if (d == 0) return 'امروز';
  if (d == 1) return 'فردا';
  if (d == -1) return 'دیروز';
  if (d > 1) return toPersianDigits('$d روز دیگر');
  return toPersianDigits('${d.abs()} روز قبل');
}
