import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/finance_widgets.dart';

/// Layar ekspor laporan transaksi bulanan/tahunan ke CSV atau PDF.
/// File disimpan ke folder Download perangkat dan bisa dibagikan.
class ExportReportScreen extends StatefulWidget {
  const ExportReportScreen({super.key, required this.token});

  final String token;

  @override
  State<ExportReportScreen> createState() => _ExportReportScreenState();
}

class _ExportReportScreenState extends State<ExportReportScreen> {
  static const _filesChannel = MethodChannel('sakuku/files');
  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final _api = ApiClient();
  String _period = 'monthly';
  String _format = 'pdf';
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final file = await _api.exportReport(
        widget.token,
        format: _format,
        period: _period,
        year: _year,
        month: _period == 'monthly' ? _month : null,
      );
      final mime = _format == 'pdf' ? 'application/pdf' : 'text/csv';
      final uri = await _filesChannel.invokeMethod<String>('saveToDownloads', {
        'fileName': file.fileName,
        'mimeType': mime,
        'bytes': file.bytes,
      });
      if (!mounted) return;
      await _showSavedDialog(file.fileName, uri, mime);
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Ekspor gagal. Periksa koneksi ke backend lalu coba lagi.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _showSavedDialog(
    String fileName,
    String? uri,
    String mime,
  ) async {
    final share = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Laporan tersimpan'),
        content: Text(
          'File $fileName sudah disimpan ke folder Download perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tutup'),
          ),
          if (uri != null)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Bagikan'),
            ),
        ],
      ),
    );
    if (share == true && uri != null) {
      await _filesChannel.invokeMethod<void>('shareFile', {
        'uri': uri,
        'mimeType': mime,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final years = [for (var y = now.year; y >= now.year - 5; y--) y];

    return Scaffold(
      appBar: const FinanceAppBar(title: 'Ekspor Laporan'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Unduh laporan transaksi berisi ringkasan pendapatan, '
            'pengeluaran, selisih, dan daftar transaksi.',
            style: TextStyle(color: AppPalette.muted),
          ),
          const SizedBox(height: 20),
          const Text('Periode', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'monthly', label: Text('Bulanan')),
              ButtonSegment(value: 'yearly', label: Text('Tahunan')),
            ],
            selected: {_period},
            onSelectionChanged: (value) =>
                setState(() => _period = value.first),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (_period == 'monthly') ...[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _month,
                    decoration: const InputDecoration(labelText: 'Bulan'),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: Text(_monthNames[m - 1]),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _month = value ?? _month),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _year,
                  decoration: const InputDecoration(labelText: 'Tahun'),
                  items: [
                    for (final y in years)
                      DropdownMenuItem(value: y, child: Text('$y')),
                  ],
                  onChanged: (value) => setState(() => _year = value ?? _year),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Format', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'pdf',
                icon: Icon(Icons.picture_as_pdf_outlined),
                label: Text('PDF'),
              ),
              ButtonSegment(
                value: 'csv',
                icon: Icon(Icons.table_chart_outlined),
                label: Text('CSV'),
              ),
            ],
            selected: {_format},
            onSelectionChanged: (value) =>
                setState(() => _format = value.first),
          ),
          const SizedBox(height: 8),
          Text(
            _format == 'pdf'
                ? 'PDF enak dibaca dan dibagikan langsung.'
                : 'CSV bisa dibuka dan diolah di aplikasi spreadsheet.',
            style: const TextStyle(color: AppPalette.muted, fontSize: 12),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: _exporting ? null : _export,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            label: Text(_exporting ? 'Mengekspor...' : 'Ekspor Laporan'),
          ),
        ],
      ),
    );
  }
}
