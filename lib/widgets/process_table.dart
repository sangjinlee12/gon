import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../utils/date_utils.dart';
import 'gradient_card.dart';

class ProcessTable extends StatelessWidget {
  const ProcessTable({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final processes = provider.processes;
        final info = provider.projectInfo;
        final totalAmt = provider.totalProcessAmount;
        final diff = provider.amountDiff;
        final isMatch = provider.isAmountMatching;

        return GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                title: '공정 입력',
                subtitle: '공정별 정보를 입력하고 순서를 드래그로 조정하세요',
                icon: Icons.list_alt,
                trailing: Row(
                  children: [
                    GradientButton(
                      label: '공정 추가',
                      icon: Icons.add,
                      onPressed: () {
                        if (info.startDate == null || info.endDate == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('먼저 착공일과 준공일을 입력해주세요.'),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                          return;
                        }
                        provider.addProcess();
                      },
                    ),
                    const SizedBox(width: 8),
                    _TemplateMenu(provider: provider, info: info),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 합계 상태 표시
              _buildSummaryBar(info, totalAmt, diff, isMatch),
              const SizedBox(height: 16),
              if (processes.isEmpty)
                _buildEmptyState(context, provider, info)
              else
                _buildDraggableList(context, provider, processes, info),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryBar(
      ProjectInfo info, double totalAmt, double diff, bool isMatch) {
    final hasTotal = info.totalAmount > 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasTotal
            ? (isMatch
                ? AppColors.success.withValues(alpha: 0.1)
                : AppColors.warning.withValues(alpha: 0.1))
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasTotal
              ? (isMatch
                  ? AppColors.success.withValues(alpha: 0.4)
                  : AppColors.warning.withValues(alpha: 0.4))
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasTotal ? (isMatch ? Icons.check_circle : Icons.warning) : Icons.info,
            color: hasTotal
                ? (isMatch ? AppColors.success : AppColors.warning)
                : AppColors.textSecondary,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '공정 합계: ${ProjectDateUtils.formatCurrency(totalAmt)}',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    ),
                    if (hasTotal) ...[
                      const SizedBox(width: 12),
                      Text(
                        '총 공사금액: ${ProjectDateUtils.formatCurrency(info.totalAmount)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ],
                ),
                if (hasTotal && !isMatch)
                  Text(
                    '차이: ${ProjectDateUtils.formatCurrency(diff.abs())} ${diff > 0 ? "초과" : "부족"}',
                    style: const TextStyle(color: AppColors.warning, fontSize: 11),
                  ),
              ],
            ),
          ),
          if (hasTotal)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isMatch
                    ? AppColors.success.withValues(alpha: 0.2)
                    : AppColors.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isMatch ? '✓ 금액 일치' : '⚠ 금액 불일치',
                style: TextStyle(
                  color: isMatch ? AppColors.success : AppColors.warning,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ProjectProvider provider, ProjectInfo info) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(Icons.construction, size: 48, color: AppColors.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            const Text('공정이 없습니다',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 8),
            const Text('공정 추가 버튼을 누르거나 템플릿을 불러오세요',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildDraggableList(BuildContext context, ProjectProvider provider,
      List<ProcessItem> processes, ProjectInfo info) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: processes.length,
      onReorder: provider.reorderProcesses,
      proxyDecorator: (child, index, animation) {
        return Material(
          color: Colors.transparent,
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final process = processes[index];
        return _ProcessRow(
          key: ValueKey(process.id),
          process: process,
          index: index,
          totalAmount: info.totalAmount,
          projectStart: info.startDate,
          projectEnd: info.endDate,
          onUpdate: (updated) => provider.updateProcess(process.id, updated),
          onDelete: () => provider.deleteProcess(process.id),
        );
      },
    );
  }
}

class _TemplateMenu extends StatelessWidget {
  final ProjectProvider provider;
  final ProjectInfo info;

  const _TemplateMenu({required this.provider, required this.info});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open, color: AppColors.secondary, size: 16),
            SizedBox(width: 6),
            Text('템플릿', style: TextStyle(color: AppColors.secondary, fontSize: 13)),
            Icon(Icons.arrow_drop_down, color: AppColors.secondary, size: 18),
          ],
        ),
      ),
      onSelected: (value) {
        if (value == 'electrical') {
          provider.loadDefaultElectricalTemplate();
        } else if (value == 'telecom') {
          provider.loadDefaultTelecomTemplate();
        } else if (value == 'civil') {
          provider.loadDefaultCivilTemplate();
        } else if (value == 'save') {
          _showSaveDialog(context);
        } else if (value.startsWith('load_')) {
          final id = value.substring(5);
          final t = provider.templates.firstWhere((t) => t.id == id);
          provider.loadTemplate(t);
        } else if (value.startsWith('del_')) {
          final id = value.substring(4);
          provider.deleteTemplate(id);
        }
      },
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[
          const PopupMenuItem(
            value: 'electrical',
            child: Row(children: [
              Icon(Icons.electric_bolt, color: AppColors.warning, size: 16),
              SizedBox(width: 8),
              Text('전기공사 템플릿', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
            ]),
          ),
          const PopupMenuItem(
            value: 'telecom',
            child: Row(children: [
              Icon(Icons.wifi, color: AppColors.secondary, size: 16),
              SizedBox(width: 8),
              Text('정보통신공사 템플릿', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
            ]),
          ),
          const PopupMenuItem(
            value: 'civil',
            child: Row(children: [
              Icon(Icons.terrain, color: AppColors.success, size: 16),
              SizedBox(width: 8),
              Text('토목공사 템플릿', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
            ]),
          ),
        ];

        if (provider.processes.isNotEmpty) {
          items.add(const PopupMenuDivider());
          items.add(const PopupMenuItem(
            value: 'save',
            child: Row(children: [
              Icon(Icons.save, color: AppColors.primary, size: 16),
              SizedBox(width: 8),
              Text('현재 공정 저장', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
            ]),
          ));
        }

        if (provider.templates.isNotEmpty) {
          items.add(const PopupMenuDivider());
          items.add(const PopupMenuItem(
            enabled: false,
            value: '',
            child: Text('저장된 템플릿', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ));
          for (final t in provider.templates) {
            items.add(PopupMenuItem(
              value: 'load_${t.id}',
              child: Row(children: [
                const Icon(Icons.restore, color: AppColors.primary, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(t.name, style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    provider.deleteTemplate(t.id);
                  },
                  child: const Icon(Icons.close, color: AppColors.error, size: 14),
                ),
              ]),
            ));
          }
        }
        return items;
      },
    );
  }

  void _showSaveDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('템플릿 저장', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: nameCtrl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            labelText: '템플릿 이름',
            labelStyle: const TextStyle(color: AppColors.textSecondary),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
            filled: true,
            fillColor: AppColors.surfaceLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) {
                provider.saveTemplate(nameCtrl.text, '');
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('템플릿이 저장되었습니다.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('저장', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ProcessRow extends StatefulWidget {
  final ProcessItem process;
  final int index;
  final double totalAmount;
  final DateTime? projectStart;
  final DateTime? projectEnd;
  final void Function(ProcessItem) onUpdate;
  final VoidCallback onDelete;

  const _ProcessRow({
    super.key,
    required this.process,
    required this.index,
    required this.totalAmount,
    this.projectStart,
    this.projectEnd,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<_ProcessRow> createState() => _ProcessRowState();
}

class _ProcessRowState extends State<_ProcessRow> {
  late TextEditingController _nameCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _remarkCtrl;
  final FocusNode _amountFocus = FocusNode();
  bool _expanded = false;
  bool _amountFocused = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.process.name);
    _amountCtrl = TextEditingController(
        text: widget.process.amount > 0
            ? ProjectDateUtils.formatAmount(widget.process.amount)
            : '');
    _remarkCtrl = TextEditingController(text: widget.process.remark);

    _amountFocus.addListener(() {
      if (_amountFocus.hasFocus) {
        setState(() => _amountFocused = true);
        // 포커스 시 콤마 제거
        final raw = _amountCtrl.text.replaceAll(',', '');
        _amountCtrl.text = raw;
        _amountCtrl.selection =
            TextSelection.collapsed(offset: _amountCtrl.text.length);
      } else {
        setState(() => _amountFocused = false);
        _commitAmount();
      }
    });
  }

  @override
  void didUpdateWidget(_ProcessRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 외부에서 업데이트됐을 때 이름, 비고 동기화 (금액은 포커스 중이면 건드리지 않음)
    if (oldWidget.process.name != widget.process.name && !_nameCtrl.selection.isValid) {
      _nameCtrl.text = widget.process.name;
    }
    if (!_amountFocus.hasFocus) {
      final formatted = widget.process.amount > 0
          ? ProjectDateUtils.formatAmount(widget.process.amount)
          : '';
      if (_amountCtrl.text != formatted) {
        _amountCtrl.text = formatted;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _remarkCtrl.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _commitAmount() {
    final raw = _amountCtrl.text.replaceAll(',', '').trim();
    final amount = double.tryParse(raw) ?? 0;
    if (amount > 0) {
      _amountCtrl.text = ProjectDateUtils.formatAmount(amount);
    } else {
      _amountCtrl.text = '';
    }
    _update(amount: amount);
  }

  void _update({String? name, double? amount, String? remark,
      DateTime? start, DateTime? end, DistributionType? distType}) {
    widget.onUpdate(widget.process.copyWith(
      name: name ?? _nameCtrl.text,
      amount: amount,
      remark: remark ?? _remarkCtrl.text,
      startDate: start,
      endDate: end,
      distributionType: distType,
    ));
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? widget.process.startDate : widget.process.endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: widget.projectStart ?? DateTime(2000),
      lastDate: widget.projectEnd ?? DateTime(2100),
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
      if (!isStart && picked.isBefore(widget.process.startDate)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('종료일이 시작일보다 빠를 수 없습니다.'),
                backgroundColor: AppColors.error),
          );
        }
        return;
      }
      if (isStart) {
        _update(start: picked);
      } else {
        // 공사 기간 초과 체크
        if (widget.projectEnd != null && picked.isAfter(widget.projectEnd!)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('공정 종료일이 준공일을 초과할 수 없습니다.'),
                  backgroundColor: AppColors.warning),
            );
          }
        }
        _update(end: picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getProcessColor(widget.index);
    final ratio = widget.totalAmount > 0
        ? widget.process.ratio(widget.totalAmount)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _amountFocused
            ? AppColors.surfaceLight.withValues(alpha: 0.95)
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _amountFocused ? color : color.withValues(alpha: 0.4),
          width: _amountFocused ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          // ── 메인 행 (항상 표시) ──────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 드래그 핸들
                ReorderableDragStartListener(
                  index: widget.index,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.drag_indicator,
                        color: AppColors.textSecondary.withValues(alpha: 0.5), size: 16),
                  ),
                ),
                // 색상 인디케이터 + 번호
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${widget.index + 1}',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // ── 공정명 ──
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _nameCtrl,
                    style: const TextStyle(
                        color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
                    onChanged: (_) => _update(),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: color, width: 1.5),
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      hintText: '공정명',
                      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // ── 금액 직접 입력 (항상 보임) ──
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _amountCtrl,
                    focusNode: _amountFocus,
                    keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,]'))],
                    style: TextStyle(
                      color: _amountFocused ? color : AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: (v) {
                      final raw = v.replaceAll(',', '').trim();
                      final amount = double.tryParse(raw) ?? 0;
                      _update(amount: amount);
                    },
                    onSubmitted: (_) => _commitAmount(),
                    onEditingComplete: _commitAmount,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: color, width: 1.5),
                      ),
                      filled: true,
                      fillColor: _amountFocused
                          ? color.withValues(alpha: 0.08)
                          : AppColors.surface,
                      hintText: '금액 입력',
                      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      suffixText: '원',
                      suffixStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // ── 비율 배지 ──
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ProjectDateUtils.formatPercent(ratio),
                        style: TextStyle(
                            color: color, fontSize: 12, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        '${widget.process.durationDays}일',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // ── 날짜 컬럼 ──
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _smallDateBtn(true),
                    const SizedBox(height: 2),
                    _smallDateBtn(false),
                  ],
                ),
                const SizedBox(width: 4),
                // ── 확장 / 삭제 ──
                InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onDelete,
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline, color: AppColors.error, size: 16),
                  ),
                ),
              ],
            ),
          ),
          // ── 금액 진행바 (총 금액 있을 때) ──
          if (widget.totalAmount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (ratio / 100).clamp(0.0, 1.0),
                        backgroundColor: AppColors.border,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ProjectDateUtils.formatCurrency(widget.process.amount),
                    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          // ── 확장 영역 ──────────────────────────────────
          if (_expanded)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.border.withValues(alpha: 0.4)),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _expandedDateField('시작일', widget.process.startDate, true),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _expandedDateField('종료일', widget.process.endDate, false),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _expandedTextField('비고', _remarkCtrl,
                            onChanged: (v) => _update(remark: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // 배분 방식
                  Row(
                    children: [
                      const Text('기성 배분:',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      const SizedBox(width: 8),
                      ...DistributionType.values.map((dt) {
                        final sel = widget.process.distributionType == dt;
                        return GestureDetector(
                          onTap: () => _update(distType: dt),
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary.withValues(alpha: 0.2) : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: sel ? AppColors.primary : AppColors.border),
                            ),
                            child: Text(
                              dt == DistributionType.equal ? '균등 배분' : '수동 배분',
                              style: TextStyle(
                                  color: sel ? AppColors.primary : AppColors.textSecondary,
                                  fontSize: 11),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _smallDateBtn(bool isStart) {
    return GestureDetector(
      onTap: () => _pickDate(isStart),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isStart ? Icons.play_arrow : Icons.stop,
                size: 10, color: AppColors.textSecondary),
            const SizedBox(width: 2),
            Text(
              ProjectDateUtils.formatDate(
                  isStart ? widget.process.startDate : widget.process.endDate),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _expandedDateField(String label, DateTime date, bool isStart) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => _pickDate(isStart),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 13, color: AppColors.secondary),
                const SizedBox(width: 6),
                Text(ProjectDateUtils.formatDate(date),
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _expandedTextField(
    String label,
    TextEditingController ctrl, {
    FocusNode? focusNode,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    void Function(String)? onChanged,
    VoidCallback? onTap,
    VoidCallback? onSubmit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          focusNode: focusNode,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
          onChanged: onChanged,
          onTap: onTap,
          onEditingComplete: onSubmit,
          onSubmitted: (_) => onSubmit?.call(),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            isDense: true,
          ),
        ),
      ],
    );
  }
}
