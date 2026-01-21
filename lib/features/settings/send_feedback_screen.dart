import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/shared/widgets/settings_card.dart';

enum FeedbackType {
  inquiry('Inquiry'),
  bug('Bug'),
  suggestion('Suggestion'),
  compliment('Compliment');

  const FeedbackType(this.label);
  final String label;
}

class SendFeedbackScreen extends StatefulWidget {
  const SendFeedbackScreen({super.key});

  @override
  State<SendFeedbackScreen> createState() => _SendFeedbackScreenState();
}

class _SendFeedbackScreenState extends State<SendFeedbackScreen> {
  int _currentStep = 0;
  FeedbackType? _selectedType;
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    if (_selectedType == null || _messageController.text.trim().isEmpty) {
      return;
    }

    final subject = '[WillUp] ${_selectedType!.label}';
    final body = _messageController.text.trim();

    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'team.willup@gmail.com',
      queryParameters: {'subject': subject, 'body': body},
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open email app')),
        );
      }
    }
  }

  void _nextStep() {
    if (_currentStep == 0 && _selectedType != null) {
      setState(() => _currentStep = 1);
    } else if (_currentStep == 1 && _messageController.text.trim().isNotEmpty) {
      _submitFeedback();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  bool get _canProceed {
    if (_currentStep == 0) {
      return _selectedType != null;
    } else {
      return _messageController.text.trim().isNotEmpty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _previousStep,
        ),
        title: const Text('Send feedback'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppTokens.s4),
              child: _currentStep == 0
                  ? _buildTypeSelection(theme)
                  : _buildMessageInput(theme),
            ),
          ),
          // Bottom button
          AnimatedPadding(
            padding: EdgeInsets.only(bottom: keyboardInset),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.s4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_canProceed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.s3),
                        child: Text(
                          _currentStep == 0
                              ? 'Please select an option.'
                              : 'Please enter a message.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _canProceed ? _nextStep : null,
                        child: Text(_currentStep == 1 ? 'Send' : 'Next'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelection(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What type of feedback will you give us?',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppTokens.s4),
          SettingsCard(
            child: RadioGroup<FeedbackType>(
              groupValue: _selectedType,
              onChanged: (value) {
                setState(() => _selectedType = value);
              },
              child: Column(
                children: FeedbackType.values.map((type) {
                  final isLast = type == FeedbackType.values.last;
                  return Column(
                    children: [
                      ListTile(
                        leading: Radio<FeedbackType>(value: type),
                        title: Text(type.label),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.s3,
                        ),
                        onTap: () {
                          setState(() => _selectedType = type);
                        },
                      ),
                      if (!isLast)
                        Divider(
                          height: 1,
                          indent: AppTokens.s4,
                          endIndent: AppTokens.s4,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tell us your situation or thoughts.',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppTokens.s4),
          SettingsCard(
            padding: const EdgeInsets.all(AppTokens.s3),
            child: TextField(
              controller: _messageController,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'Write your message here.',
                border: InputBorder.none,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }
}
