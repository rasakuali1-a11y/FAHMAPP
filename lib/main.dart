import 'package:flutter/material.dart';

void main() {
  runApp(const FahmApp());
}

class FahmApp extends StatelessWidget {
  const FahmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FAHMAPP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const FahmHomeScreen(),
    );
  }
}

class FahmHomeScreen extends StatefulWidget {
  const FahmHomeScreen({super.key});

  @override
  State<FahmHomeScreen> createState() => _FahmHomeScreenState();
}

class _FahmHomeScreenState extends State<FahmHomeScreen> {
  String role = 'student';
  String question = 'Est-ce que la loi de Soddy est claire ?';
  int yesCount = 0;
  int noCount = 0;
  final TextEditingController controller = TextEditingController();

  int get total => yesCount + noCount;
  double get yesPct => total == 0 ? 0 : (yesCount / total) * 100;
  double get noPct => total == 0 ? 0 : (noCount / total) * 100;

  void vote(bool understood) {
    setState(() {
      if (understood) {
        yesCount++;
      } else {
        noCount++;
      }
    });
  }

  void resetPoll() {
    setState(() {
      final text = controller.text.trim();
      if (text.isNotEmpty) {
        question = text;
        controller.clear();
      }
      yesCount = 0;
      noCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FAHMAPP'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                role = role == 'student' ? 'teacher' : 'student';
              });
            },
            child: Text(role == 'student' ? 'Eleve' : 'Prof'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => vote(true),
                    child: Text('FAHMT ($yesCount)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => vote(false),
                    child: Text('MA FHEMTCH ($noCount)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: total == 0 ? 0 : yesPct / 100),
            const SizedBox(height: 8),
            Text('Compris: ${yesPct.toStringAsFixed(1)}% | Bloque: ${noPct.toStringAsFixed(1)}%'),
            if (role == 'teacher') ...[
              const Spacer(),
              TextField(
                controller: controller,
                decoration: const InputDecoration(labelText: 'Nouvelle question'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: resetPoll, child: const Text('Reset')),
            ],
          ],
        ),
      ),
    );
  }
}
