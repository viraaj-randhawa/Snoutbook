import 'package:flutter_test/flutter_test.dart';
import 'package:pawid/core/format/dates.dart';

void main() {
  test('a short date in English: day, then the month in three letters', () {
    expect([for (var m = 1; m <= 12; m++) shortDate(DateTime(2026, m, 3))], [
      '3 Jan', '3 Feb', '3 Mar', '3 Apr', '3 May', '3 Jun', //
      '3 Jul', '3 Aug', '3 Sep', '3 Oct', '3 Nov', '3 Dec',
    ]);
    expect(shortDate(DateTime(2026, 12, 31)), '31 Dec');
  });
}
