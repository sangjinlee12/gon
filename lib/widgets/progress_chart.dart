import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../utils/date_utils.dart';
import 'gradient_card.dart';

class ProgressSummaryPanel extends StatelessWidget {
  const ProgressSummaryPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final periods = provider.periods;
        final totals = provider.periodTotals;
        final cumulative = provider.cumulativeRates;
        final showSCurve = provider.showSCurve;
        final processes = provider.processes;

        if (periods.isEmpty || processes.isEmpty) {
          return GradientCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(Icons.area_chart, size: 48, color: AppColors.primary.withValues(alpha: 0.3)),
                    const SizedBox(height: 12),
                    const Text('공정을 입력하면 진도율이 계산됩니다.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          );
        }

        return GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                title: '진도율 요약',
                subtitle: '기간별 기성률 및 누계 공정률',
                icon: Icons.trending_up,
                trailing: GradientButton(
                  label: showSCurve ? 'S-Curve 숨기기' : 'S-Curve 표시',
                  icon: showSCurve ? Icons.visibility_off : Icons.show_chart,
                  onPressed: provider.toggleSCurve,
                  outlined: true,
                ),
              ),
              const SizedBox(height: 16),
              // 공정 비율 요약 카드들
              _buildProcessRatioCards(provider),
              const SizedBox(height: 16),
              // 기간별 진도 테이블
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildProgressTable(periods, totals, cumulative),
              ),
              if (showSCurve) ...[
                const SizedBox(height: 20),
                _SCurveChart(periods: periods, cumulative: cumulative),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildProcessRatioCards(ProjectProvider provider) {
    final processes = provider.processes;
    final totalAmt = provider.projectInfo.totalAmount;
    if (totalAmt <= 0) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: processes.asMap().entries.map((e) {
        final color = AppColors.getProcessColor(e.key);
        final process = e.value;
        final ratio = process.ratio(totalAmt);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(process.name,
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${ratio.toStringAsFixed(2)}%',
                style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(ProjectDateUtils.formatCurrency(process.amount),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildProgressTable(
      List<PeriodColumn> periods, List<double> totals, List<double> cumulative) {
    return Table(
      border: TableBorder.all(color: AppColors.border, width: 0.5,
          borderRadius: BorderRadius.circular(8)),
      defaultColumnWidth: const FixedColumnWidth(90),
      columnWidths: const {0: FixedColumnWidth(120)},
      children: [
        // 헤더
        TableRow(
          decoration: const BoxDecoration(
            color: Color(0xFF1E293B),
          ),
          children: [
            _tableHeader('구분'),
            ...periods.map((p) => _tableHeader(p.label)),
          ],
        ),
        // 기간별 기성률
        TableRow(
          decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.08)),
          children: [
            _tableCell('기간별\n기성률(%)', isLabel: true, color: AppColors.secondary),
            ...totals.map((v) => _tableCell(
              v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
              color: v > 0 ? AppColors.secondary : AppColors.textSecondary,
            )),
          ],
        ),
        // 누계 기성률
        TableRow(
          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08)),
          children: [
            _tableCell('누계\n기성률(%)', isLabel: true, color: AppColors.primary),
            ...cumulative.map((v) => _tableCell(
              v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
              color: v > 0 ? AppColors.primary : AppColors.textSecondary,
              isBold: true,
            )),
          ],
        ),
      ],
    );
  }

  Widget _tableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Text(
        text,
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _tableCell(String text,
      {bool isLabel = false, Color? color, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          color: color ?? AppColors.textPrimary,
          fontSize: isLabel ? 11 : 12,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        ),
        textAlign: isLabel ? TextAlign.left : TextAlign.center,
      ),
    );
  }
}

class _SCurveChart extends StatelessWidget {
  final List<PeriodColumn> periods;
  final List<double> cumulative;

  const _SCurveChart({required this.periods, required this.cumulative});

  @override
  Widget build(BuildContext context) {
    final spots = cumulative.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value);
    }).toList();

    // S자 형태를 위해 앞에 0 추가
    final allSpots = [FlSpot(-0.5, 0), ...spots];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.show_chart, color: AppColors.primary, size: 18),
            SizedBox(width: 8),
            Text('S-Curve 누계 공정률',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 220,
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                getDrawingHorizontalLine: (_) => const FlLine(
                  color: Color(0xFF2A2A4A),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (_) => const FlLine(
                  color: Color(0xFF2A2A4A),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}%',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      final idx = value.round();
                      if (idx >= 0 && idx < periods.length) {
                        final label = periods[idx].label;
                        final parts = label.split('\n').first;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            parts.length > 7 ? parts.substring(0, 7) : parts,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 8),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: AppColors.border, width: 1),
              ),
              minX: -0.5,
              maxX: periods.length.toDouble() - 0.5,
              minY: 0,
              maxY: 100,
              lineBarsData: [
                LineChartBarData(
                  spots: allSpots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.primary,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.3),
                        AppColors.secondary.withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final idx = spot.x.round();
                      final label = idx >= 0 && idx < periods.length
                          ? periods[idx].label
                          : '';
                      return LineTooltipItem(
                        '$label\n${spot.y.toStringAsFixed(2)}%',
                        const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 20, height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  )),
              const SizedBox(width: 6),
              const Text('계획 누계 공정률',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }
}
