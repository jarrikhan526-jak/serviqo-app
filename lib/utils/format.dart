const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

/// `14 Oct 2026`
String formatDate(DateTime date, {bool year = true}) {
  final d = date.toLocal();
  return '${d.day} ${_months[d.month - 1]}${year ? ' ${d.year}' : ''}';
}

/// `10:42 AM`
String formatTime(DateTime date) {
  final d = date.toLocal();
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// `PKR 2,500`
String formatPkr(num amount) {
  final whole = amount.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return 'PKR ${amount < 0 ? '-' : ''}$buffer';
}

/// `2 hours ago`, `Yesterday`, then a date.
String relativeTime(DateTime date, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(date);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} minute${diff.inMinutes == 1 ? '' : 's'} ago';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
  }
  if (diff.inDays < 2) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  return formatDate(date);
}

/// Today → time, yesterday → "Yesterday", otherwise a date.
String compactStamp(DateTime date, {DateTime? now}) {
  final current = (now ?? DateTime.now()).toLocal();
  final d = date.toLocal();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(d.year, d.month, d.day);
  final days = today.difference(day).inDays;
  if (days == 0) return formatTime(d);
  if (days == 1) return 'Yesterday';
  return formatDate(d);
}
