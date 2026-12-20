import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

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
  final TextEditingController controller = TextEditingController();

  // Bluetooth BLE (Client / Scan)
  List<ScanResult> scanResults = [];
  bool isScanning = false;
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? voteCharacteristic;
  String bleStatus = 'BLE: Deconnecte';
  StreamSubscription<List<ScanResult>>? scanSub;
  StreamSubscription<BluetoothConnectionState>? connSub;

  int get total => yesCount + noCount;
  double get yesPct => total == 0 ? 0 : (yesCount / total) * 100;
  double get noPct => total == 0 ? 0 : (noCount / total) * 100;

  @override
  void initState() {
    super.initState();
    scanSub = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;
      setState(() => scanResults = results);
    });
  }

  @override
  void dispose() {
    scanSub?.cancel();
    connSub?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<void> startBleScan() async {
    setState(() {
      isScanning = true;
      bleStatus = 'BLE: Scan en cours...';
    });
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));
    } catch (e) {
      if (!mounted) return;
      setState(() => bleStatus = 'BLE erreur scan: $e');
    } finally {
      if (mounted) {
        setState(() {
          isScanning = false;
          if (connectedDevice == null) {
            bleStatus = 'BLE: Choisis un appareil';
          }
        });
      }
    }
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    setState(() => bleStatus = 'BLE: Connexion...');
    try {
      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 10));
      connSub?.cancel();
      connSub = device.connectionState.listen((state) {
        if (!mounted) return;
        setState(() {
          if (state == BluetoothConnectionState.disconnected) {
            connectedDevice = null;
            voteCharacteristic = null;
            bleStatus = 'BLE: Deconnecte';
          }
        });
      });

      final services = await device.discoverServices();
      BluetoothCharacteristic? writableChar;
      for (final s in services) {
        for (final c in s.characteristics) {
          if (c.properties.write || c.properties.writeWithoutResponse) {
            writableChar = c;
            break;
          }
        }
        if (writableChar != null) break;
      }

      if (!mounted) return;
      setState(() {
        connectedDevice = device;
        voteCharacteristic = writableChar;
        bleStatus = writableChar != null
            ? 'BLE: Connecte a ${device.platformName.isEmpty ? device.remoteId.str : device.platformName}'
            : 'BLE: Connecte (pas de characteristic write)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => bleStatus = 'BLE erreur connexion: $e');
    }
  }

  Future<void> sendBleVote(bool understood) async {
    final ch = voteCharacteristic;
    if (ch == null) return;
    final payload = 'R:$roundId|V:${understood ? 1 : 0}';
    try {
      await ch.write(utf8.encode(payload), withoutResponse: ch.properties.writeWithoutResponse);
      if (!mounted) return;
      setState(() => bleStatus = 'BLE envoye: $payload');
    } catch (e) {
      if (!mounted) return;
      setState(() => bleStatus = 'BLE erreur envoi: $e');
    }
  }

  void vote(bool understood) {
    setState(() {
      if (understood) {
        yesCount++;
      } else {
        noCount++;
      }
    });
    if (role == 'student' && connectedDevice != null) {
      sendBleVote(understood);
    }
  }

  void resetPoll() {
    setState(() {
      final text = controller.text.trim();
      if (text.isNotEmpty) {
        question = text;
        controller.clear();
      }
      roundId++;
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
            const SizedBox(height: 6),
            Text('$bleStatus  |  Round #$roundId', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            LinearProgressIndicator(value: total == 0 ? 0 : yesPct / 100),
            const SizedBox(height: 8),
            Text('Compris: ${yesPct.toStringAsFixed(1)}% | Bloque: ${noPct.toStringAsFixed(1)}%'),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton(
                  onPressed: isScanning ? null : startBleScan,
                  child: Text(isScanning ? 'Scanning...' : 'Scan BLE'),
                ),
                const SizedBox(width: 8),
                if (connectedDevice != null)
                  TextButton(
                    onPressed: () async {
                      await connectedDevice!.disconnect();
                    },
                    child: const Text('Disconnect'),
                  ),
              ],
            ),
            if (scanResults.isNotEmpty && connectedDevice == null)
              Expanded(
                child: ListView.builder(
                  itemCount: scanResults.length,
                  itemBuilder: (context, index) {
                    final r = scanResults[index];
                    final name = r.device.platformName.isEmpty
                        ? r.device.remoteId.str
                        : r.device.platformName;
                    return ListTile(
                      dense: true,
                      title: Text(name),
                      subtitle: Text(r.device.remoteId.str),
                      trailing: const Text('Connect'),
                      onTap: () => connectToDevice(r.device),
                    );
                  },
                ),
              ),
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
