import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import '../../shared/services/api_service.dart';

class ChatbotIntakeFlow extends StatefulWidget {
  const ChatbotIntakeFlow({super.key});

  @override
  State<ChatbotIntakeFlow> createState() => _ChatbotIntakeFlowState();
}

class _ChatbotIntakeFlowState extends State<ChatbotIntakeFlow> {
  List<types.Message> _messages = [];
  final _user = types.User(id: 'patient');
  final _bot = types.User(id: 'bot');

  int _step = 0; // 0: ask food name, 1: ask carbs, 2: ask time
  String _foodName = '';
  String _carbs = '';
  String _mealTime = '';

  @override
  void initState() {
    super.initState();
    _messages.add(types.TextMessage(
      author: _bot,
      id: '0',
      text: "Hi! What did you eat?",
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  // This is the correct signature for onSendPressed
  void _sendMessage(types.PartialText partialText) async {
    final text = partialText.text;
    final userMsg = types.TextMessage(
      author: _user,
      id: DateTime.now().toString(),
      text: text,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    setState(() => _messages.insert(0, userMsg));

    if (_step == 0) {
      _foodName = text;
      _step++;
      final botMsg = types.TextMessage(
        author: _bot,
        id: DateTime.now().toString(),
        text: "How many grams of carbs?",
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      setState(() => _messages.insert(0, botMsg));
    } else if (_step == 1) {
      _carbs = text;
      _step++;
      final botMsg = types.TextMessage(
        author: _bot,
        id: DateTime.now().toString(),
        text: "When did you eat? (breakfast/lunch/dinner/snack)",
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      setState(() => _messages.insert(0, botMsg));
    } else if (_step == 2) {
      _mealTime = text;
      // Save to backend
      try {
        await ApiService.post('/meals', {
          'foodName': _foodName,
          'carbsEstimate': int.tryParse(_carbs) ?? 0,
          'mealType': _mealTime.toLowerCase(),
        });
        final botMsg = types.TextMessage(
          author: _bot,
          id: DateTime.now().toString(),
          text: "Meal logged successfully!",
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );
        setState(() => _messages.insert(0, botMsg));
        Future.delayed(const Duration(seconds: 2), () => Navigator.pop(context));
      } catch (e) {
        final botMsg = types.TextMessage(
          author: _bot,
          id: DateTime.now().toString(),
          text: "Sorry, something went wrong. Please try again.",
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );
        setState(() => _messages.insert(0, botMsg));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meal Log Assistant')),
      body: Chat(
        messages: _messages,
        onSendPressed: _sendMessage,
        user: _user,
      ),
    );
  }
}