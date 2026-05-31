import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/services/ai_mechanic_service.dart';
import '../../../../core/localization/app_localizations.dart';
import '../bloc/home_cubit.dart';

class AiDiagnosticScreen extends StatefulWidget {
  const AiDiagnosticScreen({super.key});

  @override
  State<AiDiagnosticScreen> createState() => _AiDiagnosticScreenState();
}

class _AiDiagnosticScreenState extends State<AiDiagnosticScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = [];
  int? _selectedVehicleId;
  String? _selectedVehicleName;
  String _selectedLanguageCode = LanguageNotifier().value;
  bool _thinking = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _thinking = true;
    });
    _inputCtrl.clear();
    _scrollToBottom();

    try {
      final history = _messages
          .map((m) => {"role": m.isUser ? "user" : "model", "text": m.text})
          .toList();

      final reply = await sl<AiMechanicService>().diagnose(
        message: text,
        languageCode: _selectedLanguageCode,
        history: history,
        vehicleName: _selectedVehicleName,
      );

      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(text: reply, isUser: false));
          _thinking = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            _ChatMessage(text: 'System error. Try again.', isUser: false),
          );
          _thinking = false;
        });
      }
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('AI Virtual Mechanic', style: TextStyle(fontSize: 16)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          DropdownButton<String>(
            value: _selectedLanguageCode,
            underline: const SizedBox(),
            icon: const Icon(Icons.g_translate_outlined, color: Colors.black54, size: 20),
            items: const [
              DropdownMenuItem(value: 'en', child: Text(' EN ')),
              DropdownMenuItem(value: 'am', child: Text(' AM ')),
              DropdownMenuItem(value: 'om', child: Text(' OM ')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedLanguageCode = v;
                  // Clear history so Gemini starts fresh with the new language
                  _messages.clear();
                  _messages.add(_ChatMessage(
                    text: v == 'am' ? 'ቋንቋ ወደ አማርኛ ተቀይሯል። እንዴት ልርዳዎት?' 
                        : v == 'om' ? 'Afaan gara Oromoo jijjiirameera. Maal isin gargaaruu?'
                        : 'Language updated. How can I help?',
                    isUser: false,
                  ));
                });
                LanguageNotifier().setLanguage(v);
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          _buildVehicleSelector(),
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(AppDimensions.screenPadding),
                    itemCount: _messages.length + (_thinking ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length)
                        return _buildThinkingIndicator();
                      return _ChatBubble(message: _messages[i]);
                    },
                  ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildVehicleSelector() {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        if (state.vehicles.isEmpty) return const SizedBox();
        return Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(
                Icons.directions_car_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<int?>(
                  value: _selectedVehicleId,
                  isExpanded: true,
                  underline: const SizedBox(),
                  hint: const Text('Select your vehicle'),
                  style: AppTextStyles.bodySmall,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('General Inquiry'),
                    ),
                    ...state.vehicles.map(
                      (v) => DropdownMenuItem(
                        value: v.id,
                        child: Text(v.displayName),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    _selectedVehicleId = v;
                    _selectedVehicleName = state.vehicles
                        .where((veh) => veh.id == v)
                        .firstOrNull
                        ?.displayName;
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.smart_toy_outlined,
            size: 64,
            color: AppColors.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Describe your car trouble...',
            style: AppTextStyles.sectionHeader,
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Thinking...',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        8,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              decoration: InputDecoration(
                hintText: 'Type symptoms here...',
                filled: true,
                fillColor: AppColors.inputFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          IconButton(
            icon: const CircleAvatar(
              backgroundColor: AppColors.primary,
              child: Icon(Icons.send, color: Colors.white, size: 18),
            ),
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        decoration: BoxDecoration(
          color: message.isUser ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight: message.isUser
                ? Radius.zero
                : const Radius.circular(16),
            bottomLeft: message.isUser
                ? const Radius.circular(16)
                : Radius.zero,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5),
          ],
        ),
        // UPDATED: Using MarkdownBody to render **Bold** and Bullet Points
        child: MarkdownBody(
          data: message.text,
          styleSheet: MarkdownStyleSheet(
            p: TextStyle(
              color: message.isUser ? Colors.white : Colors.black,
              fontSize: 14,
              height: 1.5,
            ),
            strong: TextStyle(
              color: message.isUser ? Colors.white : Colors.black,
              fontWeight: FontWeight.bold,
            ),
            listBullet: TextStyle(
              color: message.isUser ? Colors.white : Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}
