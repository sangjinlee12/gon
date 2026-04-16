import 'dart:typed_data';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:web/web.dart' as web;
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../services/export_service.dart';
import '../utils/date_utils.dart';
import 'gradient_card.dart';

class ExportPanel extends StatefulWidget {
  const ExportPanel({super.key});

  @override
  State<ExportPanel> createState() => _ExportPanelState();
}

class _ExportPanelState extends State<ExportPanel> {
  bool _exportingPdf = false;
  bool _exportingExcel = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, _) {
        final hasData = provider.processes.isNotEmpty &&
            provider.projectInfo.startDate != null;

        return GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                title: '내보내기',
                subtitle: 'PDF 또는 Excel 파일로 공정표를 내보냅니다',
                icon: Icons.download,
              ),
              const SizedBox(height: 20),
              if (!hasData)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber,
                          color: AppColors.warning, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '공사 기본정보와 공정을 먼저 입력해야 내보내기가 가능합니다.',
                          style:
                              TextStyle(color: AppColors.warning, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _buildPreviewSummary(provider),
                const SizedBox(height: 20),
              ],
              Row(
                children: [
                  Expanded(
                    child: _buildExportButton(
                      label: 'PDF 다운로드',
                      icon: Icons.picture_as_pdf,
                      color: const Color(0xFFEF4444),
                      description: 'A4 가로 형식, 한글 지원',
                      isLoading: _exportingPdf,
                      enabled: hasData,
                      onPressed: () => _exportPdf(provider),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildExportButton(
                      label: 'Excel 다운로드',
                      icon: Icons.table_chart,
                      color: const Color(0xFF059669),
                      description: '4개 시트 포함, 서식 적용',
                      isLoading: _exportingExcel,
                      enabled: hasData,
                      onPressed: () => _exportExcel(provider),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewSummary(ProjectProvider provider) {
    final info = provider.projectInfo;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('내보내기 내용 확인',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _previewItem('공사명',
                  info.projectName.isEmpty ? '미입력' : info.projectName),
              _previewItem(
                  '착공일',
                  info.startDate != null
                      ? ProjectDateUtils.formatDate(info.startDate!)
                      : '-'),
              _previewItem(
                  '준공일',
                  info.endDate != null
                      ? ProjectDateUtils.formatDate(info.endDate!)
                      : '-'),
              _previewItem('공정 수', '${provider.processes.length}개'),
              _previewItem('기간 단위', info.periodType.label),
              _previewItem(
                  '총 금액', ProjectDateUtils.formatCurrency(info.totalAmount)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 10)),
        Text(value,
            style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildExportButton({
    required String label,
    required IconData icon,
    required Color color,
    required String description,
    required bool isLoading,
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: enabled && !isLoading ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: enabled
              ? LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: enabled ? null : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: enabled ? Colors.transparent : AppColors.border),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isLoading)
                  const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                else
                  Icon(icon,
                      color: enabled ? Colors.white : AppColors.textSecondary,
                      size: 28),
                const Spacer(),
                Icon(Icons.arrow_forward,
                    color: enabled
                        ? Colors.white.withValues(alpha: 0.7)
                        : AppColors.textSecondary,
                    size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                color: enabled ? Colors.white : AppColors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                color: enabled
                    ? Colors.white.withValues(alpha: 0.7)
                    : AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(ProjectProvider provider) async {
    setState(() => _exportingPdf = true);
    try {
      await ExportService.exportToPdf(provider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF 출력 창이 열렸습니다.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF 생성 실패: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _exportExcel(ProjectProvider provider) async {
    setState(() => _exportingExcel = true);
    try {
      final bytes = await ExportService.exportToExcel(provider);
      _downloadFile(bytes, '공사공정표_${provider.projectInfo.projectName}.xlsx');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel 파일이 다운로드되었습니다.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Excel 생성 실패: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingExcel = false);
    }
  }

  void _downloadFile(Uint8List bytes, String filename) {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(
        type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      ),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = url;
    anchor.download = filename;
    anchor.click();
    web.URL.revokeObjectURL(url);
  }
}
