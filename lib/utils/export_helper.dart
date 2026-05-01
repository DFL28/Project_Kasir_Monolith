import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/expense.dart';
import '../models/cashier_shift.dart';
import '../models/transaction.dart';

class ExportHelper {
  // ==================== EXCEL EXPORT ====================
  static Future<void> exportFinancialReportToExcel({
    required List<Expense> expenses,
    required List<CashierShift> shifts,
    required DateTime startDate,
    required DateTime endDate,
    String? branchName,
  }) async {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Laporan Keuangan'];

    // Header
    sheetObject.cell(CellIndex.indexByString('A1')).value = TextCellValue('LAPORAN KEUANGAN');
    sheetObject.cell(CellIndex.indexByString('A2')).value = TextCellValue(branchName ?? 'Semua Cabang');
    sheetObject.cell(CellIndex.indexByString('A3')).value = TextCellValue(
      'Periode: ${DateFormat('dd MMMM yyyy').format(startDate)} - ${DateFormat('dd MMMM yyyy').format(endDate)}',
    );
    
    // Merge header cells
    sheetObject.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('E1'));
    sheetObject.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('E2'));
    sheetObject.merge(CellIndex.indexByString('A3'), CellIndex.indexByString('E3'));

    // Style header
    sheetObject.cell(CellIndex.indexByString('A1')).cellStyle = CellStyle(
      bold: true,
      fontSize: 16,
      horizontalAlign: HorizontalAlign.Center,
    );
    sheetObject.cell(CellIndex.indexByString('A2')).cellStyle = CellStyle(
      bold: true,
      fontSize: 12,
      horizontalAlign: HorizontalAlign.Center,
    );

    int row = 5;

    // Summary Section
    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('RINGKASAN');
    sheetObject.cell(CellIndex.indexByString('A$row')).cellStyle = CellStyle(bold: true, fontSize: 14);
    sheetObject.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('E$row'));
    row++;

    final totalRevenue = shifts.fold<double>(0, (sum, s) => sum + s.totalSales);
    final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount) +
        shifts.fold<double>(0, (sum, s) => sum + s.totalExpenses);
    final netProfit = totalRevenue - totalExpenses;

    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('Total Pendapatan');
    sheetObject.cell(CellIndex.indexByString('B$row')).value = DoubleCellValue(totalRevenue);
    row++;

    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('Total Pengeluaran');
    sheetObject.cell(CellIndex.indexByString('B$row')).value = DoubleCellValue(totalExpenses);
    row++;

    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('Laba Bersih');
    sheetObject.cell(CellIndex.indexByString('B$row')).value = DoubleCellValue(netProfit);
    sheetObject.cell(CellIndex.indexByString('B$row')).cellStyle = CellStyle(bold: true);
    row += 2;

    // Transactions Section
    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('RIWAYAT TRANSAKSI (SHIFT)');
    sheetObject.cell(CellIndex.indexByString('A$row')).cellStyle = CellStyle(bold: true, fontSize: 14);
    sheetObject.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('H$row'));
    row++;

    // Headers
    final headers = ['Tanggal', 'Kasir', 'Cabang', 'Kas Awal', 'Penjualan', 'Pengeluaran', 'Kas Akhir', 'Selisih'];
    for (int i = 0; i < headers.length; i++) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).value = TextCellValue(headers[i]);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).cellStyle = CellStyle(bold: true);
    }
    row++;

    // Data
    for (var shift in shifts) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = DateTimeCellValue(
        year: shift.startTime.year,
        month: shift.startTime.month,
        day: shift.startTime.day,
        hour: shift.startTime.hour,
        minute: shift.startTime.minute,
      );
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(shift.userName);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(shift.branchId);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = DoubleCellValue(shift.openingCash);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = DoubleCellValue(shift.totalSales);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = DoubleCellValue(shift.totalExpenses);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = DoubleCellValue(shift.closingCash);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row)).value = DoubleCellValue(shift.cashDifference);
      row++;
    }
    row += 2;

    // Expenses Section
    sheetObject.cell(CellIndex.indexByString('A$row')).value = TextCellValue('PENGELUARAN');
    sheetObject.cell(CellIndex.indexByString('A$row')).cellStyle = CellStyle(bold: true, fontSize: 14);
    sheetObject.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('G$row'));
    row++;

    // Headers
    final expenseHeaders = ['Tanggal', 'Judul', 'Kategori', 'Jumlah', 'Metode', 'Cabang', 'Keterangan'];
    for (int i = 0; i < expenseHeaders.length; i++) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).value = TextCellValue(expenseHeaders[i]);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).cellStyle = CellStyle(bold: true);
    }
    row++;

    // Data
    for (var expense in expenses) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = DateTimeCellValue(
        year: expense.date.year,
        month: expense.date.month,
        day: expense.date.day,
        hour: expense.date.hour,
        minute: expense.date.minute,
      );
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(expense.title);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(expense.category);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = DoubleCellValue(expense.amount);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(expense.paymentMethod);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = TextCellValue(expense.branchId);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = TextCellValue(expense.description);
      row++;
    }

    // Auto fit columns
    for (int i = 0; i < 8; i++) {
      sheetObject.setColumnWidth(i, 20);
    }

    // Save and share
    await _saveAndShareExcel(excel, 'Laporan_Keuangan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx');
  }

  static Future<void> _saveAndShareExcel(Excel excel, String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/$filename';
    
    File(filePath)
      ..createSync(recursive: true)
      ..writeAsBytesSync(excel.encode()!);

    await Share.shareXFiles(
      [XFile(filePath)],
      subject: 'Laporan Keuangan',
      text: 'Berikut adalah laporan keuangan yang diekspor.',
    );
  }

  // ==================== PDF EXPORT ====================
  static Future<void> exportFinancialReportToPdf({
    required List<Expense> expenses,
    required List<CashierShift> shifts,
    required DateTime startDate,
    required DateTime endDate,
    String? branchName,
  }) async {
    final pdf = pw.Document();
    final currencyFormatter = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    final totalRevenue = shifts.fold<double>(0, (sum, s) => sum + s.totalSales);
    final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount) +
        shifts.fold<double>(0, (sum, s) => sum + s.totalExpenses);
    final netProfit = totalRevenue - totalExpenses;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            // Header
            pw.Header(
              level: 0,
              child: pw.Text('LAPORAN KEUANGAN', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 8),
            pw.Text(branchName ?? 'Semua Cabang', style: const pw.TextStyle(fontSize: 14)),
            pw.Text(
              'Periode: ${DateFormat('dd MMMM yyyy').format(startDate)} - ${DateFormat('dd MMMM yyyy').format(endDate)}',
              style: const pw.TextStyle(fontSize: 12),
            ),
            pw.SizedBox(height: 16),

            // Summary
            pw.Container(
              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
              padding: const pw.EdgeInsets.all(12),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('RINGKASAN', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  _buildRow('Total Pendapatan', currencyFormatter.format(totalRevenue)),
                  _buildRow('Total Pengeluaran', currencyFormatter.format(totalExpenses)),
                  pw.Divider(),
                  _buildRow('Laba Bersih', currencyFormatter.format(netProfit), bold: true),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Transactions Table
            pw.Text('RIWAYAT TRANSAKSI (SHIFT)', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            _buildShiftTable(shifts, currencyFormatter),
            pw.SizedBox(height: 24),

            // Expenses Table
            pw.Text('PENGELUARAN', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            _buildExpenseTable(expenses, currencyFormatter),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Laporan_Keuangan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
    );
  }

  static pw.Widget _buildRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
          pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }

  static pw.Widget _buildShiftTable(List<CashierShift> shifts, NumberFormat currencyFormatter) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey),
      columnWidths: const {
        0: pw.FlexColumnWidth(2),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(1),
        3: pw.FlexColumnWidth(1),
        4: pw.FlexColumnWidth(1),
        5: pw.FlexColumnWidth(1),
      },
      children: [
        _buildTableRow(['Tanggal', 'Kasir', 'Penjualan', 'Pengeluaran', 'Kas Akhir', 'Selisih'], header: true),
        ...shifts.map((shift) => _buildTableRow([
          DateFormat('dd/MM/yyyy').format(shift.startTime),
          shift.userName,
          currencyFormatter.format(shift.totalSales),
          currencyFormatter.format(shift.totalExpenses),
          currencyFormatter.format(shift.closingCash),
          '${shift.cashDifference >= 0 ? "+" : ""}${currencyFormatter.format(shift.cashDifference)}',
        ])),
      ],
    );
  }

  static pw.Widget _buildExpenseTable(List<Expense> expenses, NumberFormat currencyFormatter) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey),
      columnWidths: const {
        0: pw.FlexColumnWidth(2),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(2),
        3: pw.FlexColumnWidth(1),
        4: pw.FlexColumnWidth(1),
      },
      children: [
        _buildTableRow(['Tanggal', 'Judul', 'Kategori', 'Jumlah', 'Metode'], header: true),
        ...expenses.map((expense) => _buildTableRow([
          DateFormat('dd/MM/yyyy').format(expense.date),
          expense.title,
          expense.category,
          currencyFormatter.format(expense.amount),
          expense.paymentMethod.toUpperCase(),
        ])),
      ],
    );
  }

  static pw.TableRow _buildTableRow(List<String> cells, {bool header = false}) {
    return pw.TableRow(
      decoration: header ? pw.BoxDecoration(color: PdfColors.grey200) : null,
      children: cells.map((cell) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(cell, style: pw.TextStyle(fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal, fontSize: 10)),
      )).toList(),
    );
  }

  // ==================== EXPORT TRANSACTIONS ====================
  static Future<void> exportTransactionsToExcel({
    required List<SalesTransaction> transactions,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Transaksi'];

    // Header
    sheetObject.cell(CellIndex.indexByString('A1')).value = TextCellValue('LAPORAN TRANSAKSI');
    sheetObject.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      'Periode: ${DateFormat('dd MMMM yyyy').format(startDate)} - ${DateFormat('dd MMMM yyyy').format(endDate)}',
    );
    sheetObject.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('G1'));
    sheetObject.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('G2'));

    int row = 4;

    // Headers
    final headers = ['Tanggal', 'ID Transaksi', 'Cabang', 'Item', 'Subtotal', 'Diskon', 'Pajak', 'Total'];
    for (int i = 0; i < headers.length; i++) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).value = TextCellValue(headers[i]);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row)).cellStyle = CellStyle(bold: true);
    }
    row++;

    // Data
    for (var tx in transactions) {
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = DateTimeCellValue(
        year: tx.date.year,
        month: tx.date.month,
        day: tx.date.day,
        hour: tx.date.hour,
        minute: tx.date.minute,
      );
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(tx.id);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(tx.branchId);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = IntCellValue(tx.items.length);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = DoubleCellValue(tx.subtotalAmount);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = DoubleCellValue(tx.discountAmount);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = DoubleCellValue(tx.taxAmount);
      sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row)).value = DoubleCellValue(tx.totalAmount);
      row++;
    }

    await _saveAndShareExcel(excel, 'Transaksi_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx');
  }
}
