import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
String rs(num v) => _money.format(v);
String kgText(num v) => '${v.toStringAsFixed(3)} kg';
final dateTimeFmt = DateFormat('dd MMM yyyy, hh:mm a');
final dateFmt = DateFormat('dd MMM yyyy');

/// Keeps the last 10 digits of whatever was typed/pasted (removes +91, spaces, dashes).
String normalizePhone(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.length > 10 ? d.substring(d.length - 10) : d;
}
