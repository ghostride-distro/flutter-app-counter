import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: AutoMusicStudioScreen(),
  ));
}

class AutoMusicStudioScreen extends StatefulWidget {
  const AutoMusicStudioScreen({super.key});

  @override
  State<AutoMusicStudioScreen> createState() => _AutoMusicStudioScreenState();
}

class _AutoMusicStudioScreenState extends State<AutoMusicStudioScreen> {
  final String hfToken = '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';

  final String emotionModelUrl =
      'https://huggingface.co';
  final String musicGenModelUrl =
      'https://huggingface.co';

  File? _vocalFile;
  String? _beatPath;
  bool _isProcessing = false;
  String _currentStep = 'جاهز لاستقبال الفوكال';
  final AudioPlayer _vocalPlayer = AudioPlayer();
  final AudioPlayer _beatPlayer = AudioPlayer();

  Future<void> _pickVocalFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _vocalFile = File(result.files.single.path!);
        _currentStep = 'تم تحميل الفوكال بنجاح';
      });
    }
  }

  Future<void> _generateFullTrack() async {
    if (_vocalFile == null) return;

    setState(() {
      _isProcessing = true;
      _currentStep = 'جاري تحليل نبرة الصوت والإحساس تلقائياً...';
    });

    try {
      final vocalBytes = await _vocalFile!.readAsBytes();
      final tempDir = await getTemporaryDirectory();

      final emotionResponse = await http.post(
        Uri.parse(emotionModelUrl),
        headers: {
          'Authorization': 'Bearer $hfToken',
          'Content-Type': 'audio/wav',
        },
        body: vocalBytes,
      );

      String detectedVibe = 'musical accompaniment matching vocal melody';
      if (emotionResponse.statusCode == 200) {
        final List<dynamic> emotions = jsonDecode(emotionResponse.body);
        if (emotions.isNotEmpty) {
          detectedVibe = emotions[0]['label'].toString();
        }
      }

      setState(() {
        _currentStep = 'جاري بناء البيت المتطابق مع صوتك...';
      });

      final String base64Vocal = base64Encode(vocalBytes);
      final musicResponse = await http.post(
        Uri.parse(musicGenModelUrl),
        headers: {
          'Authorization': 'Bearer $hfToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': {
            'audio': base64Vocal,
            'text': detectedVibe,
          }
        }),
      );

      final String generatedBeatPath = '${tempDir.path}/generated_beat.wav';
      final File beatFile = File(generatedBeatPath);
      await beatFile.writeAsBytes(musicResponse.bodyBytes);

      setState(() {
        _beatPath = generatedBeatPath;
        _isProcessing = false;
        _currentStep = 'التراك جاهز! اضغط تشغيل لسماع الفوكال مع البيت';
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _currentStep = 'حدث خطأ أثناء المعالجة: $e';
      });
    }
  }

  Future<void> _playMixedTrack() async {
    if (_vocalFile == null || _beatPath == null) return;
    await _vocalPlayer.setFilePath(_vocalFile!.path);
    await _beatPlayer.setFilePath(_beatPath!);
    await _vocalPlayer.setVolume(1.0);
    await _beatPlayer.setVolume(0.75);
    _vocalPlayer.play();
    _beatPlayer.play();
  }

  @override
  void dispose() {
    _vocalPlayer.dispose();
    _beatPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        title: const Text('استوديو الذكاء الاصطناعي الصوتي'),
        backgroundColor: const Color(0xFF16161E),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E28),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.deepPurpleAccent.withOpacity(0.5),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _isProcessing ? Icons.graphic_eq : Icons.mic,
                    size: 48,
                    color: Colors.deepPurpleAccent,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _currentStep,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _pickVocalFile,
              icon: const Icon(Icons.upload_file),
              label: const Text('رفع ملف الفوكال (صوتك فقط)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2A2A38),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: (_vocalFile == null || _isProcessing)
                  ? null
                  : _generateFullTrack,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('اصنع التراك بالكامل (تحليل + بيت)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
            const SizedBox(height: 24),
            if (_beatPath != null)
              ElevatedButton.icon(
                onPressed: _playMixedTrack,
                icon: const Icon(Icons.play_arrow),
                label: const Text('تشغيل التراك النهائي (صوتك + البيت)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            const Spacer(),
            const Text(
              'ممنوع منعا باتا يستخدم حاجه غلط يا اما هشتكي',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
