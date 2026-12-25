<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Collection;

class ReportExportController extends Controller
{
    private const MONTH_NAMES = [
        1 => 'Januari', 2 => 'Februari', 3 => 'Maret', 4 => 'April',
        5 => 'Mei', 6 => 'Juni', 7 => 'Juli', 8 => 'Agustus',
        9 => 'September', 10 => 'Oktober', 11 => 'November', 12 => 'Desember',
    ];

    private const TYPE_LABELS = [
        'pendapatan' => 'Pendapatan',
        'pengeluaran' => 'Pengeluaran',
        'transfer_masuk' => 'Transfer Masuk',
        'transfer_keluar' => 'Transfer Keluar',
    ];

    public function export(Request $request): Response
    {
        $validated = $request->validate([
            'format' => ['required', 'in:csv,pdf'],
            'period' => ['required', 'in:monthly,yearly'],
            'year' => ['required', 'integer', 'min:2000', 'max:2100'],
            'month' => ['required_if:period,monthly', 'nullable', 'integer', 'min:1', 'max:12'],
        ]);

        $year = (int) $validated['year'];
        $month = isset($validated['month']) ? (int) $validated['month'] : null;
        $monthly = $validated['period'] === 'monthly';

        $start = $monthly
            ? CarbonImmutable::create($year, $month, 1)->startOfMonth()
            : CarbonImmutable::create($year, 1, 1)->startOfYear();
        $end = $monthly ? $start->endOfMonth() : $start->endOfYear();

        $transactions = Transaction::query()
            ->with(['wallet:id,name', 'category:id,name'])
            ->where('user_id', $request->user()->id)
            ->whereBetween('transaction_date', [$start, $end])
            ->orderBy('transaction_date')
            ->orderBy('id')
            ->get();

        $income = (float) $transactions->where('type', 'pendapatan')->sum('amount');
        $expense = (float) $transactions->where('type', 'pengeluaran')->sum('amount');
        $periodLabel = $monthly
            ? self::MONTH_NAMES[$month].' '.$year
            : 'Tahun '.$year;
        $baseName = $monthly
            ? sprintf('sakuku-laporan-%04d-%02d', $year, $month)
            : sprintf('sakuku-laporan-%04d', $year);

        if ($validated['format'] === 'csv') {
            return response(
                $this->buildCsv($periodLabel, $income, $expense, $transactions),
                200,
                [
                    'Content-Type' => 'text/csv; charset=UTF-8',
                    'Content-Disposition' => 'attachment; filename="'.$baseName.'.csv"',
                ],
            );
        }

        return response(
            $this->buildPdf($request->user()->name, $periodLabel, $income, $expense, $transactions),
            200,
            [
                'Content-Type' => 'application/pdf',
                'Content-Disposition' => 'attachment; filename="'.$baseName.'.pdf"',
            ],
        );
    }

    private function buildCsv(
        string $periodLabel,
        float $income,
        float $expense,
        Collection $transactions,
    ): string {
        $rows = [
            ['Laporan Keuangan SakuKu'],
            ['Periode', $periodLabel],
            ['Total Pendapatan', $this->plainNumber($income)],
            ['Total Pengeluaran', $this->plainNumber($expense)],
            ['Selisih', $this->plainNumber($income - $expense)],
            [],
            ['Tanggal', 'Tipe', 'Kategori', 'Dompet', 'Jumlah', 'Catatan'],
        ];

        foreach ($transactions as $transaction) {
            $rows[] = [
                $transaction->transaction_date->format('Y-m-d'),
                self::TYPE_LABELS[$transaction->type] ?? $transaction->type,
                $transaction->category?->name ?? '-',
                $transaction->wallet?->name ?? '-',
                $this->plainNumber((float) $transaction->amount),
                $transaction->note ?? '',
            ];
        }

        $csv = "\xEF\xBB\xBF";
        foreach ($rows as $row) {
            $csv .= implode(',', array_map(
                fn ($value) => '"'.str_replace('"', '""', (string) $value).'"',
                $row,
            ))."\r\n";
        }

        return $csv;
    }

    private function buildPdf(
        string $userName,
        string $periodLabel,
        float $income,
        float $expense,
        Collection $transactions,
    ): string {
        $lines = [
            ['Laporan Keuangan SakuKu', 16, true],
            ['Periode: '.$periodLabel, 11, false],
            ['Pengguna: '.$userName, 11, false],
            ['', 11, false],
            ['Total Pendapatan : '.$this->rupiah($income), 11, false],
            ['Total Pengeluaran: '.$this->rupiah($expense), 11, false],
            ['Selisih          : '.$this->rupiah($income - $expense), 11, true],
            ['', 11, false],
            ['Daftar Transaksi', 12, true],
        ];

        if ($transactions->isEmpty()) {
            $lines[] = ['Tidak ada transaksi pada periode ini.', 11, false];
        }

        foreach ($transactions as $transaction) {
            $sign = in_array($transaction->type, ['pengeluaran', 'transfer_keluar'], true)
                ? '-'
                : '+';
            $label = self::TYPE_LABELS[$transaction->type] ?? $transaction->type;
            $category = $transaction->category?->name ?? '-';
            $wallet = $transaction->wallet?->name ?? '-';
            $note = $transaction->note ? ' | '.$transaction->note : '';
            $lines[] = [
                $transaction->transaction_date->format('d/m/Y')
                    .'  '.$label
                    .'  '.$category
                    .'  ('.$wallet.')'
                    .'  '.$sign.$this->rupiah((float) $transaction->amount)
                    .$note,
                10,
                false,
            ];
        }

        return $this->renderPdf($lines);
    }

    /**
     * PDF teks sederhana tanpa paket tambahan: satu font Helvetica,
     * halaman A4, baris mengalir ke halaman berikutnya bila penuh.
     *
     * @param  array<int, array{0: string, 1: int, 2: bool}>  $lines
     */
    private function renderPdf(array $lines): string
    {
        $pages = [];
        $page = [];
        $y = 800;

        foreach ($lines as [$text, $size, $bold]) {
            if ($y < 50) {
                $pages[] = $page;
                $page = [];
                $y = 800;
            }
            if ($text !== '') {
                $page[] = sprintf(
                    'BT /%s %d Tf 40 %d Td (%s) Tj ET',
                    $bold ? 'F2' : 'F1',
                    $size,
                    $y,
                    $this->pdfText($text),
                );
            }
            $y -= $size + 7;
        }
        $pages[] = $page;

        $objects = [];
        $objects[1] = '<< /Type /Catalog /Pages 2 0 R >>';
        $objects[3] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>';
        $objects[4] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>';

        $pageIds = [];
        $nextId = 5;
        foreach ($pages as $contentLines) {
            $content = implode("\n", $contentLines);
            $contentId = $nextId++;
            $pageId = $nextId++;
            $objects[$contentId] = '<< /Length '.strlen($content)." >>\nstream\n".$content."\nendstream";
            $objects[$pageId] = '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
                .'/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
                .'/Contents '.$contentId.' 0 R >>';
            $pageIds[] = $pageId;
        }
        $objects[2] = '<< /Type /Pages /Kids ['
            .implode(' ', array_map(fn ($id) => $id.' 0 R', $pageIds))
            .'] /Count '.count($pageIds).' >>';

        ksort($objects);
        $pdf = "%PDF-1.4\n";
        $offsets = [];
        foreach ($objects as $id => $body) {
            $offsets[$id] = strlen($pdf);
            $pdf .= $id." 0 obj\n".$body."\nendobj\n";
        }
        $xref = strlen($pdf);
        $count = max(array_keys($objects)) + 1;
        $pdf .= "xref\n0 ".$count."\n0000000000 65535 f \n";
        for ($id = 1; $id < $count; $id++) {
            $pdf .= sprintf("%010d 00000 n \n", $offsets[$id]);
        }
        $pdf .= "trailer\n<< /Size ".$count." /Root 1 0 R >>\nstartxref\n".$xref."\n%%EOF";

        return $pdf;
    }

    private function pdfText(string $text): string
    {
        $converted = iconv('UTF-8', 'Windows-1252//TRANSLIT//IGNORE', $text);
        $text = $converted === false ? $text : $converted;

        return str_replace(['\\', '(', ')'], ['\\\\', '\\(', '\\)'], $text);
    }

    private function plainNumber(float $value): string
    {
        return rtrim(rtrim(number_format($value, 2, '.', ''), '0'), '.');
    }

    private function rupiah(float $value): string
    {
        $sign = $value < 0 ? '-' : '';

        return $sign.'Rp'.number_format(abs($value), 0, ',', '.');
    }
}
