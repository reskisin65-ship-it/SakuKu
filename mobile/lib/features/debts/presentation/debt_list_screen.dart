import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/debt_models.dart';
import '../data/debt_repository.dart';

class DebtListScreen extends StatefulWidget {
  const DebtListScreen({super.key, required this.token, this.repository});

  final String token;
  final DebtRepository? repository;

  @override
  State<DebtListScreen> createState() => _DebtListScreenState();
}

class _DebtListScreenState extends State<DebtListScreen> {
  late final DebtRepository _repository;

  bool _loading = true;
  String? _error;
  String _typeFilter = ''; // '', 'utang', 'piutang'
  DebtSummary _summary = const DebtSummary();
  List<DebtItem> _debts = const [];

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DebtRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repository.fetchDebts(
        widget.token,
        type: _typeFilter.isEmpty ? null : _typeFilter,
      );
      if (!mounted) return;
      setState(() {
        _summary = result.summary;
        _debts = result.debts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openDebtForm({DebtItem? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.extraLarge),
        ),
      ),
      builder: (ctx) => _DebtFormSheet(
        token: widget.token,
        repository: _repository,
        existing: existing,
      ),
    );
    if (saved == true) {
      _loadData();
    }
  }

  Future<void> _openInstallmentDialog(DebtItem debt) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppPalette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              title: Text(
                debt.isUtang ? 'Bayar Cicilan Utang' : 'Terima Cicilan Piutang',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${debt.personName} • Sisa: ${formatRupiah(debt.remainingAmount)}',
                      style: const TextStyle(
                        color: AppPalette.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Pembayaran (Rp)',
                        hintText: 'Maks ${debt.remainingAmount.round()}',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.small),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal Bayar',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.small,
                            ),
                          ),
                        ),
                        child: Text(_formatIsoDate(selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      decoration: InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        hintText: 'Misal: Transfer BCA tahap 1',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.small),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.primary,
                  ),
                  onPressed: () async {
                    final parsed = double.tryParse(
                      amountController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
                    );
                    if (parsed == null ||
                        parsed <= 0 ||
                        parsed > debt.remainingAmount) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Masukkan nominal antara Rp1 sampai ${formatRupiah(debt.remainingAmount)}',
                          ),
                        ),
                      );
                      return;
                    }
                    try {
                      await _repository.payInstallment(
                        widget.token,
                        debt.id,
                        amount: parsed,
                        paymentDate: _formatIsoDate(selectedDate),
                        note: noteController.text.trim(),
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }
                  },
                  child: const Text('Simpan Cicilan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (submitted == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembayaran cicilan berhasil dicatat.')),
        );
      }
      _loadData();
    }
  }

  Future<void> _settleDebt(DebtItem debt) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Lunas?'),
        content: Text(
          'Lunasi sisa ${formatRupiah(debt.remainingAmount)} untuk ${debt.personName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppPalette.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tandai Lunas'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _repository.settleDebt(widget.token, debt.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan berhasil ditandai lunas.')),
        );
      }
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _deleteDebt(DebtItem debt) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text('Hapus catatan ${debt.type} dengan ${debt.personName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppPalette.roseInk),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _repository.deleteDebt(widget.token, debt.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan berhasil dihapus.')),
        );
      }
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  String _formatIsoDate(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FinanceAppBar(title: 'Utang & Piutang'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppPalette.darkInk,
        foregroundColor: Colors.white,
        onPressed: () => _openDebtForm(),
        icon: const Icon(Icons.add),
        label: const Text('Catat Baru'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            _buildSummaryCards(),
            const SizedBox(height: 16),
            _buildFilterChips(),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppPalette.rose,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(color: AppPalette.roseInk),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _loadData,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              )
            else if (_debts.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  border: Border.all(color: AppPalette.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.handshake_outlined,
                      size: 42,
                      color: AppPalette.muted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Belum ada catatan utang atau piutang',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tekan tombol + Catat Baru untuk mencatat pinjaman atau tagihanmu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppPalette.muted, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ..._debts.map(_buildDebtCard),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFD9DD), Color(0xFFFFEEF2)],
              ),
              borderRadius: BorderRadius.circular(AppRadius.large),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.pinkBlock.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sisa Utang Saya',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah(_summary.sisaUtang),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.roseInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Total: ${formatRupiah(_summary.totalUtang)}',
                  style: const TextStyle(fontSize: 11, color: AppPalette.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFC8F5E3), Color(0xFFE6FFF5)],
              ),
              borderRadius: BorderRadius.circular(AppRadius.large),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.tealBlock.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sisa Piutang (Tagihan)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.mintInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah(_summary.sisaPiutang),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.mintInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Total: ${formatRupiah(_summary.totalPiutang)}',
                  style: const TextStyle(fontSize: 11, color: AppPalette.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    final options = <({String label, String value})>[
      (label: 'Semua', value: ''),
      (label: 'Utang (Dipinjam)', value: 'utang'),
      (label: 'Piutang (Dipinjamkan)', value: 'piutang'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          final selected = _typeFilter == opt.value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(opt.label),
              selected: selected,
              selectedColor: AppPalette.darkInk,
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppPalette.ink,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) {
                setState(() => _typeFilter = opt.value);
                _loadData();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDebtCard(DebtItem debt) {
    final badgeColor = debt.isLunas
        ? AppPalette.mint
        : (debt.status == 'cicilan' ? AppPalette.peach : AppPalette.rose);
    final badgeTextColor = debt.isLunas
        ? AppPalette.mintInk
        : (debt.status == 'cicilan' ? AppPalette.peachInk : AppPalette.roseInk);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.large),
        border: Border.all(color: AppPalette.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7FB2E5).withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: debt.isUtang ? AppPalette.pink : AppPalette.blue,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  debt.isUtang ? 'UTANG' : 'PIUTANG',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: debt.isUtang
                        ? AppPalette.roseInk
                        : AppPalette.blueInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  debt.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeTextColor,
                  ),
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') _openDebtForm(existing: debt);
                  if (action == 'delete') _deleteDebt(debt);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit Catatan')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            debt.personName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          if (debt.note != null && debt.note!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              debt.note!,
              style: const TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sisa: ${formatRupiah(debt.remainingAmount)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                'Total: ${formatRupiah(debt.amount)}',
                style: const TextStyle(color: AppPalette.muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: debt.progress,
              minHeight: 7,
              backgroundColor: AppPalette.surfaceHigh,
              color: debt.isLunas ? AppPalette.primary : AppPalette.orangeBlock,
            ),
          ),
          if (debt.dueDate != null && debt.dueDate!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 15,
                  color: AppPalette.muted,
                ),
                const SizedBox(width: 4),
                Text(
                  'Jatuh tempo: ${debt.dueDate}',
                  style: const TextStyle(fontSize: 12, color: AppPalette.muted),
                ),
              ],
            ),
          ],
          if (!debt.isLunas) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openInstallmentDialog(debt),
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: const Text('Bayar Cicilan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.primary,
                    ),
                    onPressed: () => _settleDebt(debt),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Tandai Lunas'),
                  ),
                ),
              ],
            ),
          ],
          if (debt.payments.isNotEmpty) ...[
            const Divider(height: 20),
            const Text(
              'Riwayat Pembayaran:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            ...debt.payments.map(
              (p) => Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${p.paymentDate ?? '-'} ${p.note != null && p.note!.isNotEmpty ? '(${p.note})' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppPalette.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      formatRupiah(p.amount),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DebtFormSheet extends StatefulWidget {
  const _DebtFormSheet({
    required this.token,
    required this.repository,
    this.existing,
  });

  final String token;
  final DebtRepository repository;
  final DebtItem? existing;

  @override
  State<_DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends State<_DebtFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _type;
  late final TextEditingController _personController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  DateTime? _dueDate;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? 'utang';
    _personController = TextEditingController(text: e?.personName ?? '');
    _amountController = TextEditingController(
      text: e != null ? e.amount.round().toString() : '',
    );
    _noteController = TextEditingController(text: e?.note ?? '');
    if (e?.dueDate != null && e!.dueDate!.isNotEmpty) {
      _dueDate = DateTime.tryParse(e.dueDate!);
    }
  }

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(
      _amountController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    if (amount == null || amount <= 0) return;

    setState(() => _submitting = true);
    try {
      final dueStr = _dueDate == null
          ? null
          : '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}';

      if (widget.existing == null) {
        await widget.repository.createDebt(
          widget.token,
          type: _type,
          personName: _personController.text.trim(),
          amount: amount,
          dueDate: dueStr,
          note: _noteController.text.trim(),
        );
      } else {
        await widget.repository.updateDebt(
          widget.token,
          widget.existing!.id,
          type: _type,
          personName: _personController.text.trim(),
          amount: amount,
          dueDate: dueStr,
          note: _noteController.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AestheticFormHeader(
                icon: Icons.handshake_rounded,
                title: widget.existing == null
                    ? 'Catat Utang / Piutang'
                    : 'Edit Catatan',
                subtitle: _type == 'utang'
                    ? 'Uang yang kamu pinjam, biar tidak lupa membayarnya.'
                    : 'Uang yang kamu pinjamkan, biar gampang menagihnya.',
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'utang',
                    label: Text('Utang'),
                    icon: Icon(Icons.arrow_downward_rounded),
                  ),
                  ButtonSegment(
                    value: 'piutang',
                    label: Text('Piutang'),
                    icon: Icon(Icons.arrow_upward_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (val) => setState(() => _type = val.first),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _personController,
                decoration: aestheticFieldDecoration(
                  label: 'Nama Pihak',
                  hint: 'Contoh: Budi Santoso',
                  icon: Icons.person_rounded,
                  iconColor: AppPalette.pinkBlock,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama pihak wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: aestheticFieldDecoration(
                  label: 'Nominal (Rp)',
                  hint: 'Contoh: 250000',
                  icon: Icons.payments_rounded,
                  iconColor: AppPalette.orangeBlock,
                ),
                validator: (v) {
                  final n = double.tryParse(
                    (v ?? '').replaceAll(RegExp(r'[^0-9.]'), ''),
                  );
                  if (n == null || n <= 0) return 'Nominal harus lebih dari 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        _dueDate ?? DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _dueDate = picked);
                },
                child: InputDecorator(
                  decoration: aestheticFieldDecoration(
                    label: 'Jatuh Tempo (Opsional)',
                    icon: Icons.event_rounded,
                    iconColor: AppPalette.lavender,
                    suffixIcon: _dueDate != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _dueDate = null),
                          )
                        : const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    _dueDate == null
                        ? 'Pilih tanggal jatuh tempo'
                        : '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: aestheticFieldDecoration(
                  label: 'Catatan (Opsional)',
                  hint: 'Keterangan pinjaman',
                  icon: Icons.notes_rounded,
                  iconColor: AppPalette.tealBlock,
                ),
              ),
              const SizedBox(height: 18),
              GradientSubmitButton(
                label: 'Simpan Catatan',
                loading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
