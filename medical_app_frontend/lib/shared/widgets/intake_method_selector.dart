import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:image_picker/image_picker.dart';
import '../../features/glucose/glucose_screen.dart';
import '../../features/meals/add_meal_screen.dart';
import '../../features/meals/chatbot_intake_flow.dart';
import '../../shared/widgets/swipe_timeline.dart';

class IntakeMethodSelector extends StatelessWidget {
  final String type;
  const IntakeMethodSelector({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showBottomSheet(context),
      icon: const Icon(Icons.add),
      label: const Text('Quick Log'),
    );
  }

  void _showBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.mic),
              title: const Text('Voice Log'),
              onTap: () => _voiceLog(context),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Photo Recognition'),
              onTap: () => _photoLog(context),
            ),
            ListTile(
              leading: const Icon(Icons.chat),
              title: const Text('Chatbot Assistant'),
              onTap: () => _chatbotLog(context),
            ),
            ListTile(
              leading: const Icon(Icons.swipe),
              title: const Text('Swipe Timeline'),
              onTap: () => _swipeLog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _voiceLog(BuildContext context) async {
    final speech = stt.SpeechToText();
    bool available = await speech.initialize();
    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Speech not available')));
      return;
    }
    speech.listen(onResult: (result) {
      String spoken = result.recognizedWords;
      if (type == 'glucose') {
        final regex = RegExp(r'(\d+)');
        final match = regex.firstMatch(spoken);
        if (match != null) {
          int level = int.parse(match.group(1)!);
          Navigator.push(context, MaterialPageRoute(builder: (_) => GlucoseScreen(initialLevel: level)));
        }
      }
    });
  }

  void _photoLog(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera);
    if (picked != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => AddMealScreen())); // removed const
    }
  }

  void _chatbotLog(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatbotIntakeFlow())); // removed const
  }

  void _swipeLog(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SwipeTimelineScreen())); // removed const
  }
}