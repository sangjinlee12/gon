import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart';
import '../models/project_model.dart';
import '../providers/project_provider.dart';
import '../utils/date_utils.dart';

class ExportService {
  // PDF 생성 및 출력
  static Future<void> exportToPdf(ProjectProvider provider) async {
    final pdf = pw.Document();
    final info = provider.projectInfo;
    final processes = provider.processes;
    final periods = provider.periods;
    final periodRates = provider.periodRates;
    final totals = provider.periodTotals;
    final cumulative = provider.cumulativeRates;

    pw.Font? font;
    pw.Font? fontBold;
    try {
      font = await PdfGoogleFonts.notoSansKRRegular();
      fontBold = await PdfGoogleFonts.notoSansKRBold();
    } catch (_) {}

    final baseStyle = pw.TextStyle(font: font, fontSize: 10);
    final boldStyle = pw.TextStyle(
        font: fontBold ?? font, fontSize: 10, fontWeight: pw.FontWeight.bold);
    final headerStyle = pw.TextStyle(
        font: fontBold ?? font,
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        build: (ctx) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: const pw.BoxDecoration(
                gradient: pw.LinearGradient(
                  colors: [
                    PdfColor.fromInt(0xFF7C3AED),
                    PdfColor.fromInt(0xFF0D9488)
                  ],
                ),
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('공사공정표',
                          style: pw.TextStyle(
                              font: fontBold ?? font,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.white)),
                      pw.SizedBox(height: 4),
                      pw.Text(info.projectName,
                          style: pw.TextStyle(
                              font: font,
                              fontSize: 12,
                              color: const PdfColor(1, 1, 1, 0.8))),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      _pdfInfoRow('착공일',
                          info.startDate != null
                              ? ProjectDateUtils.formatDate(info.startDate!)
                              : '-',
                          font),
                      _pdfInfoRow(
                          '준공일',
                          info.endDate != null
                              ? ProjectDateUtils.formatDate(info.endDate!)
                              : '-',
                          font),
                      _pdfInfoRow('공사금액',
                          ProjectDateUtils.formatCurrency(info.totalAmount),
                          font),
                      _pdfInfoRow('기간구분', info.periodType.label, font),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text('■ 공정표',
                style: boldStyle.copyWith(fontSize: 12)),
            pw.SizedBox(height: 8),
            _buildPdfGanttTable(
              processes,
              periods,
              periodRates,
              totals,
              cumulative,
              info.totalAmount,
              font,
              fontBold,
              baseStyle,
              boldStyle,
              headerStyle,
            ),
            pw.SizedBox(height: 16),
            pw.Text('■ 기간별 진도율',
                style: boldStyle.copyWith(fontSize: 12)),
            pw.SizedBox(height: 8),
            _buildPdfProgressTable(
                periods, totals, cumulative, font, fontBold, baseStyle,
                boldStyle, headerStyle),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: '공사공정표_${info.projectName}.pdf',
    );
  }

  static pw.Widget _pdfInfoRow(
      String label, String value, pw.Font? font) {
    return pw.Row(children: [
      pw.Text('$label: ',
          style: pw.TextStyle(
              font: font,
              fontSize: 9,
              color: const PdfColor(1, 1, 1, 0.7))),
      pw.Text(value,
          style: pw.TextStyle(
              font: font,
              fontSize: 9,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold)),
    ]);
  }

  static pw.Widget _buildPdfGanttTable(
    List<ProcessItem> processes,
    List<PeriodColumn> periods,
    List<List<double>> periodRates,
    List<double> totals,
    List<double> cumulative,
    double totalAmount,
    pw.Font? font,
    pw.Font? fontBold,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
    pw.TextStyle headerStyle,
  ) {
    const pColors = [
      PdfColor.fromInt(0xFF7C3AED),
      PdfColor.fromInt(0xFF0D9488),
      PdfColor.fromInt(0xFF2563EB),
      PdfColor.fromInt(0xFFD97706),
      PdfColor.fromInt(0xFFDC2626),
      PdfColor.fromInt(0xFF059669),
      PdfColor.fromInt(0xFFDB2777),
      PdfColor.fromInt(0xFF65A30D),
    ];

    final rows = <pw.TableRow>[];

    rows.add(pw.TableRow(
      decoration: const pw.BoxDecoration(
        gradient: pw.LinearGradient(colors: [
          PdfColor.fromInt(0xFF7C3AED),
          PdfColor.fromInt(0xFF0D9488)
        ]),
      ),
      children: [
        _pdfCell('No.', headerStyle, isCenter: true),
        _pdfCell('공정명', headerStyle),
        _pdfCell('시작일', headerStyle, isCenter: true),
        _pdfCell('종료일', headerStyle, isCenter: true),
        _pdfCell('일수', headerStyle, isCenter: true),
        _pdfCell('금액(원)', headerStyle, isCenter: true),
        _pdfCell('비율(%)', headerStyle, isCenter: true),
        ...periods.map((p) => _pdfCell(p.label, headerStyle, isCenter: true)),
      ],
    ));

    for (int i = 0; i < processes.length; i++) {
      final p = processes[i];
      final color = pColors[i % pColors.length];
      final ratio = totalAmount > 0 ? p.ratio(totalAmount) : 0.0;
      final rates = i < periodRates.length ? periodRates[i] : <double>[];
      rows.add(pw.TableRow(
        decoration: pw.BoxDecoration(
          color: i % 2 == 0
              ? const PdfColor.fromInt(0xFF1E1E3A)
              : const PdfColor.fromInt(0xFF252545),
        ),
        children: [
          _pdfCell('${i + 1}', baseStyle.copyWith(color: color),
              isCenter: true),
          _pdfCell(p.name, baseStyle),
          _pdfCell(ProjectDateUtils.formatDate(p.startDate), baseStyle,
              isCenter: true),
          _pdfCell(ProjectDateUtils.formatDate(p.endDate), baseStyle,
              isCenter: true),
          _pdfCell('${p.durationDays}일', baseStyle, isCenter: true),
          _pdfCell(ProjectDateUtils.formatAmount(p.amount), baseStyle,
              isRight: true),
          _pdfCell('${ratio.toStringAsFixed(2)}%',
              boldStyle.copyWith(color: color),
              isCenter: true),
          ...periods.asMap().entries.map((pe) {
            final pIdx = pe.key;
            final period = pe.value;
            final hasBar = p.startDate
                    .isBefore(period.end.add(const Duration(days: 1))) &&
                p.endDate
                    .isAfter(period.start.subtract(const Duration(days: 1)));
            final rate = pIdx < rates.length ? rates[pIdx] : 0.0;
            return pw.Container(
              color: hasBar ? color : null,
              padding: const pw.EdgeInsets.all(4),
              child: pw.Center(
                child: hasBar && rate > 0
                    ? pw.Text(
                        '${rate.toStringAsFixed(1)}%',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 7,
                            color: PdfColors.white),
                      )
                    : pw.Text(hasBar ? '■' : '',
                        style: pw.TextStyle(
                            font: font, fontSize: 10, color: color)),
              ),
            );
          }),
        ],
      ));
    }

    rows.add(pw.TableRow(
      decoration: const pw.BoxDecoration(
          color: PdfColor.fromInt(0xFF0D9488)),
      children: [
        _pdfCell('', headerStyle),
        _pdfCell('기간별 기성률(%)', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        ...totals.map((v) => _pdfCell(
              v > 0 ? '${v.toStringAsFixed(1)}%' : '-',
              headerStyle,
              isCenter: true,
            )),
      ],
    ));

    rows.add(pw.TableRow(
      decoration: const pw.BoxDecoration(
          color: PdfColor.fromInt(0xFF7C3AED)),
      children: [
        _pdfCell('', headerStyle),
        _pdfCell('누계 기성률(%)', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        _pdfCell('', headerStyle),
        ...cumulative.map((v) => _pdfCell(
              v > 0 ? '${v.toStringAsFixed(1)}%' : '-',
              headerStyle,
              isCenter: true,
            )),
      ],
    ));

    final colWidths = <int, pw.TableColumnWidth>{
      0: const pw.FixedColumnWidth(22),
      1: const pw.FixedColumnWidth(70),
      2: const pw.FixedColumnWidth(50),
      3: const pw.FixedColumnWidth(50),
      4: const pw.FixedColumnWidth(28),
      5: const pw.FixedColumnWidth(65),
      6: const pw.FixedColumnWidth(38),
    };
    for (int i = 0; i < periods.length; i++) {
      colWidths[7 + i] = const pw.FixedColumnWidth(38);
    }

    return pw.Table(
      border: pw.TableBorder.all(
          color: const PdfColor.fromInt(0xFF3A3A5C), width: 0.5),
      columnWidths: colWidths,
      children: rows,
    );
  }

  static pw.Widget _buildPdfProgressTable(
    List<PeriodColumn> periods,
    List<double> totals,
    List<double> cumulative,
    pw.Font? font,
    pw.Font? fontBold,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
    pw.TextStyle headerStyle,
  ) {
    final colWidths = <int, pw.TableColumnWidth>{
      0: const pw.FixedColumnWidth(80),
    };
    for (int i = 0; i < periods.length; i++) {
      colWidths[1 + i] = const pw.FixedColumnWidth(55);
    }

    return pw.Table(
      border: pw.TableBorder.all(
          color: const PdfColor.fromInt(0xFF3A3A5C), width: 0.5),
      columnWidths: colWidths,
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            gradient: pw.LinearGradient(colors: [
              PdfColor.fromInt(0xFF7C3AED),
              PdfColor.fromInt(0xFF0D9488)
            ]),
          ),
          children: [
            _pdfCell('구분', headerStyle),
            ...periods.map((p) => _pdfCell(p.label, headerStyle, isCenter: true)),
          ],
        ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF0D9488)),
          children: [
            _pdfCell('기간별 기성률(%)',
                boldStyle.copyWith(color: PdfColors.white)),
            ...totals.map((v) => _pdfCell(
                  v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
                  baseStyle.copyWith(color: PdfColors.white),
                  isCenter: true,
                )),
          ],
        ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF7C3AED)),
          children: [
            _pdfCell('누계 기성률(%)',
                boldStyle.copyWith(color: PdfColors.white)),
            ...cumulative.map((v) => _pdfCell(
                  v > 0 ? '${v.toStringAsFixed(2)}%' : '-',
                  boldStyle.copyWith(color: PdfColors.white),
                  isCenter: true,
                )),
          ],
        ),
      ],
    );
  }

  static pw.Widget _pdfCell(
    String text,
    pw.TextStyle style, {
    bool isCenter = false,
    bool isRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: pw.Align(
        alignment: isCenter
            ? pw.Alignment.center
            : isRight
                ? pw.Alignment.centerRight
                : pw.Alignment.centerLeft,
        child: pw.Text(text, style: style),
      ),
    );
  }

  // Excel 내보내기
  static Future<Uint8List> exportToExcel(ProjectProvider provider) async {
    final excel = Excel.createExcel();
    final info = provider.projectInfo;
    final processes = provider.processes;
    final periods = provider.periods;
    final periodRates = provider.periodRates;
    final totals = provider.periodTotals;
    final cumulative = provider.cumulativeRates;

    final headerColor = ExcelColor.fromHexString('#7C3AED');
    final subHeaderColor = ExcelColor.fromHexString('#0D9488');
    final altColor = ExcelColor.fromHexString('#1E1E3A');
    final whiteColor = ExcelColor.fromHexString('#FFFFFF');
    final darkColor = ExcelColor.fromHexString('#1A1A2E');

    // ===== 시트1: 기본정보 =====
    final sheet1 = excel['기본정보'];
    excel.setDefaultSheet('기본정보');

    _writeCell(sheet1, 0, 0, '공사공정표 기본정보',
        bold: true, fontSize: 14,
        bgColor: headerColor, fontColor: whiteColor);
    final labels = ['공사명', '착공일', '준공일', '총 공사금액', '기간 구분', '전체 기간'];
    final values = [
      info.projectName,
      info.startDate != null ? ProjectDateUtils.formatDate(info.startDate!) : '-',
      info.endDate != null ? ProjectDateUtils.formatDate(info.endDate!) : '-',
      ProjectDateUtils.formatCurrency(info.totalAmount),
      info.periodType.label,
      info.startDate != null && info.endDate != null
          ? '${info.endDate!.difference(info.startDate!).inDays + 1}일'
          : '-',
    ];
    for (int i = 0; i < labels.length; i++) {
      _writeCell(sheet1, i + 2, 0, labels[i],
          bold: true, bgColor: headerColor, fontColor: whiteColor);
      _writeCell(sheet1, i + 2, 1, values[i], fontColor: whiteColor, bgColor: darkColor);
    }
    sheet1.setColumnWidth(0, 16);
    sheet1.setColumnWidth(1, 30);

    // ===== 시트2: 공정입력 =====
    final sheet2 = excel['공정입력'];
    final h2 = ['번호', '공정명', '시작일', '종료일', '기간(일)', '공정금액(원)', '비율(%)', '비고'];
    for (int i = 0; i < h2.length; i++) {
      _writeCell(sheet2, 0, i, h2[i],
          bold: true, bgColor: headerColor, fontColor: whiteColor, isCenter: true);
    }
    for (int i = 0; i < processes.length; i++) {
      final p = processes[i];
      final ratio = info.totalAmount > 0 ? p.ratio(info.totalAmount) : 0.0;
      final bg = i % 2 == 0 ? altColor : darkColor;
      _writeCell(sheet2, i + 1, 0, '${i + 1}', bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet2, i + 1, 1, p.name, bgColor: bg, fontColor: whiteColor, bold: true);
      _writeCell(sheet2, i + 1, 2, ProjectDateUtils.formatDate(p.startDate), bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet2, i + 1, 3, ProjectDateUtils.formatDate(p.endDate), bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet2, i + 1, 4, '${p.durationDays}', bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet2, i + 1, 5, ProjectDateUtils.formatAmount(p.amount), bgColor: bg, fontColor: whiteColor);
      _writeCell(sheet2, i + 1, 6, '${ratio.toStringAsFixed(2)}%', bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet2, i + 1, 7, p.remark, bgColor: bg, fontColor: whiteColor);
    }
    final sumRow2 = processes.length + 1;
    _writeCell(sheet2, sumRow2, 0, '합계', bold: true, bgColor: subHeaderColor, fontColor: whiteColor);
    _writeCell(sheet2, sumRow2, 5, ProjectDateUtils.formatAmount(provider.totalProcessAmount), bold: true, bgColor: subHeaderColor, fontColor: whiteColor);
    _writeCell(sheet2, sumRow2, 6, '100.00%', bold: true, bgColor: subHeaderColor, fontColor: whiteColor);
    for (int i = 0; i < h2.length; i++) {
      sheet2.setColumnWidth(i, [8.0, 20.0, 14.0, 14.0, 10.0, 18.0, 10.0, 20.0][i]);
    }

    // ===== 시트3: 공정표 =====
    final sheet3 = excel['공정표'];
    final h3base = ['No.', '공정명', '시작일', '종료일', '기간', '금액(원)', '비율(%)'];
    final h3all = [...h3base, ...periods.map((p) => p.label)];
    for (int i = 0; i < h3all.length; i++) {
      _writeCell(sheet3, 0, i, h3all[i],
          bold: true, bgColor: headerColor, fontColor: whiteColor, isCenter: true);
    }
    for (int i = 0; i < processes.length; i++) {
      final p = processes[i];
      final ratio = info.totalAmount > 0 ? p.ratio(info.totalAmount) : 0.0;
      final rates = i < periodRates.length ? periodRates[i] : <double>[];
      final bg = i % 2 == 0 ? altColor : darkColor;
      _writeCell(sheet3, i + 1, 0, '${i + 1}', bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet3, i + 1, 1, p.name, bgColor: bg, fontColor: whiteColor, bold: true);
      _writeCell(sheet3, i + 1, 2, ProjectDateUtils.formatDate(p.startDate), bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet3, i + 1, 3, ProjectDateUtils.formatDate(p.endDate), bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet3, i + 1, 4, '${p.durationDays}일', bgColor: bg, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet3, i + 1, 5, ProjectDateUtils.formatAmount(p.amount), bgColor: bg, fontColor: whiteColor);
      _writeCell(sheet3, i + 1, 6, '${ratio.toStringAsFixed(2)}%', bgColor: bg, fontColor: whiteColor, isCenter: true);
      for (int j = 0; j < periods.length; j++) {
        final period = periods[j];
        final hasBar = p.startDate.isBefore(period.end.add(const Duration(days: 1))) &&
            p.endDate.isAfter(period.start.subtract(const Duration(days: 1)));
        if (hasBar) {
          final rate = j < rates.length ? rates[j] : 0.0;
          final barColors = [
            '#7C3AED', '#0D9488', '#2563EB', '#D97706',
            '#DC2626', '#059669', '#DB2777', '#65A30D',
          ];
          _writeCell(sheet3, i + 1, 7 + j,
              rate > 0 ? '${rate.toStringAsFixed(1)}%' : '■',
              bgColor: ExcelColor.fromHexString(barColors[i % barColors.length]),
              fontColor: whiteColor, isCenter: true, bold: true);
        }
      }
    }
    final totalsRow = processes.length + 1;
    final cumRow = processes.length + 2;
    for (int c = 0; c < h3base.length; c++) {
      _writeCell(sheet3, totalsRow, c, c == 1 ? '기간별 기성률(%)' : '', bold: true, bgColor: subHeaderColor, fontColor: whiteColor);
      _writeCell(sheet3, cumRow, c, c == 1 ? '누계 기성률(%)' : '', bold: true, bgColor: headerColor, fontColor: whiteColor);
    }
    for (int j = 0; j < periods.length; j++) {
      _writeCell(sheet3, totalsRow, 7 + j,
          totals[j] > 0 ? '${totals[j].toStringAsFixed(2)}%' : '-',
          bold: true, bgColor: subHeaderColor, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet3, cumRow, 7 + j,
          cumulative[j] > 0 ? '${cumulative[j].toStringAsFixed(2)}%' : '-',
          bold: true, bgColor: headerColor, fontColor: whiteColor, isCenter: true);
    }
    for (int i = 0; i < h3base.length; i++) {
      sheet3.setColumnWidth(i, [8.0, 20.0, 14.0, 14.0, 10.0, 18.0, 10.0][i]);
    }
    for (int i = 0; i < periods.length; i++) {
      sheet3.setColumnWidth(7 + i, 14);
    }

    // ===== 시트4: 기간별 진도율 =====
    final sheet4 = excel['기간별진도율'];
    final h4 = ['구분', ...periods.map((p) => p.label)];
    for (int i = 0; i < h4.length; i++) {
      _writeCell(sheet4, 0, i, h4[i],
          bold: true, bgColor: headerColor, fontColor: whiteColor, isCenter: true);
    }
    _writeCell(sheet4, 1, 0, '기간별 기성률(%)',
        bold: true, bgColor: subHeaderColor, fontColor: whiteColor);
    _writeCell(sheet4, 2, 0, '누계 기성률(%)',
        bold: true, bgColor: headerColor, fontColor: whiteColor);
    for (int j = 0; j < periods.length; j++) {
      _writeCell(sheet4, 1, 1 + j,
          totals[j] > 0 ? '${totals[j].toStringAsFixed(2)}%' : '-',
          bgColor: subHeaderColor, fontColor: whiteColor, isCenter: true);
      _writeCell(sheet4, 2, 1 + j,
          cumulative[j] > 0 ? '${cumulative[j].toStringAsFixed(2)}%' : '-',
          bold: true, bgColor: headerColor, fontColor: whiteColor, isCenter: true);
    }
    sheet4.setColumnWidth(0, 18);
    for (int i = 0; i < periods.length; i++) {
      sheet4.setColumnWidth(1 + i, 14);
    }

    excel.delete('Sheet1');
    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? []);
  }

  static void _writeCell(
    Sheet sheet,
    int row,
    int col,
    String value, {
    bool bold = false,
    bool isCenter = false,
    double fontSize = 10,
    ExcelColor bgColor = ExcelColor.none,
    ExcelColor fontColor = ExcelColor.black,
  }) {
    final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
    cell.value = TextCellValue(value);
    cell.cellStyle = CellStyle(
      bold: bold,
      fontSize: fontSize.toInt(),
      horizontalAlign:
          isCenter ? HorizontalAlign.Center : HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: bgColor,
      fontColorHex: fontColor,
      textWrapping: TextWrapping.WrapText,
    );
  }
}
