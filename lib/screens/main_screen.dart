import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../widgets/gradient_card.dart';
import '../widgets/project_info_panel.dart';
import '../widgets/process_table.dart';
import '../widgets/gantt_chart.dart';
import '../widgets/progress_chart.dart';
import '../widgets/export_panel.dart';
import '../utils/date_utils.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedTab = 0;
  final _scrollController = ScrollController();
  bool _showProjectList = false;

  final List<_TabItem> _tabs = const [
    _TabItem(icon: Icons.dashboard, label: '대시보드'),
    _TabItem(icon: Icons.settings, label: '기본정보'),
    _TabItem(icon: Icons.list_alt, label: '공정입력'),
    _TabItem(icon: Icons.bar_chart, label: '공정표'),
    _TabItem(icon: Icons.trending_up, label: '진도율'),
    _TabItem(icon: Icons.download, label: '내보내기'),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background, // 연회색 배경
      body: Row(
        children: [
          // 사이드바
          _buildSidebar(),
          // 공사 목록 패널 (슬라이드)
          if (_showProjectList) _buildProjectListPanel(),
          // 메인 컨텐츠
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(24),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 216,
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          // ── 로고 영역 ─────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.construction,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Build Scheduler',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3)),
                    Text('보할식 공정표',
                        style: TextStyle(
                            color: Color(0xFF94A3B8), fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // ── 공사 목록 버튼 ────────────────────────
          Consumer<ProjectProvider>(
            builder: (context, provider, _) {
              final active = _showProjectList;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: InkWell(
                  onTap: () =>
                      setState(() => _showProjectList = !_showProjectList),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active
                            ? AppColors.primary.withValues(alpha: 0.5)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.folder_open,
                            color: active
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF94A3B8),
                            size: 16),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '공사 목록',
                            style: TextStyle(
                              color: active
                                  ? const Color(0xFFBFDBFE)
                                  : const Color(0xFFCBD5E1),
                              fontSize: 13,
                              fontWeight: active
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (provider.savedProjects.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${provider.savedProjects.length}',
                              style: const TextStyle(
                                  color: Color(0xFFBFDBFE),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          // ── 탭 구분선 ─────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Divider(
                color: Colors.white.withValues(alpha: 0.08), height: 1),
          ),
          const SizedBox(height: 6),
          // ── 탭 메뉴 ───────────────────────────────
          Expanded(
            child: ListView.builder(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              itemCount: _tabs.length,
              itemBuilder: (context, index) {
                final tab = _tabs[index];
                final isSelected = _selectedTab == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.22)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 3,
                          height: 22,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          tab.icon,
                          color: isSelected
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFF64748B),
                          size: 17,
                        ),
                      ],
                    ),
                    title: Text(
                      tab.label,
                      style: TextStyle(
                        color: isSelected
                            ? const Color(0xFFBFDBFE)
                            : const Color(0xFF94A3B8),
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    onTap: () => setState(() => _selectedTab = index),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 6),
                  ),
                );
              },
            ),
          ),
          // ── 버전 ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text('v1.1.0',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.2),
                    fontSize: 11)),
          ),
        ],
      ),
    );
  }

  // ─── 공사 목록 패널 ─────────────────────────────────────────────
  Widget _buildProjectListPanel() {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        return Container(
          width: 272,
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              right: BorderSide(color: AppColors.border),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(2, 0),
              ),
            ],
          ),
          child: Column(
            children: [
              // 헤더
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.folder_open, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '공사 목록',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 16),
                      onPressed: () => setState(() => _showProjectList = false),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              // 현재 공사 정보 + 저장 버튼
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_note, color: AppColors.secondary, size: 16),
                        const SizedBox(width: 6),
                        const Text('현재 작업 중인 공사',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        const Spacer(),
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      provider.projectInfo.projectName.isNotEmpty
                          ? provider.projectInfo.projectName
                          : '(이름 없음)',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _projectActionBtn(
                            icon: Icons.save,
                            label: '저장',
                            color: AppColors.primary,
                            onTap: () async {
                              await provider.saveCurrentProject();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('현재 공사가 저장되었습니다.'),
                                    backgroundColor: AppColors.success,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _projectActionBtn(
                            icon: Icons.save_as,
                            label: '다른 이름',
                            color: AppColors.secondary,
                            onTap: () => _showSaveAsDialog(context, provider),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _projectActionBtn(
                            icon: Icons.add_box_outlined,
                            label: '새 공사',
                            color: AppColors.warning,
                            onTap: () => _showNewProjectDialog(context, provider),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // 구분선
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('저장된 공사',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
              ),
              // 저장된 공사 목록
              Expanded(
                child: provider.savedProjects.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.folder_open,
                                size: 40,
                                color: AppColors.textSecondary.withValues(alpha: 0.4)),
                            const SizedBox(height: 8),
                            const Text('저장된 공사가 없습니다',
                                style: TextStyle(
                                    color: AppColors.textSecondary, fontSize: 12)),
                            const SizedBox(height: 4),
                            const Text('현재 공사를 저장해보세요',
                                style: TextStyle(
                                    color: AppColors.textSecondary, fontSize: 11)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        itemCount: provider.savedProjects.length,
                        itemBuilder: (context, index) {
                          final sp = provider.savedProjects[index];
                          return _buildSavedProjectCard(context, provider, sp);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _projectActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedProjectCard(
      BuildContext context, ProjectProvider provider, SavedProject sp) {
    final isCurrentProject =
        sp.projectInfo.projectName == provider.projectInfo.projectName;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCurrentProject
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCurrentProject ? AppColors.primary.withValues(alpha: 0.5) : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: () {
          _showLoadProjectConfirm(context, provider, sp);
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.construction,
                        color: AppColors.primary, size: 14),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sp.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isCurrentProject)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('현재',
                          style: TextStyle(color: AppColors.primary, fontSize: 9)),
                    ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => _showDeleteProjectConfirm(context, provider, sp),
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.delete_outline,
                          color: AppColors.error, size: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.monetization_on,
                      size: 10, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    ProjectDateUtils.formatCurrency(sp.projectInfo.totalAmount),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.list_alt,
                      size: 10, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${sp.processes.length}개 공정',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.access_time,
                      size: 10, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${sp.savedAt.year}.${sp.savedAt.month.toString().padLeft(2, '0')}.${sp.savedAt.day.toString().padLeft(2, '0')} ${sp.savedAt.hour.toString().padLeft(2, '0')}:${sp.savedAt.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSaveAsDialog(BuildContext context, ProjectProvider provider) {
    final ctrl = TextEditingController(
      text: provider.projectInfo.projectName.isNotEmpty
          ? '${provider.projectInfo.projectName} (복사)'
          : '새 공사',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('다른 이름으로 저장',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('공사 이름을 입력하세요',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              autofocus: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: '공사명',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                await provider.saveProjectAs(ctrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('\'${ctrl.text.trim()}\' 공사가 저장되었습니다.'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              }
            },
            child: const Text('저장', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showNewProjectDialog(BuildContext context, ProjectProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppColors.warning, size: 22),
            SizedBox(width: 8),
            Text('새 공사 만들기',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
          ],
        ),
        content: const Text(
          '현재 작업 중인 공사를 초기화하고 새 공사를 시작합니다.\n먼저 저장하지 않으면 현재 내용이 사라집니다.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              await provider.saveCurrentProject();
              if (ctx.mounted) Navigator.pop(ctx);
              provider.createNewProject();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('기존 공사를 저장하고 새 공사를 시작합니다.'),
                    backgroundColor: AppColors.secondary,
                  ),
                );
              }
            },
            child: const Text('저장 후 새로 만들기',
                style: TextStyle(color: AppColors.secondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () {
              Navigator.pop(ctx);
              provider.createNewProject();
            },
            child: const Text('저장 없이 새로 만들기',
                style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  void _showLoadProjectConfirm(
      BuildContext context, ProjectProvider provider, SavedProject sp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.folder_open, color: AppColors.secondary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sp.name,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('이 공사를 불러오시겠습니까?',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
            const SizedBox(height: 4),
            const Text('현재 작업 중인 내용이 대체됩니다.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 12),
            _infoRow(Icons.monetization_on,
                '총 금액: ${ProjectDateUtils.formatCurrency(sp.projectInfo.totalAmount)}'),
            const SizedBox(height: 4),
            _infoRow(Icons.list_alt, '공정 수: ${sp.processes.length}개'),
            if (sp.projectInfo.startDate != null) ...[
              const SizedBox(height: 4),
              _infoRow(Icons.calendar_today,
                  '기간: ${ProjectDateUtils.formatDate(sp.projectInfo.startDate!)} ~ ${sp.projectInfo.endDate != null ? ProjectDateUtils.formatDate(sp.projectInfo.endDate!) : '?'}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
            onPressed: () {
              Navigator.pop(ctx);
              provider.loadSavedProject(sp);
              setState(() => _showProjectList = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('\'${sp.name}\' 공사를 불러왔습니다.'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text('불러오기', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeleteProjectConfirm(
      BuildContext context, ProjectProvider provider, SavedProject sp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: AppColors.error, size: 22),
            SizedBox(width: 8),
            Text('공사 삭제', style: TextStyle(color: AppColors.textPrimary)),
          ],
        ),
        content: Text(
          '\'${sp.name}\' 공사를 삭제하시겠습니까?\n이 작업은 되돌릴 수 없습니다.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await provider.deleteSavedProject(sp.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('삭제', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }

  Widget _buildTopBar() {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final info = provider.projectInfo;
        return Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          color: AppColors.surface,
          child: Row(
            children: [
              // 페이지 제목
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tabs[_selectedTab].label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (info.projectName.isNotEmpty)
                    Text(
                      info.projectName,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                ],
              ),
              const Spacer(),
              // 통계 뱃지
              if (info.totalAmount > 0) ...[
                StatBadge(
                  label: '총 공사금액',
                  value: ProjectDateUtils.formatCurrency(info.totalAmount),
                  color: AppColors.primary,
                  icon: Icons.monetization_on,
                ),
                const SizedBox(width: 8),
              ],
              if (provider.processes.isNotEmpty) ...[
                StatBadge(
                  label: '공정 수',
                  value: '${provider.processes.length}개',
                  color: AppColors.secondary,
                  icon: Icons.list,
                ),
                const SizedBox(width: 8),
              ],
              if (provider.isAmountMatching)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: AppColors.success, size: 13),
                      SizedBox(width: 4),
                      Text('금액 일치',
                          style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    switch (_selectedTab) {
      case 0:
        return _buildDashboard();
      case 1:
        return const ProjectInfoPanel();
      case 2:
        return const ProcessTable();
      case 3:
        return const GanttChart();
      case 4:
        return const ProgressSummaryPanel();
      case 5:
        return const ExportPanel();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDashboard() {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final info = provider.projectInfo;
        final processes = provider.processes;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 헤더 배너 ────────────────────────────────
            GradientCard(
              gradient: AppColors.primaryGradient,
              borderRadius: 12,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '공사공정표 시스템',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          info.projectName.isNotEmpty
                              ? info.projectName
                              : '기본정보 탭에서 공사 정보를 입력하세요',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontSize: 13),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            GradientButton(
                              label: '기본정보 입력',
                              icon: Icons.edit_note,
                              color: Colors.white,
                              onPressed: () =>
                                  setState(() => _selectedTab = 1),
                            ),
                            const SizedBox(width: 8),
                            if (processes.isEmpty)
                              OutlinedButton.icon(
                                onPressed: () =>
                                    setState(() => _selectedTab = 2),
                                icon: const Icon(Icons.folder_open,
                                    size: 14, color: Colors.white),
                                label: const Text('템플릿',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 13)),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.6)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(8)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.construction,
                      size: 72,
                      color: Colors.white.withValues(alpha: 0.15)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // ── 통계 카드 4개 ─────────────────────────────
            Row(
              children: [
                Expanded(
                    child: _statCard('공정 수', '${processes.length}개',
                        Icons.list_alt, AppColors.primary)),
                const SizedBox(width: 14),
                Expanded(
                    child: _statCard(
                        '총 공사금액',
                        info.totalAmount > 0
                            ? '${(info.totalAmount / 100000000).toStringAsFixed(1)}억'
                            : '-',
                        Icons.monetization_on,
                        const Color(0xFF0EA5E9))),
                const SizedBox(width: 14),
                Expanded(
                    child: _statCard(
                        '공사 기간',
                        info.startDate != null && info.endDate != null
                            ? '${info.endDate!.difference(info.startDate!).inDays + 1}일'
                            : '-',
                        Icons.calendar_month,
                        AppColors.warning)),
                const SizedBox(width: 14),
                Expanded(
                    child: _statCard('기간 단위', info.periodType.label,
                        Icons.grid_on, const Color(0xFF8B5CF6))),
              ],
            ),
            const SizedBox(height: 20),
            // ── 빠른 실행 ─────────────────────────────────
            GradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle(title: '빠른 실행', icon: Icons.flash_on),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GradientButton(
                          label: '기본정보',
                          icon: Icons.info_outline,
                          onPressed: () =>
                              setState(() => _selectedTab = 1)),
                      GradientButton(
                          label: '공정 입력',
                          icon: Icons.add_circle_outline,
                          color: const Color(0xFF0EA5E9),
                          onPressed: () =>
                              setState(() => _selectedTab = 2)),
                      GradientButton(
                          label: '공정표',
                          icon: Icons.bar_chart,
                          color: const Color(0xFF8B5CF6),
                          onPressed: () =>
                              setState(() => _selectedTab = 3)),
                      GradientButton(
                          label: 'S-Curve',
                          icon: Icons.show_chart,
                          color: AppColors.warning,
                          onPressed: () =>
                              setState(() => _selectedTab = 4)),
                      GradientButton(
                          label: 'PDF',
                          icon: Icons.picture_as_pdf,
                          color: AppColors.error,
                          onPressed: () =>
                              setState(() => _selectedTab = 5)),
                      GradientButton(
                          label: 'Excel',
                          icon: Icons.table_chart,
                          color: AppColors.success,
                          onPressed: () =>
                              setState(() => _selectedTab = 5)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // ── 공정 현황 (공정율 바 컬러) ─────────────────
            if (processes.isNotEmpty)
              GradientCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle(
                        title: '공정 현황', icon: Icons.pie_chart_outline),
                    const SizedBox(height: 16),
                    ...processes.asMap().entries.map((e) {
                      final color = AppColors.getProcessColor(e.key);
                      final p = e.value;
                      final ratio = info.totalAmount > 0
                          ? p.ratio(info.totalAmount)
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(p.name,
                                      style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500)),
                                ),
                                Text(
                                  '${ratio.toStringAsFixed(2)}%',
                                  style: TextStyle(
                                      color: color,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  ProjectDateUtils.formatCurrency(
                                      p.amount),
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (ratio / 100).clamp(0.0, 1.0),
                                backgroundColor: AppColors.border,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(color),
                                minHeight: 7,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final String label;

  const _TabItem({required this.icon, required this.label});
}
