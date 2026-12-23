import 'package:flutter_test/flutter_test.dart';
import 'package:lmd_partner/core/validators.dart';

void main() {
  test('phone requires Indian +91 format', () {
    expect(AppValidators.phone('9876543210'), isNotNull);
    expect(AppValidators.phone('+919876543210'), isNull);
  });

  test('PAN validation', () {
    expect(AppValidators.pan('ABCDE1234F'), isNull);
    expect(AppValidators.pan('INVALID'), isNotNull);
  });

  test('GSTIN supports NOT_APPLICABLE', () {
    expect(AppValidators.gstOrNotApplicable('NOT_APPLICABLE'), isNull);
  });

  test('positive integer rejects zero', () {
    expect(AppValidators.positiveInteger('0'), isNotNull);
    expect(AppValidators.positiveInteger('2'), isNull);
  });

  test('positive number rejects non-finite values', () {
    expect(AppValidators.positiveNumber('NaN'), isNotNull);
    expect(AppValidators.positiveNumber('Infinity'), isNotNull);
    expect(AppValidators.positiveNumber('12.5'), isNull);
  });

  test('coordinates require finite values within geographic ranges', () {
    expect(AppValidators.latitude('90'), isNull);
    expect(AppValidators.latitude('90.1'), isNotNull);
    expect(AppValidators.longitude('-180'), isNull);
    expect(AppValidators.longitude('181'), isNotNull);
    expect(AppValidators.latitude('NaN'), isNotNull);
  });

  test('stay date rejects past date', () {
    expect(AppValidators.stayDate('2020-01-01'), isNotNull);
  });

  test('stay date rejects impossible calendar dates', () {
    expect(AppValidators.stayDate('2026-02-30'), isNotNull);
    final today = DateTime.now();
    final todayValue =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    expect(AppValidators.stayDate(todayValue), isNull);
  });
}
