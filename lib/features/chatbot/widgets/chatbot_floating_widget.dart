import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;

import '../providers/chatbot_provider.dart';
import '../screens/chatbot_screen.dart';
import '../services/chatbot_service.dart';

const _chatbotRobotAsset =
    'assets/images/chatbot/Friendly Posyandu Health Robot.png';

class ChatbotFloatingWidget extends StatelessWidget {
  const ChatbotFloatingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChatbotProvider?>();
    if (provider != null) {
      return const _ChatbotFloatingContent();
    }

    return ChangeNotifierProvider(
      create: (_) => ChatbotProvider(service: ChatbotService(dio: Dio())),
      child: const _ChatbotFloatingContent(),
    );
  }
}

class _ChatbotFloatingContent extends StatefulWidget {
  const _ChatbotFloatingContent();

  @override
  State<_ChatbotFloatingContent> createState() =>
      _ChatbotFloatingContentState();
}

class _ChatbotFloatingContentState extends State<_ChatbotFloatingContent> {
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ChatbotProvider?>();
      if (provider == null) return;
      provider.load();
      provider.startPolling();
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.sizeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : media.width;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : media.height;
        final panelWidth = (width - 24).clamp(0.0, 380.0).toDouble();
        final availableHeight = math.max(0.0, height - 84.0);
        final panelHeight = math.min(
          620.0,
          math.min(height * .72, availableHeight),
        );

        return Align(
          alignment: Alignment.bottomRight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Offstage(
                offstage: !_isExpanded,
                child: SizedBox(
                  width: panelWidth,
                  height: panelHeight,
                  child: ChatbotScreen(embedded: true, onClose: _closePanel),
                ),
              ),
              const SizedBox(height: 12),
              _buildButton(),
            ],
          ),
        );
      },
    );
  }

  void _closePanel() {
    if (mounted) setState(() => _isExpanded = false);
  }

  Widget _buildButton() {
    return Consumer<ChatbotProvider?>(
      builder: (context, provider, _) {
        final hasConsultation =
            provider?.contact.hasActiveConsultation ?? false;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            FloatingActionButton(
              heroTag: 'orang-tua-chatbot',
              backgroundColor: const Color(0xFF155DFC),
              foregroundColor: Colors.white,
              elevation: 5,
              shape: const CircleBorder(),
              tooltip: _isExpanded
                  ? 'Tutup Asisten Posyandu-In'
                  : 'Buka Asisten Posyandu-In',
              onPressed: () => setState(() => _isExpanded = !_isExpanded),
              child: _isExpanded
                  ? const Icon(Icons.keyboard_arrow_down_rounded)
                  : Padding(
                      padding: const EdgeInsets.all(8),
                      child: ClipOval(
                        child: Image.asset(
                          _chatbotRobotAsset,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
            ),
            if (hasConsultation)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
