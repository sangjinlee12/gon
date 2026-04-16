import 'package:flutter/material.dart';

enum PeriodType { weekly, monthly, biweekly }

enum DistributionType { equal, manual }

extension PeriodTypeLabel on PeriodType {
  String get label {
    switch (this) {
      case PeriodType.weekly:
        return '주 단위';
      case PeriodType.monthly:
        return '월 단위';
      case PeriodType.biweekly:
        return '15일 단위';
    }
  }
}

class ProcessItem {
  String id;
  String name;
  DateTime startDate;
  DateTime endDate;
  double amount;
  String remark;
  int order;
  DistributionType distributionType;
  List<double> manualDistribution; // 수동 배분 비율 리스트

  ProcessItem({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.amount,
    this.remark = '',
    required this.order,
    this.distributionType = DistributionType.equal,
    List<double>? manualDistribution,
  }) : manualDistribution = manualDistribution ?? [];

  int get durationDays => endDate.difference(startDate).inDays + 1;

  double ratio(double totalAmount) {
    if (totalAmount <= 0) return 0;
    return (amount / totalAmount) * 100;
  }

  ProcessItem copyWith({
    String? id,
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    double? amount,
    String? remark,
    int? order,
    DistributionType? distributionType,
    List<double>? manualDistribution,
  }) {
    return ProcessItem(
      id: id ?? this.id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      amount: amount ?? this.amount,
      remark: remark ?? this.remark,
      order: order ?? this.order,
      distributionType: distributionType ?? this.distributionType,
      manualDistribution: manualDistribution ?? List.from(this.manualDistribution),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'amount': amount,
      'remark': remark,
      'order': order,
      'distributionType': distributionType.index,
      'manualDistribution': manualDistribution,
    };
  }

  factory ProcessItem.fromJson(Map<String, dynamic> json) {
    return ProcessItem(
      id: json['id'] as String,
      name: json['name'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      amount: (json['amount'] as num).toDouble(),
      remark: json['remark'] as String? ?? '',
      order: json['order'] as int,
      distributionType: DistributionType.values[json['distributionType'] as int? ?? 0],
      manualDistribution: (json['manualDistribution'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
    );
  }
}

class ProjectInfo {
  String projectName;
  DateTime? startDate;
  DateTime? endDate;
  double totalAmount;
  PeriodType periodType;

  ProjectInfo({
    this.projectName = '',
    this.startDate,
    this.endDate,
    this.totalAmount = 0,
    this.periodType = PeriodType.monthly,
  });

  ProjectInfo copyWith({
    String? projectName,
    DateTime? startDate,
    DateTime? endDate,
    double? totalAmount,
    PeriodType? periodType,
  }) {
    return ProjectInfo(
      projectName: projectName ?? this.projectName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalAmount: totalAmount ?? this.totalAmount,
      periodType: periodType ?? this.periodType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'projectName': projectName,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'totalAmount': totalAmount,
      'periodType': periodType.index,
    };
  }

  factory ProjectInfo.fromJson(Map<String, dynamic> json) {
    return ProjectInfo(
      projectName: json['projectName'] as String? ?? '',
      startDate: json['startDate'] != null ? DateTime.parse(json['startDate'] as String) : null,
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate'] as String) : null,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      periodType: PeriodType.values[json['periodType'] as int? ?? 1],
    );
  }
}

class PeriodColumn {
  final String label;
  final DateTime start;
  final DateTime end;
  final int index;

  PeriodColumn({
    required this.label,
    required this.start,
    required this.end,
    required this.index,
  });
}

class ProgressTemplate {
  String id;
  String name;
  String description;
  List<ProcessItem> processes;
  PeriodType periodType;

  ProgressTemplate({
    required this.id,
    required this.name,
    this.description = '',
    required this.processes,
    this.periodType = PeriodType.monthly,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'processes': processes.map((p) => p.toJson()).toList(),
      'periodType': periodType.index,
    };
  }

  factory ProgressTemplate.fromJson(Map<String, dynamic> json) {
    return ProgressTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      processes: (json['processes'] as List<dynamic>)
          .map((p) => ProcessItem.fromJson(p as Map<String, dynamic>))
          .toList(),
      periodType: PeriodType.values[json['periodType'] as int? ?? 1],
    );
  }
}

/// 저장된 공사 프로젝트 (다중 공사 관리)
class SavedProject {
  final String id;
  final String name;
  final DateTime savedAt;
  final ProjectInfo projectInfo;
  final List<ProcessItem> processes;

  SavedProject({
    required this.id,
    required this.name,
    required this.savedAt,
    required this.projectInfo,
    required this.processes,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'savedAt': savedAt.toIso8601String(),
      'projectInfo': projectInfo.toJson(),
      'processes': processes.map((p) => p.toJson()).toList(),
    };
  }

  factory SavedProject.fromJson(Map<String, dynamic> json) {
    return SavedProject(
      id: json['id'] as String,
      name: json['name'] as String,
      savedAt: DateTime.parse(json['savedAt'] as String),
      projectInfo: ProjectInfo.fromJson(json['projectInfo'] as Map<String, dynamic>),
      processes: (json['processes'] as List<dynamic>)
          .map((p) => ProcessItem.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}

// 공정별 색상 팔레트 — 공정율 바 전용 컬러 (선명한 포인트 색상 유지)
class AppColors {
  static const List<Color> processColors = [
    Color(0xFF3B82F6), // 블루
    Color(0xFF10B981), // 에메랄드
    Color(0xFFF59E0B), // 앰버
    Color(0xFFEF4444), // 레드
    Color(0xFF8B5CF6), // 바이올렛
    Color(0xFF06B6D4), // 시안
    Color(0xFFEC4899), // 핑크
    Color(0xFF84CC16), // 라임
    Color(0xFFF97316), // 오렌지
    Color(0xFF6366F1), // 인디고
  ];

  static Color getProcessColor(int index) {
    return processColors[index % processColors.length];
  }

  // ── 라이트 그레이/화이트 테마 ───────────────────────────────────
  static const Color primary       = Color(0xFF2563EB); // 액센트 블루
  static const Color secondary     = Color(0xFF0EA5E9); // 스카이 블루
  static const Color background    = Color(0xFFF4F6F9); // 페이지 배경 (연회색)
  static const Color surface       = Color(0xFFFFFFFF); // 카드/패널 흰색
  static const Color surfaceLight  = Color(0xFFF8FAFC); // 행/인풋 배경
  static const Color cardBg        = Color(0xFFFFFFFF); // 카드 배경
  static const Color sidebarBg     = Color(0xFF1E293B); // 사이드바 (짙은 네이비)
  static const Color sidebarText   = Color(0xFFCBD5E1); // 사이드바 텍스트
  static const Color textPrimary   = Color(0xFF0F172A); // 주요 텍스트 (거의 검정)
  static const Color textSecondary = Color(0xFF64748B); // 보조 텍스트 (회색)
  static const Color textMuted     = Color(0xFFADB5BD); // 힌트/비활성
  static const Color border        = Color(0xFFE2E8F0); // 테두리 (연회색)
  static const Color borderFocus   = Color(0xFF93C5FD); // 포커스 테두리
  static const Color divider       = Color(0xFFF1F5F9); // 구분선
  static const Color success       = Color(0xFF16A34A); // 성공 (초록)
  static const Color warning       = Color(0xFFD97706); // 경고 (앰버)
  static const Color error         = Color(0xFFDC2626); // 에러 (빨강)
  static const Color info          = Color(0xFF0284C7); // 정보 (블루)

  // 그라디언트 — 헤더/배너 등 포인트 용도
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // 카드 그라디언트 → 일반 흰색 (그라디언트 없앰)
  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
