import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../utils/date_utils.dart';
import 'gradient_card.dart';

class ProjectInfoPanel extends StatefulWidget {
  const ProjectInfoPanel({super.key});

  @override
  State<ProjectInfoPanel> createState() => _ProjectInfoPanelState();
}

class _ProjectInfoPanelState extends State<ProjectInfoPanel> {
  late TextEditingController _nameCtrl;
  late TextEditingController _amountCtrl;
  final FocusNode _amountFocus = FocusNode();
  bool _amountEditing = false; // 편집 중 여부 (콤마 제거 상태)

  @override
  void initState() {
    super.initState();
    final info = context.read<ProjectProvider>().projectInfo;
    _nameCtrl = TextEditingController(text: info.projectName);
    _amountCtrl = TextEditingController(
        text: info.totalAmount > 0
            ? ProjectDateUtils.formatAmount(info.totalAmount)
            : '');

    // 포커스 이탈 시 자동 저장 + 콤마 포맷 적용
    _amountFocus.addListener(() {
      if (!_amountFocus.hasFocus && _amountEditing) {
        _amountEditing = false;
        _commitAmount();
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  /// 공사명 변경 즉시 반영
  void _updateName(String value) {
    final provider = context.read<ProjectProvider>();
    final info = provider.projectInfo;
    provider.updateProjectInfo(info.copyWith(projectName: value));
  }

  /// 금액 최종 확정 (포맷 + 저장)
  void _commitAmount() {
    final raw = _amountCtrl.text.replaceAll(',', '').replaceAll('원', '').trim();
    final amount = double.tryParse(raw) ?? 0;

    // 콤마 포맷 적용
    if (amount > 0) {
      _amountCtrl.text = ProjectDateUtils.formatAmount(amount);
      // 커서 맨 끝으로
      _amountCtrl.selection = TextSelection.collapsed(
          offset: _amountCtrl.text.length);
    } else {
      _amountCtrl.text = '';
    }

    // Provider 저장
    final provider = context.read<ProjectProvider>();
    final info = provider.projectInfo;
    provider.updateProjectInfo(info.copyWith(totalAmount: amount));
  }

  /// 금액 입력 중 실시간 처리 (숫자만 허용, 저장도 실시간)
  void _onAmountChanged(String value) {
    _amountEditing = true;
    // 숫자 외 문자 제거 후 실시간 저장
    final raw = value.replaceAll(',', '').replaceAll('원', '').trim();
    final amount = double.tryParse(raw) ?? 0;

    final provider = context.read<ProjectProvider>();
    final info = provider.projectInfo;
    provider.updateProjectInfo(info.copyWith(totalAmount: amount));
  }

  Future<void> _pickDate(bool isStart) async {
    final provider = context.read<ProjectProvider>();
    final info = provider.projectInfo;
    final initial = isStart
        ? (info.startDate ?? DateTime.now())
        : (info.endDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (ctx, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      if (isStart) {
        provider.updateProjectInfo(info.copyWith(startDate: picked));
      } else {
        if (info.startDate != null && picked.isBefore(info.startDate!)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('종료일이 시작일보다 빠를 수 없습니다.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
        provider.updateProjectInfo(info.copyWith(endDate: picked));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final info = provider.projectInfo;
        return GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                title: '기본정보',
                subtitle: '공사의 기본 정보를 입력하세요',
                icon: Icons.info_outline,
              ),
              const SizedBox(height: 20),

              // 공사명
              _buildLabel('공사명'),
              const SizedBox(height: 6),
              _buildNameField(),

              const SizedBox(height: 14),

              // 날짜
              Row(
                children: [
                  Expanded(
                    child: _buildDateField(
                      label: '착공일',
                      date: info.startDate,
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateField(
                      label: '준공일',
                      date: info.endDate,
                      onTap: () => _pickDate(false),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 총 공사금액
              _buildLabel('총 공사금액 (원)'),
              const SizedBox(height: 6),
              _buildAmountField(info),

              const SizedBox(height: 14),

              // 기간 표시 방식
              _buildPeriodSelector(info, provider),

              // 공사 요약
              if (info.startDate != null && info.endDate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _buildProjectSummary(info),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w500),
    );
  }

  Widget _buildNameField() {
    return TextField(
      controller: _nameCtrl,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
      onChanged: _updateName,
      decoration: InputDecoration(
        hintText: '예: ○○빌딩 전기공사',
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon:
            const Icon(Icons.business, color: AppColors.primary, size: 18),
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildAmountField(ProjectInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _amountCtrl,
          focusNode: _amountFocus,
          // 숫자와 콤마만 허용
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d,]')),
          ],
          keyboardType:
              const TextInputType.numberWithOptions(decimal: false),
          style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600),
          onTap: () {
            // 포커스 시 콤마 제거하여 순수 숫자만 표시
            final raw = _amountCtrl.text.replaceAll(',', '');
            _amountCtrl.text = raw;
            _amountCtrl.selection = TextSelection.collapsed(
                offset: _amountCtrl.text.length);
            _amountEditing = true;
          },
          onChanged: _onAmountChanged,
          onEditingComplete: () {
            _amountEditing = false;
            _commitAmount();
            FocusScope.of(context).unfocus();
          },
          onSubmitted: (_) {
            _amountEditing = false;
            _commitAmount();
            FocusScope.of(context).unfocus();
          },
          decoration: InputDecoration(
            hintText: '예: 100000000',
            hintStyle: const TextStyle(color: AppColors.textSecondary),
            prefixIcon: const Icon(Icons.monetization_on_outlined,
                color: AppColors.primary, size: 18),
            suffixText: '원',
            suffixStyle:
                const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            filled: true,
            fillColor: AppColors.surfaceLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
        // 실시간 금액 표시 (천단위 콤마)
        if (info.totalAmount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 14),
                const SizedBox(width: 4),
                Text(
                  ProjectDateUtils.formatCurrency(info.totalAmount),
                  style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 13,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(
                  '(${_formatAmountKorean(info.totalAmount)})',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 금액 한글 표기 (억/만 단위)
  String _formatAmountKorean(double amount) {
    final int amt = amount.toInt();
    if (amt >= 100000000) {
      final eok = amt ~/ 100000000;
      final man = (amt % 100000000) ~/ 10000;
      if (man > 0) return '$eok억 $man만원';
      return '$eok억원';
    } else if (amt >= 10000) {
      final man = amt ~/ 10000;
      return '$man만원';
    }
    return '${ProjectDateUtils.formatAmount(amount)}원';
  }

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    color: AppColors.secondary, size: 16),
                const SizedBox(width: 8),
                Text(
                  date != null
                      ? ProjectDateUtils.formatDate(date)
                      : '날짜 선택',
                  style: TextStyle(
                    color: date != null
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector(ProjectInfo info, ProjectProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('기간 표시 방식',
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: PeriodType.values.map((type) {
            final isSelected = info.periodType == type;
            return Expanded(
              child: GestureDetector(
                onTap: () =>
                    provider.updateProjectInfo(info.copyWith(periodType: type)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border),
                  ),
                  child: Center(
                    child: Text(
                      type.label,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildProjectSummary(ProjectInfo info) {
    final days =
        info.endDate!.difference(info.startDate!).inDays + 1;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('전체 기간', '$days일'),
          _summaryItem(
              '착공', ProjectDateUtils.formatDate(info.startDate!)),
          _summaryItem(
              '준공', ProjectDateUtils.formatDate(info.endDate!)),
          if (info.totalAmount > 0)
            _summaryItem('공사금액',
                '${(info.totalAmount / 100000000).toStringAsFixed(1)}억'),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}
