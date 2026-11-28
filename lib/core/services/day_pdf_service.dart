import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/appointment_status.dart';
import '../models/day_summary.dart';
import '../models/medication_intake.dart';

class DayPdfService {
  Future<void> shareDaySummary({
    required DaySummary summary,
    String? patientName,
  }) async {
    final bytes = await buildDaySummaryPdf(
      summary: summary,
      patientName: patientName,
    );
    final filename =
        'dia_memoria_viva_${DateFormat('yyyy-MM-dd').format(summary.date)}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  Future<Uint8List> buildDaySummaryPdf({
    required DaySummary summary,
    String? patientName,
  }) async {
    final dateFormat = DateFormat.yMMMMEEEEd('es');
    final timeFormat = DateFormat.Hm('es');
    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();
    final pdf = pw.Document();

    final takenIds = {
      for (final intake in summary.intakes)
        if (intake.isTaken) intake.medicationId,
    };

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text(
            'Memoria Viva',
            style: pw.TextStyle(font: fontBold, fontSize: 22),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Resumen del día',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          if (patientName != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              'Persona: $patientName',
              style: pw.TextStyle(font: font, fontSize: 12),
            ),
          ],
          pw.SizedBox(height: 4),
          pw.Text(
            dateFormat.format(summary.date),
            style: pw.TextStyle(font: font, fontSize: 12),
          ),
          pw.SizedBox(height: 24),
          _section(fontBold, 'Rutina'),
          if (summary.tasks.isEmpty)
            pw.Text('Sin actividades.', style: pw.TextStyle(font: font))
          else
            ...summary.tasks.map(
              (task) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  '${task.isCompleted ? '[x]' : '[ ]'} ${task.scheduledTime}  ${task.title}',
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),
              ),
            ),
          pw.SizedBox(height: 16),
          _section(fontBold, 'Medicación'),
          if (summary.medications.isEmpty)
            pw.Text('Sin medicación.', style: pw.TextStyle(font: font))
          else
            ...summary.medications.map(
              (med) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  '${takenIds.contains(med.id) ? '[x]' : '[ ]'} ${med.scheduledTime}  ${med.name}',
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),
              ),
            ),
          pw.SizedBox(height: 16),
          _section(fontBold, 'Citas'),
          if (summary.appointments.isEmpty)
            pw.Text('Sin citas.', style: pw.TextStyle(font: font))
          else
            ...summary.appointments.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  '${timeFormat.format(item.scheduledAt.toLocal())}  ${item.title} '
                  '(${AppointmentStatus.label(item.status)})',
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),
              ),
            ),
          pw.SizedBox(height: 16),
          _section(fontBold, 'Notas'),
          if (summary.notes.isEmpty)
            pw.Text('Sin notas.', style: pw.TextStyle(font: font))
          else
            ...summary.notes.map(
              (note) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '${note.authorName}: ${note.body}',
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),
              ),
            ),
          pw.SizedBox(height: 16),
          _section(fontBold, 'Estimulación cognitiva'),
          pw.Text(
            summary.cognitiveSessionsCount == 0
                ? 'Sin sesiones registradas.'
                : '${summary.cognitiveSessionsCount} sesión(es) completada(s).',
            style: pw.TextStyle(font: font, fontSize: 12),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Documento de apoyo familiar. No sustituye criterio clínico.',
            style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _section(pw.Font fontBold, String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(title, style: pw.TextStyle(font: fontBold, fontSize: 14)),
    );
  }
}

MedicationIntake? intakeForMedication(
  List<MedicationIntake> intakes,
  String medicationId,
) {
  for (final intake in intakes) {
    if (intake.medicationId == medicationId && intake.isTaken) return intake;
  }
  return null;
}
