import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project_model.dart';
import '../utils/date_utils.dart';

class ProjectProvider extends ChangeNotifier {
  static const String _projectKey = 'project_data';
  static const String _processesKey = 'processes_data';
  static const String _templatesKey = 'templates_data';
  static const String _savedProjectsKey = 'saved_projects_data';

  ProjectInfo _projectInfo = ProjectInfo(
    projectName: '',
    startDate: DateTime.now(),
    endDate: DateTime.now().add(const Duration(days: 90)),
    totalAmount: 0,
    periodType: PeriodType.monthly,
  );

  List<ProcessItem> _processes = [];
  List<ProgressTemplate> _templates = [];
  List<PeriodColumn> _periods = [];
  List<SavedProject> _savedProjects = [];
  bool _showSCurve = false;

  final _uuid = const Uuid();

  ProjectInfo get projectInfo => _projectInfo;
  List<ProcessItem> get processes => List.unmodifiable(_processes);
  List<ProgressTemplate> get templates => List.unmodifiable(_templates);
  List<PeriodColumn> get periods => _periods;
  List<SavedProject> get savedProjects => List.unmodifiable(_savedProjects);
  bool get showSCurve => _showSCurve;

  double get totalProcessAmount =>
      _processes.fold(0.0, (sum, p) => sum + p.amount);

  double get amountDiff => totalProcessAmount - _projectInfo.totalAmount;

  bool get isAmountMatching =>
      _projectInfo.totalAmount > 0 &&
      (totalProcessAmount - _projectInfo.totalAmount).abs() < 1;

  /// 기간별 기성률 테이블: [processIndex][periodIndex] = %
  List<List<double>> get periodRates {
    if (_periods.isEmpty || _processes.isEmpty) return [];
    final result = <List<double>>[];
    for (final process in _processes) {
      final rates = process.distributionType == DistributionType.manual
          ? ProjectDateUtils.calcManualDistribution(
              process, _periods, _projectInfo.totalAmount)
          : ProjectDateUtils.calcEqualDistribution(
              process, _periods, _projectInfo.totalAmount);
      result.add(rates);
    }
    return result;
  }

  /// 기간별 합계 기성률 (모든 공정 합)
  List<double> get periodTotals {
    final rates = periodRates;
    if (rates.isEmpty || _periods.isEmpty) return List.filled(_periods.length, 0.0);
    final totals = List<double>.filled(_periods.length, 0.0);
    for (final row in rates) {
      for (int i = 0; i < row.length && i < totals.length; i++) {
        totals[i] += row[i];
      }
    }
    return totals;
  }

  /// 누계 기성률
  List<double> get cumulativeRates {
    final totals = periodTotals;
    final result = <double>[];
    double cumulative = 0;
    for (final t in totals) {
      cumulative += t;
      result.add(cumulative);
    }
    return result;
  }

  ProjectProvider() {
    _loadData();
  }

  void updateProjectInfo(ProjectInfo info) {
    _projectInfo = info;
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  void _regeneratePeriods() {
    if (_projectInfo.startDate != null && _projectInfo.endDate != null) {
      _periods = ProjectDateUtils.generatePeriods(
        _projectInfo.startDate!,
        _projectInfo.endDate!,
        _projectInfo.periodType,
      );
    } else {
      _periods = [];
    }
  }

  void addProcess() {
    final start = _projectInfo.startDate ?? DateTime.now();
    final end = _projectInfo.endDate ?? DateTime.now().add(const Duration(days: 30));
    final newProcess = ProcessItem(
      id: _uuid.v4(),
      name: '공정 ${_processes.length + 1}',
      startDate: start,
      endDate: end,
      amount: 0,
      order: _processes.length,
    );
    _processes.add(newProcess);
    _saveData();
    notifyListeners();
  }

  void updateProcess(String id, ProcessItem updated) {
    final idx = _processes.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _processes[idx] = updated;
      _saveData();
      notifyListeners();
    }
  }

  void deleteProcess(String id) {
    _processes.removeWhere((p) => p.id == id);
    _reorderProcesses();
    _saveData();
    notifyListeners();
  }

  void reorderProcesses(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) newIndex -= 1;
    final item = _processes.removeAt(oldIndex);
    _processes.insert(newIndex, item);
    _reorderProcesses();
    _saveData();
    notifyListeners();
  }

  void _reorderProcesses() {
    for (int i = 0; i < _processes.length; i++) {
      _processes[i] = _processes[i].copyWith(order: i);
    }
  }

  void toggleSCurve() {
    _showSCurve = !_showSCurve;
    notifyListeners();
  }

  // 템플릿 저장
  void saveTemplate(String name, String description) {
    // 공정 날짜를 상대적 오프셋으로 저장
    final templateProcesses = _processes.map((p) {
      return p.copyWith(
        startDate: p.startDate,
        endDate: p.endDate,
      );
    }).toList();

    final template = ProgressTemplate(
      id: _uuid.v4(),
      name: name,
      description: description,
      processes: templateProcesses,
      periodType: _projectInfo.periodType,
    );
    _templates.add(template);
    _saveTemplates();
    notifyListeners();
  }

  void deleteTemplate(String id) {
    _templates.removeWhere((t) => t.id == id);
    _saveTemplates();
    notifyListeners();
  }

  void loadTemplate(ProgressTemplate template) {
    _processes = template.processes.map((p) => p.copyWith(id: _uuid.v4())).toList();
    _projectInfo = _projectInfo.copyWith(periodType: template.periodType);
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  // 전기공사 기본 템플릿
  void loadDefaultElectricalTemplate() {
    final start = _projectInfo.startDate ?? DateTime.now();
    final totalDays = _projectInfo.endDate != null
        ? _projectInfo.endDate!.difference(start).inDays
        : 90;

    _processes = [
      ProcessItem(
        id: _uuid.v4(), name: '가설공사', order: 0,
        startDate: start,
        endDate: start.add(Duration(days: (totalDays * 0.1).round())),
        amount: (_projectInfo.totalAmount * 0.05).roundToDouble(),
      ),
      ProcessItem(
        id: _uuid.v4(), name: '배관공사', order: 1,
        startDate: start.add(Duration(days: (totalDays * 0.05).round())),
        endDate: start.add(Duration(days: (totalDays * 0.4).round())),
        amount: (_projectInfo.totalAmount * 0.20).roundToDouble(),
      ),
      ProcessItem(
        id: _uuid.v4(), name: '배선공사', order: 2,
        startDate: start.add(Duration(days: (totalDays * 0.35).round())),
        endDate: start.add(Duration(days: (totalDays * 0.70).round())),
        amount: (_projectInfo.totalAmount * 0.30).roundToDouble(),
      ),
      ProcessItem(
        id: _uuid.v4(), name: '장비설치', order: 3,
        startDate: start.add(Duration(days: (totalDays * 0.60).round())),
        endDate: start.add(Duration(days: (totalDays * 0.85).round())),
        amount: (_projectInfo.totalAmount * 0.30).roundToDouble(),
      ),
      ProcessItem(
        id: _uuid.v4(), name: '시험 및 시운전', order: 4,
        startDate: start.add(Duration(days: (totalDays * 0.80).round())),
        endDate: start.add(Duration(days: (totalDays * 0.95).round())),
        amount: (_projectInfo.totalAmount * 0.10).roundToDouble(),
      ),
      ProcessItem(
        id: _uuid.v4(), name: '준공정리', order: 5,
        startDate: start.add(Duration(days: (totalDays * 0.93).round())),
        endDate: _projectInfo.endDate ?? start.add(Duration(days: totalDays)),
        amount: (_projectInfo.totalAmount * 0.05).roundToDouble(),
      ),
    ];
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  void loadDefaultTelecomTemplate() {
    final start = _projectInfo.startDate ?? DateTime.now();
    final totalDays = _projectInfo.endDate != null
        ? _projectInfo.endDate!.difference(start).inDays
        : 90;

    _processes = [
      ProcessItem(id: _uuid.v4(), name: '가설공사', order: 0,
        startDate: start,
        endDate: start.add(Duration(days: (totalDays * 0.08).round())),
        amount: (_projectInfo.totalAmount * 0.04).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '트레이·레이스웨이 공사', order: 1,
        startDate: start.add(Duration(days: (totalDays * 0.06).round())),
        endDate: start.add(Duration(days: (totalDays * 0.35).round())),
        amount: (_projectInfo.totalAmount * 0.18).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '케이블 포설', order: 2,
        startDate: start.add(Duration(days: (totalDays * 0.30).round())),
        endDate: start.add(Duration(days: (totalDays * 0.65).round())),
        amount: (_projectInfo.totalAmount * 0.28).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '단말장치 설치', order: 3,
        startDate: start.add(Duration(days: (totalDays * 0.55).round())),
        endDate: start.add(Duration(days: (totalDays * 0.82).round())),
        amount: (_projectInfo.totalAmount * 0.30).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '시험 및 조정', order: 4,
        startDate: start.add(Duration(days: (totalDays * 0.78).round())),
        endDate: start.add(Duration(days: (totalDays * 0.94).round())),
        amount: (_projectInfo.totalAmount * 0.14).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '준공정리', order: 5,
        startDate: start.add(Duration(days: (totalDays * 0.92).round())),
        endDate: _projectInfo.endDate ?? start.add(Duration(days: totalDays)),
        amount: (_projectInfo.totalAmount * 0.06).roundToDouble()),
    ];
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  void loadDefaultCivilTemplate() {
    final start = _projectInfo.startDate ?? DateTime.now();
    final totalDays = _projectInfo.endDate != null
        ? _projectInfo.endDate!.difference(start).inDays
        : 180;

    _processes = [
      ProcessItem(id: _uuid.v4(), name: '가설공사', order: 0,
        startDate: start,
        endDate: start.add(Duration(days: (totalDays * 0.06).round())),
        amount: (_projectInfo.totalAmount * 0.03).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '토공사', order: 1,
        startDate: start.add(Duration(days: (totalDays * 0.04).round())),
        endDate: start.add(Duration(days: (totalDays * 0.30).round())),
        amount: (_projectInfo.totalAmount * 0.20).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '기초공사', order: 2,
        startDate: start.add(Duration(days: (totalDays * 0.25).round())),
        endDate: start.add(Duration(days: (totalDays * 0.50).round())),
        amount: (_projectInfo.totalAmount * 0.25).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '구조물 공사', order: 3,
        startDate: start.add(Duration(days: (totalDays * 0.45).round())),
        endDate: start.add(Duration(days: (totalDays * 0.80).round())),
        amount: (_projectInfo.totalAmount * 0.35).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '포장공사', order: 4,
        startDate: start.add(Duration(days: (totalDays * 0.75).round())),
        endDate: start.add(Duration(days: (totalDays * 0.93).round())),
        amount: (_projectInfo.totalAmount * 0.12).roundToDouble()),
      ProcessItem(id: _uuid.v4(), name: '준공정리', order: 5,
        startDate: start.add(Duration(days: (totalDays * 0.91).round())),
        endDate: _projectInfo.endDate ?? start.add(Duration(days: totalDays)),
        amount: (_projectInfo.totalAmount * 0.05).roundToDouble()),
    ];
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  // ─── 다중 공사 관리 ────────────────────────────────────────────────

  /// 현재 작업 중인 공사를 목록에 저장
  Future<void> saveCurrentProject() async {
    final name = _projectInfo.projectName.isNotEmpty
        ? _projectInfo.projectName
        : '공사 ${_savedProjects.length + 1}';

    // 같은 이름의 기존 프로젝트 업데이트 or 새로 추가
    final existing = _savedProjects.indexWhere((p) => p.name == name);
    final saved = SavedProject(
      id: existing >= 0 ? _savedProjects[existing].id : _uuid.v4(),
      name: name,
      savedAt: DateTime.now(),
      projectInfo: _projectInfo,
      processes: List.from(_processes),
    );

    if (existing >= 0) {
      _savedProjects[existing] = saved;
    } else {
      _savedProjects.add(saved);
    }
    await _saveSavedProjects();
    notifyListeners();
  }

  /// 새 이름으로 현재 공사 저장
  Future<void> saveProjectAs(String name) async {
    final saved = SavedProject(
      id: _uuid.v4(),
      name: name,
      savedAt: DateTime.now(),
      projectInfo: _projectInfo,
      processes: List.from(_processes),
    );
    _savedProjects.add(saved);
    await _saveSavedProjects();
    notifyListeners();
  }

  /// 저장된 공사 불러오기
  void loadSavedProject(SavedProject project) {
    _projectInfo = project.projectInfo;
    _processes = project.processes.map((p) => p.copyWith()).toList();
    _processes.sort((a, b) => a.order.compareTo(b.order));
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  /// 저장된 공사 삭제
  Future<void> deleteSavedProject(String id) async {
    _savedProjects.removeWhere((p) => p.id == id);
    await _saveSavedProjects();
    notifyListeners();
  }

  /// 새 공사로 초기화 (빈 상태)
  void createNewProject() {
    _projectInfo = ProjectInfo(
      projectName: '',
      startDate: DateTime.now(),
      endDate: DateTime.now().add(const Duration(days: 90)),
      totalAmount: 0,
      periodType: PeriodType.monthly,
    );
    _processes.clear();
    _regeneratePeriods();
    _saveData();
    notifyListeners();
  }

  // ─── 저장/로드 ────────────────────────────────────────────────────

  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_projectKey, jsonEncode(_projectInfo.toJson()));
      await prefs.setString(
          _processesKey, jsonEncode(_processes.map((p) => p.toJson()).toList()));
    } catch (e) {
      debugPrint('Save error: $e');
    }
  }

  Future<void> _saveTemplates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _templatesKey, jsonEncode(_templates.map((t) => t.toJson()).toList()));
    } catch (e) {
      debugPrint('Template save error: $e');
    }
  }

  Future<void> _saveSavedProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _savedProjectsKey,
          jsonEncode(_savedProjects.map((p) => p.toJson()).toList()));
    } catch (e) {
      debugPrint('SavedProjects save error: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final projectStr = prefs.getString(_projectKey);
      if (projectStr != null) {
        _projectInfo = ProjectInfo.fromJson(
            jsonDecode(projectStr) as Map<String, dynamic>);
      }
      final processesStr = prefs.getString(_processesKey);
      if (processesStr != null) {
        final list = jsonDecode(processesStr) as List<dynamic>;
        _processes = list
            .map((p) => ProcessItem.fromJson(p as Map<String, dynamic>))
            .toList();
        _processes.sort((a, b) => a.order.compareTo(b.order));
      }
      final templatesStr = prefs.getString(_templatesKey);
      if (templatesStr != null) {
        final list = jsonDecode(templatesStr) as List<dynamic>;
        _templates = list
            .map((t) => ProgressTemplate.fromJson(t as Map<String, dynamic>))
            .toList();
      }
      final savedProjectsStr = prefs.getString(_savedProjectsKey);
      if (savedProjectsStr != null) {
        final list = jsonDecode(savedProjectsStr) as List<dynamic>;
        _savedProjects = list
            .map((p) => SavedProject.fromJson(p as Map<String, dynamic>))
            .toList();
        // 최신순 정렬
        _savedProjects.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      }
      _regeneratePeriods();
      notifyListeners();
    } catch (e) {
      debugPrint('Load error: $e');
    }
  }

  void clearAll() {
    _processes.clear();
    notifyListeners();
    _saveData();
  }
}
