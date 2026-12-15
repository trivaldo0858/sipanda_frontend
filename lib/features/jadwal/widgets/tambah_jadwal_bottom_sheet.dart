import 'package:flutter/material.dart';

typedef OnSaveJadwal =
    Future<bool> Function(DateTime tanggal, String lokasi, String? keterangan);

class TambahJadwalBottomSheet extends StatefulWidget {
  const TambahJadwalBottomSheet({
    super.key,
    required this.onSave,
    this.initialDate,
    this.initialLocation = '',
    this.initialKeterangan,
    this.title = 'Tambah Jadwal Baru',
    this.saveButtonLabel = 'Simpan Jadwal',
  });

  final OnSaveJadwal onSave;
  final DateTime? initialDate;
  final String initialLocation;
  final String? initialKeterangan;
  final String title;
  final String saveButtonLabel;

  @override
  State<TambahJadwalBottomSheet> createState() =>
      _TambahJadwalBottomSheetState();
}

class _TambahJadwalBottomSheetState extends State<TambahJadwalBottomSheet> {
  static const Color _blue = Color(0xFF2563EB);
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);

  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  late DateTime? _date;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate == null
        ? DateUtils.dateOnly(DateTime.now())
        : DateUtils.dateOnly(widget.initialDate!);
    _dateController.text = _formatDate(_date!);
    _locationController.text = widget.initialLocation;
    _notesController.text = widget.initialKeterangan ?? '';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date!,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _blue)),
        child: child!,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _date = DateUtils.dateOnly(selected);
      _dateController.text = _formatDate(_date!);
    });
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final saved = await widget.onSave(
        _date!,
        _locationController.text.trim(),
        _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (saved && mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + keyboardInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: _isSaving ? null : () => Navigator.pop(context),
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close, color: _muted),
                ),
              ),
              const Text(
                'AGENDA BARU',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Masukkan tanggal, lokasi, dan agenda kegiatan.',
                style: TextStyle(fontSize: 13, color: _muted),
              ),
              const SizedBox(height: 20),
              _fieldLabel('Tanggal kegiatan'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _dateController,
                readOnly: true,
                onTap: _isSaving ? null : _pickDate,
                decoration: _inputDecoration(
                  hint: 'dd/MM/yyyy',
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    color: _muted,
                    size: 20,
                  ),
                ),
                validator: (_) =>
                    _date == null ? 'Tanggal kegiatan wajib dipilih' : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Lokasi kegiatan'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(hint: 'Contoh: Balai RW'),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Lokasi kegiatan wajib diisi',
              ),
              const SizedBox(height: 16),
              const Text(
                'Agenda / keterangan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                enabled: !_isSaving,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  hint: 'Tuliskan jenis pelayanan atau kegiatan...',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Penanggung jawab otomatis dicatat sesuai akun yang menyimpan jadwal.',
                style: TextStyle(fontSize: 12, color: _muted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _muted,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: _blue,
                          disabledBackgroundColor: _blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          _isSaving ? 'Menyimpan' : widget.saveButtonLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text.rich(
    TextSpan(
      text: '$label ',
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
      children: const [
        TextSpan(
          text: '*',
          style: TextStyle(color: Colors.red),
        ),
      ],
    ),
  );

  InputDecoration _inputDecoration({
    required String hint,
    Widget? suffixIcon,
  }) => InputDecoration(
    hintText: hint,
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _blue, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red),
    ),
  );
}
