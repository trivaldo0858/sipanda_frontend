import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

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

class _ChatbotFloatingContentState extends State<_ChatbotFloatingContent>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late final AnimationController _animationController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ChatbotProvider?>();
      if (provider == null) return;
      provider.load();
      provider.startPolling();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _closePanel() {
    if (!mounted) return;
    setState(() {
      _isExpanded = false;
      _animationController.reverse();
    });
  }

  void _togglePanel() {
    if (!mounted) return;
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        final provider = context.read<ChatbotProvider?>();
        if (provider != null) {
          provider.resetFreshStart();
        }
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final bottomInset = media.padding.bottom.clamp(0.0, 24.0);
    final viewInsets = media.viewInsets.bottom.clamp(0.0, 24.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : size.width;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : size.height;

        final panelWidth = (width - 24).clamp(0.0, 380.0).toDouble();
        final availableHeight = math.max(0.0, height - 84.0 - viewInsets);
        final panelHeight = math.min(
          620.0,
          math.min(height * 0.72, availableHeight),
        );

        return SafeArea(
          bottom: false,
          child: Stack(
            children: [
              // Backdrop gelap + blur saat panel dibuka
              if (_isExpanded)
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Panel chatbot sebagai overlay dengan animasi transisi ringan
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: _fadeAnimation,
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: child,
                          ),
                        );
                      },
                      child: _isExpanded
                          ? SizedBox(
                              key: const ValueKey('chatbot-panel'),
                              width: panelWidth,
                              height: panelHeight,
                              child: ChatbotScreen(
                                embedded: true,
                                onClose: _closePanel,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 12),
                    // Tombol floating bulat di kanan bawah, tidak menutupi Bottom Nav
                    Padding(
                      padding: EdgeInsets.only(
                        right: 12,
                        bottom: 12 + bottomInset + viewInsets,
                      ),
                      child: _buildButton(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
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
              elevation: 6,
              shape: const CircleBorder(),
              tooltip: _isExpanded
                  ? 'Tutup Asisten Posyandu-In'
                  : 'Buka Asisten Posyandu-In',
              onPressed: _togglePanel,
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
