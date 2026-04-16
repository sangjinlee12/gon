import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../utils/date_utils.dart';
import 'gradient_card.dart';

class GanttChart extends StatelessWidget {
  const GanttChart({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final info = provider.projectInfo;
        final processes = provider.processes;
        final periods = provider.periods;

        if (info.startDate == null || info.endDate == null) {
          return const _EmptyState(message: '착공일과 준공일을 먼저 입력해주세요.');
        }
        if (processes.isEmpty) {
          return const _EmptyState(message: '공정을 추가하면 공정표가 표시됩니다.');
        }
        if (periods.isEmpty) {
          return const _EmptyState(message: '기간 정보를 확인해주세요.');
        }

        return GradientCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                title: '공정표 (Gantt Chart)',
                subtitle: '막대형 공정 일정표',
                icon: Icons.bar_chart,
                trailing: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        info.periodType.label,
                        style: const TextStyle(
                            color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _GanttTable(
                  processes: processes,
                  periods: periods,
                  totalAmount: info.totalAmount,
                  periodRates: provider.periodRates,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GanttTable extends StatelessWidget {
  final List<ProcessItem> processes;
  final List<PeriodColumn> periods;
  final double totalAmount;
  final List<List<double>> periodRates;

  static const double rowHeight = 48.0;
  static const double headerHeight = 56.0;
  static const double labelColWidth = 140.0;
  static const double periodColWidth = 80.0;
  static const double ratioColWidth = 64.0;
  static const double amountColWidth = 110.0;

  const _GanttTable({
    required this.processes,
    required this.periods,
    required this.totalAmount,
    required this.periodRates,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 헤더 행
        _buildHeaderRow(),
        const SizedBox(height: 4),
        // 공정 행
        ...processes.asMap().entries.map((e) => _buildProcessRow(e.key, e.value)),
        const SizedBox(height: 8),
        // 기간별 합계 행
        _buildTotalsRow(context),
      ],
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // 번호
        _headerCell('No.', width: 40, alignment: Alignment.center),
        // 공정명
        _headerCell('공정명', width: labelColWidth),
        // 기간
        _headerCell('기간', width: 60, alignment: Alignment.center),
        // 금액
        _headerCell('공정금액', width: amountColWidth, alignment: Alignment.centerRight),
        // 비율
        _headerCell('비율(%)', width: ratioColWidth, alignment: Alignment.center),
        // 기간 열들
        ...periods.map((p) => _periodHeaderCell(p)),
      ],
    );
  }

  Widget _headerCell(String text,
      {double? width, Alignment alignment = Alignment.centerLeft}) {
    return Container(
      width: width,
      height: headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(6),
      ),
      margin: const EdgeInsets.only(right: 2),
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _periodHeaderCell(PeriodColumn period) {
    return Container(
      width: periodColWidth,
      height: headerHeight,
      margin: const EdgeInsets.only(right: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF334155),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            period.label,
            style: const TextStyle(
                color: Color(0xFFCBD5E1), fontSize: 9, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProcessRow(int index, ProcessItem process) {
    final color = AppColors.getProcessColor(index);
    final ratio = totalAmount > 0 ? process.ratio(totalAmount) : 0.0;
    final rates = index < periodRates.length ? periodRates[index] : <double>[];

    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 번호
          _dataCell(
            child: Text(
              '${index + 1}',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            width: 40,
          ),
          // 공정명
          _dataCell(
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    process.name,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            width: labelColWidth,
          ),
          // 기간
          _dataCell(
            child: Text(
              '${process.durationDays}일',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
              textAlign: TextAlign.center,
            ),
            width: 60,
          ),
          // 금액
          _dataCell(
            child: Text(
              ProjectDateUtils.formatAmount(process.amount),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 11),
              textAlign: TextAlign.right,
            ),
            width: amountColWidth,
          ),
          // 비율
          _dataCell(
            child: Text(
              '${ratio.toStringAsFixed(2)}%',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            width: ratioColWidth,
          ),
          // 기간별 Gantt bar
          ...periods.asMap().entries.map((pe) {
            final pIdx = pe.key;
            final period = pe.value;
            final rate = pIdx < rates.length ? rates[pIdx] : 0.0;
            final hasBar = _processOverlapsPeriod(process, period);
            return _ganttCell(color, hasBar, rate, pIdx == 0, pIdx == periods.length - 1);
          }),
        ],
      ),
    );
  }

  bool _processOverlapsPeriod(ProcessItem process, PeriodColumn period) {
    return process.startDate.isBefore(period.end.add(const Duration(days: 1))) &&
        process.endDate.isAfter(period.start.subtract(const Duration(days: 1)));
  }

  Widget _ganttCell(Color color, bool hasBar, double rate, bool isFirst, bool isLast) {
    return Container(
      width: periodColWidth,
      height: rowHeight,
      margin: const EdgeInsets.only(right: 2),
      decoration: BoxDecoration(
        color: hasBar ? color.withValues(alpha: 0.12) : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: hasBar ? color.withValues(alpha: 0.35) : AppColors.border,
        ),
      ),
      child: hasBar
          ? Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 3, right: 3, top: 11, bottom: 11,
                  child: Container(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (rate > 0)
                  Text(
                    '${rate.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            )
          : null,
    );
  }

  Widget _buildTotalsRow(BuildContext context) {
    final provider = context.read<ProjectProvider>();
    final totals = provider.periodTotals;
    final cumulative = provider.cumulativeRates;

    return Column(
      children: [
        // 기간별 기성률
        Container(
          margin: const EdgeInsets.only(bottom: 3),
          child: Row(
            children: [
              _totalCell('기간별\n기성률(%)', width: 40 + labelColWidth + 60 + amountColWidth + ratioColWidth + 10),
              ...totals.asMap().entries.map((e) {
                final v = e.value;
                return Container(
                  width: periodColWidth,
                  height: rowHeight * 0.9,
                  margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: Text(
                      v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
                      style: TextStyle(
                        color: v > 0 ? AppColors.secondary : AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        // 누계 기성률
        Row(
          children: [
            _totalCell('누계\n기성률(%)', width: 40 + labelColWidth + 60 + amountColWidth + ratioColWidth + 10,
                color: AppColors.primary),
            ...cumulative.asMap().entries.map((e) {
              final v = e.value;
              return Container(
                width: periodColWidth,
                height: rowHeight * 0.9,
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: Text(
                    v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
                    style: TextStyle(
                      color: v > 0 ? AppColors.primary : AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _dataCell({required Widget child, required double width}) {
    return Container(
      width: width,
      height: rowHeight,
      margin: const EdgeInsets.only(right: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
  }

  Widget _totalCell(String text, {required double width, Color? color}) {
    final c = color ?? AppColors.secondary;
    return Container(
      width: width,
      height: rowHeight * 0.9,
      margin: const EdgeInsets.only(right: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withValues(alpha: 0.30)),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(
            color: c,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return GradientCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Icon(Icons.schedule, size: 48, color: AppColors.secondary.withValues(alpha: 0.4)),
              const SizedBox(height: 12),
              Text(message,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
