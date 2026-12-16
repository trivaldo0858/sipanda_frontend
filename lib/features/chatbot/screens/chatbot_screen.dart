import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/chatbot_model.dart';
import '../providers/chatbot_provider.dart';

const _chatbotRobotAsset =
    'assets/images/chatbot/Friendly Posyandu Health Robot.png';

String _formatChatTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month}/${local.year} $hour:$minute';
}

class _ChatbotAvatar extends StatelessWidget {
  final double size;
  final Color? backgroundColor;

  const _ChatbotAvatar({required this.size, this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: backgroundColor ?? const Color(0xFFEAF2FF),
      child: ClipOval(
        child: Image.asset(
          _chatbotRobotAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class ChatbotScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onClose;

  const ChatbotScreen({super.key, this.embedded = false, this.onClose});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _imagePicker = ImagePicker();
  final _messageKeys = <int, GlobalKey>{};
  XFile? _pendingImage;
  bool _isUploading = false;
  int _lastRenderedMessageCount = -1;

  static const _primary = Color(0xFF155DFC);
  static const _textDark = Color(0xFF172B4D);
  static const _textGrey = Color(0xFF64748B);
  static const _background = Color(0xFFF4F6FB);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ChatbotProvider>();
      provider.load();
      provider.startPolling();
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conversationBody = _buildConversationBody();
    if (widget.embedded) {
      return _buildEmbeddedPanel(conversationBody);
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        leadingWidth: 52,
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: _ChatbotAvatar(size: 32),
        ),
        titleSpacing: 0,
        title: Consumer<ChatbotProvider>(
          builder: (context, provider, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Asisten Posyandu-In'),
              Text(
                provider.childName == null
                    ? 'Informasi kesehatan anak'
                    : 'Untuk ${provider.childName}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: _textGrey,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat percakapan',
            onPressed: () => _showHistory(context),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'Cari riwayat',
            onPressed: () => _showSearch(context),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: conversationBody,
    );
  }

  Widget _buildConversationBody() {
    return Consumer<ChatbotProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.messages.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.status == ChatbotStatus.error &&
            provider.messages.isEmpty) {
          return _ErrorState(
            message: provider.errorMessage,
            onRetry: () => provider.load(force: true),
          );
        }

        return Column(
          children: [
            _buildConsultationBanner(context, provider),
            Expanded(child: _buildMessages(provider)),
            if (provider.errorMessage != null) _buildErrorMessage(provider),
            _buildComposer(context, provider),
          ],
        );
      },
    );
  }

  Widget _buildEmbeddedPanel(Widget body) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(20),
      elevation: 10,
      child: Column(
        children: [
          _buildEmbeddedHeader(),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildEmbeddedHeader() {
    return Consumer<ChatbotProvider>(
      builder: (context, provider, _) {
        final consultation = provider.contact.activeStatus;
        final status = consultation == 'sedang_dilayani'
            ? 'Live Chat Bidan aktif'
            : consultation == 'menunggu'
            ? 'Menunggu Bidan'
            : 'Informasi kesehatan anak';

        return Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: const BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            children: [
              const _ChatbotAvatar(size: 38, backgroundColor: Colors.white24),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Asisten Posyandu-In',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      status,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Riwayat percakapan',
                onPressed: () => _showHistory(context),
                icon: const Icon(Icons.history_rounded, color: Colors.white),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: const EdgeInsets.all(6),
              ),
              IconButton(
                tooltip: 'Cari riwayat',
                onPressed: () => _showSearch(context),
                icon: const Icon(Icons.search_rounded, color: Colors.white),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: const EdgeInsets.all(6),
              ),
              IconButton(
                tooltip: 'Tutup Chatbot',
                onPressed: widget.onClose,
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: const EdgeInsets.all(6),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessages(ChatbotProvider provider) {
    if (provider.messages.isEmpty || provider.freshStart) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            const _ChatbotAvatar(size: 104),
            const SizedBox(height: 16),
            Text(
              provider.greeting,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ada yang ingin Ayah/Bunda tanyakan tentang kesehatan dan tumbuh kembang anak?',
              textAlign: TextAlign.center,
              style: TextStyle(color: _textGrey, height: 1.45),
            ),
            const SizedBox(height: 22),
            _buildQuickQuestions(provider),
            const SizedBox(height: 18),
            _buildHistoryPreview(provider),
            const SizedBox(height: 18),
            _buildConsultationSection(provider),
          ],
        ),
      );
    }

    final showTyping =
        provider.isSending &&
        provider.contact.activeStatus != 'sedang_dilayani';

    if (_lastRenderedMessageCount != provider.messages.length) {
      final stickToBottom =
          !_scrollController.hasClients ||
          _scrollController.position.maxScrollExtent -
                  _scrollController.position.pixels <=
              80;
      _lastRenderedMessageCount = provider.messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !stickToBottom || !_scrollController.hasClients) {
          return;
        }
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: provider.messages.length + (showTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (showTyping && index == provider.messages.length) {
          return const _TypingBubble();
        }
        final message = provider.messages[index];
        final key = _messageKeys.putIfAbsent(message.id, GlobalKey.new);
        return KeyedSubtree(
          key: key,
          child: _MessageBubble(message: message),
        );
      },
    );
  }

  Widget _buildQuickQuestions(ChatbotProvider provider) {
    if (provider.quickQuestions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Pertanyaan cepat',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...provider.quickQuestions.map(
          (question) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _send(question),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD9E5FF)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: _primary,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          question,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textDark,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: _primary,
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryPreview(ChatbotProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE3EBFF)),
      ),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, color: _primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              provider.messages.isEmpty
                  ? 'Riwayat percakapan akan tampil di sini.'
                  : 'Lihat kembali pertanyaan dan jawaban sebelumnya.',
              style: const TextStyle(
                fontSize: 12,
                color: _textGrey,
                height: 1.35,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _showHistory(context),
            child: const Text('Buka'),
          ),
        ],
      ),
    );
  }

  Widget _buildConsultationSection(ChatbotProvider provider) {
    final status = provider.contact.activeStatus;
    final waiting = status == 'menunggu';
    final serving = status == 'sedang_dilayani';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EBFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                color: Color(0xFF155DFC),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Konsultasi Bidan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _consultationStatusText(provider),
                      style: const TextStyle(
                        fontSize: 12,
                        color: _textGrey,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (serving) ...[
            _buildConsultationActionButton(
              onPressed: () => _confirmEnd(context, provider),
              label: 'Selesai Konsultasi',
              icon: Icons.call_end_rounded,
              color: const Color(0xFFB42318),
            ),
          ] else if (waiting) ...[
            _buildConsultationActionButton(
              onPressed: () => provider.cancelConsultation(),
              label: 'Batalkan Konsultasi',
              icon: Icons.cancel_rounded,
              color: const Color(0xFFB42318),
            ),
            const SizedBox(height: 8),
            const Text(
              'Permintaan konsultasi akan dibatalkan otomatis setelah 15 menit jika belum diterima Bidan.',
              style: TextStyle(fontSize: 11, color: _textGrey, height: 1.3),
            ),
          ] else ...[
            if (provider.contact.active) ...[
              _buildConsultationActionButton(
                onPressed: () => provider.requestConsultation(),
                label: 'Hubungi Bidan',
                icon: Icons.support_agent_rounded,
                color: const Color(0xFF155DFC),
              ),
            ] else ...[
              _buildConsultationActionButton(
                onPressed: () => provider.requestConsultation(),
                label: 'Hubungi Bidan',
                icon: Icons.support_agent_rounded,
                color: const Color(0xFF155DFC),
              ),
              const SizedBox(height: 8),
              if (provider.contact.nextSchedule != null) ...[
                Text(
                  'Jadwal pelayanan berikutnya: ${provider.contact.nextSchedule}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: _textGrey,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  String _consultationStatusText(ChatbotProvider provider) {
    final status = provider.contact.activeStatus;
    if (status == 'sedang_dilayani') {
      return 'Sedang dalam sesi Live Chat dengan Bidan.';
    }
    if (status == 'menunggu') {
      return 'Permintaan konsultasi sedang menunggu diterima Bidan.';
    }
    if (provider.contact.active) {
      return 'Layanan konsultasi Bidan tersedia.';
    }
    return 'Layanan konsultasi Bidan sedang tidak tersedia.';
  }

  Widget _buildConsultationActionButton({
    required VoidCallback onPressed,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildConsultationBanner(
    BuildContext context,
    ChatbotProvider provider,
  ) {
    final status = provider.contact.activeStatus;
    final waiting = status == 'menunggu';
    final serving = status == 'sedang_dilayani';

    if (!waiting && !serving && !provider.contact.active) {
      return const SizedBox.shrink();
    }

    final title = serving
        ? 'Live Chat dengan Bidan aktif'
        : waiting
        ? 'Menunggu Bidan menerima konsultasi'
        : 'Hubungi Bidan tersedia';
    final subtitle = serving
        ? 'Pesan Anda akan dikirim ke Bidan pendamping.'
        : waiting
        ? 'Permintaan akan dibatalkan otomatis setelah 15 menit.'
        : 'Konsultasikan keluhan anak pada jam pelayanan.';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: serving || waiting
            ? const Color(0xFFEAF2FF)
            : const Color(0xFFEAF8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: serving || waiting
              ? const Color(0xFFBFD3FF)
              : const Color(0xFFB7E4C7),
        ),
      ),
      child: Row(
        children: [
          Icon(
            serving
                ? Icons.support_agent_rounded
                : waiting
                ? Icons.hourglass_top_rounded
                : Icons.medical_services_outlined,
            color: _primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
              ],
            ),
          ),
          if (waiting)
            TextButton(
              onPressed: () => provider.cancelConsultation(),
              child: const Text('Batalkan'),
            )
          else if (serving)
            TextButton(
              onPressed: () => _confirmEnd(context, provider),
              child: const Text('Selesai'),
            )
          else
            TextButton(
              onPressed: () => provider.requestConsultation(),
              child: const Text('Hubungi'),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage(ChatbotProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              provider.errorMessage!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFB42318)),
            ),
          ),
          IconButton(
            onPressed: provider.clearError,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(BuildContext context, ChatbotProvider provider) {
    final serving = provider.contact.activeStatus == 'sedang_dilayani';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      bottom: false,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            8,
            10,
            10 + bottomInset.clamp(0.0, 24.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_pendingImage != null) _buildPendingImage(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (serving)
                    IconButton(
                      tooltip: 'Pilih foto',
                      onPressed: provider.isSending ? null : _pickImage,
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: _primary,
                      ),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      onSubmitted: (_) => _send(_inputController.text),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF4F7FC),
                        hintText: serving
                            ? 'Tulis pesan untuk Bidan...'
                            : 'Tulis pertanyaan...',
                        prefixIcon: Icon(
                          serving
                              ? Icons.support_agent_outlined
                              : Icons.chat_outlined,
                          color: _primary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: Color(0xFFBFD3FF),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Kirim',
                    style: IconButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: provider.isSending
                        ? null
                        : () => _send(_inputController.text),
                    icon: _isUploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPendingImage() {
    final image = _pendingImage;
    if (image == null) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        height: 76,
        width: 76,
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBFD3FF)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(File(image.path), fit: BoxFit.cover),
            Positioned(
              right: 2,
              top: 2,
              child: InkWell(
                onTap: _isUploading
                    ? null
                    : () => setState(() => _pendingImage = null),
                child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final provider = context.read<ChatbotProvider>();
    if (provider.contact.activeStatus != 'sedang_dilayani') {
      provider.showError(
        'Foto hanya dapat dikirim saat Live Chat Bidan aktif.',
      );
      return;
    }

    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;

      final bytes = await File(image.path).length();
      if (bytes > 5 * 1024 * 1024) {
        provider.showError('Ukuran foto maksimal 5 MB.');
        return;
      }

      final extension = image.path.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png'].contains(extension)) {
        provider.showError('Format foto harus JPG, JPEG, atau PNG.');
        return;
      }

      setState(() => _pendingImage = image);
      provider.clearError();
    } catch (_) {
      provider.showError('Foto tidak dapat dipilih. Silakan coba lagi.');
    }
  }

  Future<void> _send(String value) async {
    final text = value.trim();
    final image = _pendingImage;
    if (text.isEmpty && image == null) return;

    final provider = context.read<ChatbotProvider>();
    setState(() => _isUploading = image != null);
    final sent = await provider.sendMessage(text, photoPath: image?.path);
    if (!mounted) return;

    if (sent) {
      _inputController.clear();
      setState(() {
        _pendingImage = null;
        _isUploading = false;
      });
    } else {
      setState(() => _isUploading = false);
    }

    if (sent && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _confirmEnd(
    BuildContext context,
    ChatbotProvider provider,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Selesaikan konsultasi?'),
        content: const Text(
          'Anda masih dapat melanjutkan percakapan dengan Asisten Posyandu-In.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Selesaikan'),
          ),
        ],
      ),
    );
    if (confirm == true) await provider.endConsultation();
  }

  List<ChatMessage> _historyMessages(ChatbotProvider provider) {
    return provider.messages
        .where(
          (message) =>
              message.sender == 'orang_tua' &&
              (message.content?.trim().isNotEmpty ?? false),
        )
        .toList()
        .reversed
        .toList();
  }

  Future<void> _showHistory(BuildContext context) async {
    final provider = context.read<ChatbotProvider>();
    final messages = _historyMessages(provider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _HistorySheet(
        messages: messages,
        onSelect: (message) {
          Navigator.pop(context);
          context.read<ChatbotProvider>().markFreshStartComplete();
          _scrollToMessage(message.id);
        },
      ),
    );
  }

  void _scrollToMessage(int messageId) {
    final key = _messageKeys[messageId];
    final targetContext = key?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: 0.2,
    );
  }

  Future<void> _showSearch(BuildContext context) async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => ChangeNotifierProvider.value(
        value: context.read<ChatbotProvider>(),
        child: _SearchSheet(controller: controller),
      ),
    );
    controller.dispose();
  }
}

class _HistorySheet extends StatelessWidget {
  final List<ChatMessage> messages;
  final ValueChanged<ChatMessage> onSelect;

  const _HistorySheet({required this.messages, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat Percakapan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _ChatbotScreenState._textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pertanyaan sebelumnya dari percakapan anak yang sedang login.',
              style: TextStyle(
                fontSize: 12,
                color: _ChatbotScreenState._textGrey,
              ),
            ),
            const SizedBox(height: 12),
            if (messages.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada riwayat pertanyaan.',
                    style: TextStyle(color: _ChatbotScreenState._textGrey),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return Material(
                      color: const Color(0xFFF8FAFF),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onSelect(message),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: _ChatbotScreenState._primary,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message.content!.trim(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: _ChatbotScreenState._textDark,
                                        height: 1.3,
                                      ),
                                    ),
                                    if (message.createdAt != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        _formatChatTime(message.createdAt!),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _ChatbotScreenState._textGrey,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: _ChatbotScreenState._primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchSheet extends StatelessWidget {
  final TextEditingController controller;

  const _SearchSheet({required this.controller});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChatbotProvider>();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            onChanged: provider.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Cari isi percakapan...',
            ),
          ),
          const SizedBox(height: 12),
          if (provider.isSearching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            )
          else if (controller.text.trim().isNotEmpty &&
              provider.searchResults.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tidak ada pesan yang cocok.'),
            )
          else
            ...provider.searchResults
                .take(5)
                .map(
                  (message) => ListTile(
                    dense: true,
                    leading: Icon(
                      message.sender == 'orang_tua'
                          ? Icons.person_outline
                          : Icons.smart_toy_outlined,
                    ),
                    title: Text(
                      message.content ?? 'Lampiran',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(message.sender),
                  ),
                ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isParent = message.sender == 'orang_tua';
    final isBidan = message.sender == 'bidan';
    final background = isParent
        ? const Color(0xFF155DFC)
        : isBidan
        ? const Color(0xFFEAF8F0)
        : Colors.white;
    final foreground = isParent ? Colors.white : const Color(0xFF172B4D);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bubbleMaxWidth = (constraints.maxWidth * 0.78)
              .clamp(160.0, 340.0)
              .toDouble();

          return Row(
            mainAxisAlignment: isParent
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isParent) ...[
                isBidan
                    ? const CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(0xFFEAF8F0),
                        child: Icon(
                          Icons.support_agent_rounded,
                          color: Color(0xFF16794C),
                          size: 18,
                        ),
                      )
                    : const _ChatbotAvatar(size: 30),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: bubbleMaxWidth),
                  child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isParent ? 16 : 4),
                  bottomRight: Radius.circular(isParent ? 4 : 16),
                ),
                border: isParent
                    ? null
                    : Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isParent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        isBidan
                            ? 'Bidan'
                            : message.sender == 'sistem'
                            ? 'Sistem'
                            : 'Asisten Posyandu-In',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isBidan
                              ? const Color(0xFF16794C)
                              : const Color(0xFF155DFC),
                        ),
                      ),
                    ),
                  if (message.content != null && message.content!.isNotEmpty)
                    Text(
                      message.content!,
                      style: TextStyle(color: foreground, height: 1.35),
                    ),
                  for (final attachment in message.attachments)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '📎 ${attachment.fileName}',
                        style: TextStyle(
                          color: foreground,
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  if (message.sources.isNotEmpty && !isParent)
                    _Sources(sources: message.sources),
                ],
              ),
            ),
          ),
        ),
      ],
    );
        },
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Text(
          'Asisten sedang mengetik…',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 12,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

class _Sources extends StatelessWidget {
  final List<ChatSource> sources;

  const _Sources({required this.sources});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      dense: true,
      title: const Text(
        'Sumber informasi',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
      children: sources
          .map(
            (source) => Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '${source.title}${source.institution.isEmpty ? '' : ' — ${source.institution}'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String? message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              message ?? 'Gagal memuat percakapan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}
