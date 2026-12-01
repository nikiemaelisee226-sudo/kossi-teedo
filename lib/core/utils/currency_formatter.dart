import 'package:intl/intl.dart';

String formatFcfa(int amount) {
  final formatter = NumberFormat('#,##0', 'fr_FR');
  return '${formatter.format(amount)} FCFA';
}
