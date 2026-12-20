import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
  int roundId = 1;
  int yesCount = 0;
  int noCount = 0;
  bool isSending = false;
  String statusText = 'Hotspot: Pret';

  final TextEditingController questionController = TextEditingController();
  final TextEditingController hostIpController = TextEditingController(
    text: '192.168.43.1',
  );

  int get total => yesCount + noCount;
  double get yesPct => total == 0 ? 0 : (yesCount / total) * 100;
  double get noPct => total == 0 ? 0 : (noCount / total) * 100;

  @override
  void dispose() {
    questionController.dispose();
    hostIpController.dispose();
    super.dispose();
  }

  Future<void> sendVote(bool understood) async {
    setState(() {
      if (understood) {
        yesCount++;
      } else {
        noCount++;
      }
    });

    if (role != 'student') return;

    final ip = hostIpController.text.trim();
    if (ip.isEmpty) {
      setState(() => statusText = 'Local فقط (دخّل IP ديال الأستاذ)');
      return;
    }

    setState(() {
      isSending = true;
      statusText = 'Sending to $ip...';
    });

    try {
      final uri = Uri.parse('http://$ip:8080/vote');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'round': roundId,
              'vote': understood ? 1 : 0,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (!mounted) return;
      setState(() {
        statusText = res.statusCode >= 200 && res.statusCode < 300
            ? 'Sent (Round #$roundId)'
            : 'HTTP ${res.statusCode}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => statusText = 'No server response (check hotspot/IP)');
    } finally {
      if (mounted) {
        setState(() => isSending = false);
      }
    }
  }

  void resetPoll() {
    setState(() {
      final nextQ = questionController.text.trim();
      if (nextQ.isNotEmpty) {
        question = nextQ;
        questionController.clear();
      }
      roundId++;
      yesCount = 0;
      noCount = 0;
      statusText = 'New round #$roundId';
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
            Text(
              question,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              '$statusText  |  Round #$roundId',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hostIpController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Host Hotspot IP (ex: 192.168.43.1)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSending ? null : () => sendVote(true),
                    child: Text('FAHMT ($yesCount)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSending ? null : () => sendVote(false),
                    child: Text('MA FHEMTCH ($noCount)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(value: total == 0 ? 0 : yesPct / 100),
            const SizedBox(height: 8),
            Text(
              'Compris: ${yesPct.toStringAsFixed(1)}% | Bloque: ${noPct.toStringAsFixed(1)}%',
            ),
            if (role == 'teacher') ...[
              const Spacer(),
              TextField(
                controller: questionController,
                decoration: const InputDecoration(
                  labelText: 'Nouvelle question',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: resetPoll,
                child: const Text('Reset'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
