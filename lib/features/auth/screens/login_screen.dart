// lib/features/auth/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../models/auth_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Orang Tua menjadi role awal karena ini adalah alur login utama aplikasi
  // mobile pada tahap ini. Role lain tetap tersedia melalui tab.
  int _selectedRole = 2;

  PosyanduItem? _selectedPosyandu;
  final _kaderPassCtrl = TextEditingController();
  bool _kaderObscure = true;
  final _kaderFormKey = GlobalKey<FormState>();

  final _bidanUserCtrl = TextEditingController();
  final _bidanPassCtrl = TextEditingController();
  bool _bidanObscure = true;
  final _bidanFormKey = GlobalKey<FormState>();

  final _ortuNikCtrl = TextEditingController();
  DateTime? _selectedDate;
  final _ortuFormKey = GlobalKey<FormState>();

  static const Color _primary = Color(0xFF2563EB);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textGrey = Color(0xFF64748B);
  static const Color _inputBg = Color(0xFFF1F5F9);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void dispose() {
    _kaderPassCtrl.dispose();
    _bidanUserCtrl.dispose();
    _bidanPassCtrl.dispose();
    _ortuNikCtrl.dispose();
    super.dispose();
  }

  void _pilihRole(int role) {
    context.read<AuthProvider>().clearError();
    setState(() => _selectedRole = role);
    if (role == 0) {
      context.read<AuthProvider>().loadPosyanduList();
    }
  }

  String get _tglFormatted {
    if (_selectedDate == null) return '';
    return '${_selectedDate!.year}-'
        '${_selectedDate!.month.toString().padLeft(2, '0')}-'
        '${_selectedDate!.day.toString().padLeft(2, '0')}';
  }

  String get _tglDisplay {
    if (_selectedDate == null) return 'Pilih tanggal lahir anak';
    return '${_selectedDate!.day.toString().padLeft(2, '0')}/'
        '${_selectedDate!.month.toString().padLeft(2, '0')}/'
        '${_selectedDate!.year}';
  }

  Future<DateTime?> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
    return picked;
  }

  Future<void> _loginKader() async {
    if (!_kaderFormKey.currentState!.validate()) return;
    if (_selectedPosyandu == null) {
      _showError('Pilih posyandu terlebih dahulu');
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginKader(
      idPosyandu: _selectedPosyandu!.idPosyandu,
      passwordKader: _kaderPassCtrl.text.trim(),
    );
    if (mounted) {
      if (ok) {
        context.go('/dashboard/kader');
      }
    }
  }

  Future<void> _loginBidan() async {
    if (!_bidanFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginBidan(
      username: _bidanUserCtrl.text.trim(),
      password: _bidanPassCtrl.text.trim(),
    );
    if (mounted) {
      if (ok) {
        context.go('/dashboard/bidan');
      }
    }
  }

  Future<void> _loginOrtu() async {
    if (!_ortuFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginOrangTua(
      nikAnak: _ortuNikCtrl.text.trim(),
      tglLahir: _tglFormatted,
    );
    if (mounted) {
      if (ok) {
        context.go('/dashboard/ortu');
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFDC3545),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Posyandu-In',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: _primary,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sistem Posyandu Kabupaten Indramayu',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _textGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  _buildFormLogin(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormLogin() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRoleTabs(),
          const SizedBox(height: 20),
          Text(
            'Login ${_selectedRole == 0
                ? 'Posyandu'
                : _selectedRole == 1
                ? 'Bidan'
                : 'Orang Tua'}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _getSubtitle(),
            style: const TextStyle(fontSize: 13, color: _textGrey),
          ),
          const SizedBox(height: 20),
          if (_selectedRole == 0) _formKader(),
          if (_selectedRole == 1) _formBidan(),
          if (_selectedRole == 2) _formOrtu(),
        ],
      ),
    );
  }

  Widget _buildRoleTabs() {
    const labels = ['Bidan', 'Posyandu', 'Orang Tua'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: _roleTab(
                index: index,
                label: labels[index],
                selected:
                    _selectedRole ==
                    (index == 0
                        ? 1
                        : index == 1
                        ? 0
                        : 2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _roleTab({
    required int index,
    required String label,
    required bool selected,
  }) {
    final role = index == 0
        ? 1
        : index == 1
        ? 0
        : 2;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: () => _pilihRole(role),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? _primary : _textGrey,
            ),
          ),
        ),
      ),
    );
  }

  String _getSubtitle() {
    return switch (_selectedRole) {
      0 => 'Pilih posyandu dan masukkan password',
      1 => 'Masukkan username dan password',
      _ => 'Masukkan NIK anak dan tanggal lahir',
    };
  }

  Widget _formKader() {
    return Consumer<AuthProvider>(
      builder: (_, auth, _) => Form(
        key: _kaderFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Posyandu',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            auth.posyanduLoading
                ? _loadingBox()
                : auth.posyanduList.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.posyanduError ?? 'Daftar Posyandu belum tersedia.',
                        style: const TextStyle(
                          color: Color(0xFFDC3545),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: auth.posyanduLoading
                            ? null
                            : auth.loadPosyanduList,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Muat ulang daftar Posyandu'),
                      ),
                    ],
                  )
                : DropdownButtonFormField<PosyanduItem>(
                    initialValue: _selectedPosyandu,
                    hint: const Text(
                      'Pilih posyandu',
                      style: TextStyle(fontSize: 14, color: _textGrey),
                    ),
                    items: auth.posyanduList
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              p.namaPosyandu,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedPosyandu = v),
                    validator: (v) => v == null ? 'Pilih posyandu' : null,
                    decoration: _inputDeco(),
                    dropdownColor: Colors.white,
                    isExpanded: true,
                    // Buka dropdown ke atas agar tidak menutupi password
                    menuMaxHeight: 200,
                  ),
            const SizedBox(height: 16),
            const Text(
              'Password',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _kaderPassCtrl,
              obscureText: _kaderObscure,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
              decoration: _inputDeco(
                hint: 'Masukkan password',
                suffix: _toggleObscure(
                  _kaderObscure,
                  () => setState(() => _kaderObscure = !_kaderObscure),
                ),
              ),
            ),
            if (auth.errorMessage != null) ...[
              const SizedBox(height: 16),
              _buildAuthError(auth.errorMessage!),
            ],
            const SizedBox(height: 24),
            _submitButton('Masuk', auth.isLoading, _loginKader),
          ],
        ),
      ),
    );
  }

  Widget _formBidan() {
    return Consumer<AuthProvider>(
      builder: (_, auth, _) => Form(
        key: _bidanFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Username',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _bidanUserCtrl,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Username wajib diisi' : null,
              decoration: _inputDeco(hint: 'Masukkan username'),
            ),
            const SizedBox(height: 14),
            const Text(
              'Password',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _bidanPassCtrl,
              obscureText: _bidanObscure,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
              decoration: _inputDeco(
                hint: 'Masukkan password',
                suffix: _toggleObscure(
                  _bidanObscure,
                  () => setState(() => _bidanObscure = !_bidanObscure),
                ),
              ),
            ),
            if (auth.errorMessage != null) ...[
              const SizedBox(height: 16),
              _buildAuthError(auth.errorMessage!),
            ],
            const SizedBox(height: 24),
            _submitButton('Masuk', auth.isLoading, _loginBidan),
          ],
        ),
      ),
    );
  }

  Widget _formOrtu() {
    return Consumer<AuthProvider>(
      builder: (_, auth, _) => Form(
        key: _ortuFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'NIK Anak',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _ortuNikCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 16,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'NIK anak wajib diisi.';
                if (value.length != 16) {
                  return 'NIK anak harus terdiri dari 16 digit.';
                }
                return null;
              },
              decoration: _inputDeco(
                hint: 'Masukkan NIK anak',
              ).copyWith(counterText: ''),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tanggal Lahir Anak',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            FormField<DateTime>(
              initialValue: _selectedDate,
              validator: (_) => _selectedDate == null
                  ? 'Tanggal lahir anak wajib diisi.'
                  : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () async {
                      final picked = await _pickDate();
                      if (picked != null) field.didChange(picked);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: field.hasError
                                ? const Color(0xFFDC3545)
                                : _border,
                            width: field.hasError ? 1.5 : 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: _textGrey,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _tglDisplay,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: _selectedDate == null
                                    ? _textGrey
                                    : _textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (field.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        field.errorText!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFDC3545),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (auth.errorMessage != null) ...[
              const SizedBox(height: 16),
              _buildAuthError(auth.errorMessage!),
            ],
            const SizedBox(height: 24),
            _submitButton('Masuk', auth.isLoading, _loginOrtu),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F64748B),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  InputDecoration _inputDeco({String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: _textGrey),
      filled: false,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      border: const UnderlineInputBorder(
        borderSide: BorderSide(color: _border),
      ),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: _primary, width: 2),
      ),
      errorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFDC3545)),
      ),
      focusedErrorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFDC3545), width: 2),
      ),
    );
  }

  Widget _buildAuthError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFFB91C1C),
          height: 1.3,
        ),
      ),
    );
  }

  Widget _toggleObscure(bool obscure, VoidCallback onTap) {
    return IconButton(
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: _textGrey,
        size: 20,
      ),
      onPressed: onTap,
    );
  }

  Widget _loadingBox() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: _inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: _primary),
        ),
      ),
    );
  }

  Widget _submitButton(String label, bool loading, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          elevation: 6,
          shadowColor: const Color(0x332563EB),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
