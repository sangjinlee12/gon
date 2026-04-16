import 'package:intl/intl.dart';
import '../models/project_model.dart';

class ProjectDateUtils {
  static final DateFormat _displayFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortFormat = DateFormat('MM/dd');
  static final NumberFormat _numberFormat = NumberFormat('#,###');
  static final NumberFormat _currencyFormat = NumberFormat('#,###원');

  static String formatDate(DateTime date) => _displayFormat.format(date);
  static String formatShortDate(DateTime date) => _shortFormat.format(date);
  static String formatAmount(double amount) => _numberFormat.format(amount);
  static String formatCurrency(double amount) => _currencyFormat.format(amount);
  static String formatPercent(double value) => '${value.toStringAsFixed(2)}%';

  static List<PeriodColumn> generatePeriods(
    DateTime start,
    DateTime end,
    PeriodType type,
  ) {
    switch (type) {
      case PeriodType.weekly:
        return _generateWeeklyPeriods(start, end);
      case PeriodType.monthly:
        return _generateMonthlyPeriods(start, end);
      case PeriodType.biweekly:
        return _generateBiweeklyPeriods(start, end);
    }
  }

  static List<PeriodColumn> _generateWeeklyPeriods(DateTime start, DateTime end) {
    final List<PeriodColumn> periods = [];
    // 시작일이 속한 주의 월요일로 맞춤
    DateTime current = start.subtract(Duration(days: start.weekday - 1));
    int index = 0;
    while (!current.isAfter(end)) {
      final periodEnd = current.add(const Duration(days: 6));
      final actualEnd = periodEnd.isAfter(end) ? end : periodEnd;
      periods.add(PeriodColumn(
        label: '${current.month}/${current.day}~${actualEnd.month}/${actualEnd.day}',
        start: current,
        end: actualEnd,
        index: index++,
      ));
      current = current.add(const Duration(days: 7));
    }
    return periods;
  }

  static List<PeriodColumn> _generateMonthlyPeriods(DateTime start, DateTime end) {
    final List<PeriodColumn> periods = [];
    DateTime current = DateTime(start.year, start.month, 1);
    int index = 0;
    while (!current.isAfter(end)) {
      final monthEnd = DateTime(current.year, current.month + 1, 0);
      final actualStart = current.isBefore(start) ? start : current;
      final actualEnd = monthEnd.isAfter(end) ? end : monthEnd;
      periods.add(PeriodColumn(
        label: '${current.year}.${current.month.toString().padLeft(2, '0')}',
        start: actualStart,
        end: actualEnd,
        index: index++,
      ));
      current = DateTime(current.year, current.month + 1, 1);
    }
    return periods;
  }

  static List<PeriodColumn> _generateBiweeklyPeriods(DateTime start, DateTime end) {
    final List<PeriodColumn> periods = [];
    DateTime current = DateTime(start.year, start.month, 1);
    int index = 0;
    while (!current.isAfter(end)) {
      // 상반기: 1~15일
      final mid = DateTime(current.year, current.month, 15);
      final midEnd = mid.isAfter(end) ? end : mid;
      if (!current.isAfter(end)) {
        final actualStart = current.isBefore(start) ? start : current;
        if (!actualStart.isAfter(midEnd)) {
          periods.add(PeriodColumn(
            label: '${current.month}/${current.day}~${midEnd.month}/${midEnd.day}',
            start: actualStart,
            end: midEnd,
            index: index++,
          ));
        }
      }
      // 하반기: 16일~말일
      final lastDay = DateTime(current.year, current.month + 1, 0);
      final halfStart = DateTime(current.year, current.month, 16);
      final halfEnd = lastDay.isAfter(end) ? end : lastDay;
      if (!halfStart.isAfter(end)) {
        final actualStart = halfStart.isBefore(start) ? start : halfStart;
        if (!actualStart.isAfter(halfEnd)) {
          periods.add(PeriodColumn(
            label: '${halfStart.month}/${halfStart.day}~${halfEnd.month}/${halfEnd.day}',
            start: actualStart,
            end: halfEnd,
            index: index++,
          ));
        }
      }
      current = DateTime(current.year, current.month + 1, 1);
    }
    return periods;
  }


  /// 공정의 기간별 기성률(%) 계산 (균등 배분)
  static List<double> calcEqualDistribution(
    ProcessItem process,
    List<PeriodColumn> periods,
    double totalAmount,
  ) {
    final ratio = process.ratio(totalAmount);
    final result = List<double>.filled(periods.length, 0.0);

    // 공정이 속한 기간들 찾기
    final overlapPeriods = <int>[];
    for (int i = 0; i < periods.length; i++) {
      final p = periods[i];
      if (process.startDate.isBefore(p.end.add(const Duration(days: 1))) &&
          process.endDate.isAfter(p.start.subtract(const Duration(days: 1)))) {
        overlapPeriods.add(i);
      }
    }

    if (overlapPeriods.isEmpty) return result;

    // 각 겹치는 기간에서 실제 겹치는 일수를 계산하여 비례 배분
    double totalOverlapDays = 0;
    final overlapDays = <int, int>{};
    for (final idx in overlapPeriods) {
      final p = periods[idx];
      final overlapStart = process.startDate.isAfter(p.start) ? process.startDate : p.start;
      final overlapEnd = process.endDate.isBefore(p.end) ? process.endDate : p.end;
      final days = overlapEnd.difference(overlapStart).inDays + 1;
      overlapDays[idx] = days;
      totalOverlapDays += days;
    }

    for (final idx in overlapPeriods) {
      if (totalOverlapDays > 0) {
        result[idx] = ratio * (overlapDays[idx]! / totalOverlapDays);
      }
    }

    return result;
  }

  /// 수동 배분
  static List<double> calcManualDistribution(
    ProcessItem process,
    List<PeriodColumn> periods,
    double totalAmount,
  ) {
    final ratio = process.ratio(totalAmount);
    final result = List<double>.filled(periods.length, 0.0);

    final overlapPeriods = <int>[];
    for (int i = 0; i < periods.length; i++) {
      final p = periods[i];
      if (process.startDate.isBefore(p.end.add(const Duration(days: 1))) &&
          process.endDate.isAfter(p.start.subtract(const Duration(days: 1)))) {
        overlapPeriods.add(i);
      }
    }

    if (overlapPeriods.isEmpty) return result;

    if (process.manualDistribution.length == overlapPeriods.length) {
      final total = process.manualDistribution.fold(0.0, (a, b) => a + b);
      for (int i = 0; i < overlapPeriods.length; i++) {
        final pct = total > 0 ? process.manualDistribution[i] / total : 1.0 / overlapPeriods.length;
        result[overlapPeriods[i]] = ratio * pct;
      }
    } else {
      // 균등 배분으로 대체
      for (final idx in overlapPeriods) {
        result[idx] = ratio / overlapPeriods.length;
      }
    }

    return result;
  }
}
