import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sipanda_app/features/chatbot/models/chatbot_model.dart';
import 'package:sipanda_app/features/chatbot/providers/chatbot_provider.dart';
import 'package:sipanda_app/features/chatbot/services/chatbot_service.dart';
import 'package:sipanda_app/features/chatbot/widgets/chatbot_floating_widget.dart';

class _FakeChatbotService extends ChatbotService {
  _FakeChatbotService({this.parentInfo}) : super(dio: Dio());

  final ChatbotParentInfo? parentInfo;

  @override
  Future<ChatbotBootstrap> bootstrap() async => ChatbotBootstrap(
    messages: const [],
    contact: const ChatContact(),
    quickQuestions: const [],
  );

  @override
  Future<ChatbotPollResult> poll({required int after}) async =>
      ChatbotPollResult(messages: const [], hasUnread: false);

  @override
  Future<ChatbotParentInfo?> currentChildParentInfo() async => parentInfo;
}

void main() {
  test('sapaan chatbot memiliki fallback nama orang tua', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ChatbotProvider(
      service: _FakeChatbotService(
        parentInfo: const ChatbotParentInfo(motherName: 'SIPANDA'),
      ),
    );

    await provider.load();
    expect(provider.greeting, 'Halo, Bunda SIPANDA!');

    await provider.load(force: true);
    expect(provider.greeting, 'Halo, Bunda SIPANDA!');
    provider.dispose();

    final fatherProvider = ChatbotProvider(
      service: _FakeChatbotService(
        parentInfo: const ChatbotParentInfo(fatherName: 'SIPANDA'),
      ),
    );
    await fatherProvider.load();
    expect(fatherProvider.greeting, 'Halo, Ayah SIPANDA!');
    fatherProvider.dispose();

    final fallbackProvider = ChatbotProvider(service: _FakeChatbotService());
    await fallbackProvider.load();
    expect(fallbackProvider.greeting, 'Halo, Ayah/Bunda!');
    fallbackProvider.dispose();
  });

  testWidgets('floating chatbot dapat dibuka dan ditutup', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(320, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ChatbotProvider(
          service: _FakeChatbotService(
            parentInfo: const ChatbotParentInfo(
              motherName: 'Bunda SIPANDA',
              fatherName: 'Ayah SIPANDA',
            ),
          ),
        ),
        child: const MaterialApp(
          home: Scaffold(body: SizedBox.expand(child: ChatbotFloatingWidget())),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Buka Asisten Posyandu-In'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Buka Asisten Posyandu-In'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byTooltip('Tutup Asisten Posyandu-In'), findsOneWidget);
    expect(find.byTooltip('Tutup Chatbot'), findsOneWidget);
    expect(find.text('Halo, Ayah dan Bunda!'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Tutup Chatbot'));
    await tester.pump();

    expect(find.byTooltip('Buka Asisten Posyandu-In'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
