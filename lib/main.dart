import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AlphaMovieRecapApp());
}

class AlphaMovieRecapApp extends StatelessWidget {
  const AlphaMovieRecapApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ALPHA MOVIE RECAP AI',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF090B14),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF8B5CF6),
            brightness: Brightness.dark,
            surface: const Color(0xFF151827),
          ),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF151827),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF292E42)),
            ),
          ),
        ),
        home: const HomePage(),
      );
}

class RecapScene {
  final int number;
  final String title;
  final String narration;
  final String visualPrompt;

  const RecapScene({
    required this.number,
    required this.title,
    required this.narration,
    required this.visualPrompt,
  });

  factory RecapScene.fromJson(Map<String, dynamic> json, int index) {
    return RecapScene(
      number: index + 1,
      title: (json['title'] ?? 'Adegan ${index + 1}').toString(),
      narration: (json['narration'] ?? '').toString(),
      visualPrompt: (json['visual_prompt'] ?? '').toString(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _firebaseApiKey =
      'AIzaSyBL--zWEv2W0YA98GAdBDrYSMnZpluYq0c';
  static const String _firebaseAppId =
      '1:258326297720:android:6d8d5065aee68a2808c18d';
  static const String _firebaseProjectId = 'alpha-movie-recap-ai';
  static const String _firebaseSenderId = '258326297720';

  final _title = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _apiBaseUrlController = TextEditingController(text: const String.fromEnvironment('ALPHA_RECAP_API_URL'));
  final _notes = TextEditingController();
  final _apiKey = TextEditingController();
  final _appId = TextEditingController();
  final _projectId = TextEditingController();
  final _senderId = TextEditingController();
  final _debugToken = TextEditingController();
  String? _moviePath;
  String? _movieName;
  double? _movieDurationSeconds;
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;

  String _duration = '5 menit';
  String? _script;
  List<RecapScene> _scenes = [];
  List<Uint8List?> _sceneImages = [];
  Uint8List? _visualBytes;
  String? _error;
  bool _busy = false;
  bool _configured = false;
  bool _appCheckActivated = false;
  String? _exportedVideoPath;

  @override
  void initState() {
    super.initState();
    _loadConfig();
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _speaking = false);
    });
  }

  Future<void> _loadConfig() async {
    final p = await SharedPreferences.getInstance();
    _apiKey.text = p.getString('firebase_api_key') ?? _firebaseApiKey;
    _appId.text = p.getString('firebase_app_id') ?? _firebaseAppId;
    _projectId.text = p.getString('firebase_project_id') ?? _firebaseProjectId;
    _senderId.text = p.getString('firebase_sender_id') ?? _firebaseSenderId;
    _debugToken.text = p.getString('firebase_debug_token') ?? '';
    if (mounted) setState(() => _configured = _hasConfig);
  }

  bool get _hasConfig =>
      _apiKey.text.trim().isNotEmpty &&
      _appId.text.trim().isNotEmpty &&
      _projectId.text.trim().isNotEmpty &&
      _senderId.text.trim().isNotEmpty &&
      _debugToken.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _videoUrlController.dispose();
    _apiBaseUrlController.dispose();
    _notes.dispose();
    _apiKey.dispose();
    _appId.dispose();
    _projectId.dispose();
    _senderId.dispose();
    _debugToken.dispose();
    _tts.stop();
    super.dispose();
  }

  String _newToken() {
    final random = Random.secure();
    return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  Future<void> _configure() async {
    final p = await SharedPreferences.getInstance();
    _apiKey.text = p.getString('firebase_api_key') ?? _firebaseApiKey;
    _appId.text = p.getString('firebase_app_id') ?? _firebaseAppId;
    _projectId.text = p.getString('firebase_project_id') ?? _firebaseProjectId;
    _senderId.text = p.getString('firebase_sender_id') ?? _firebaseSenderId;
    _debugToken.text = p.getString('firebase_debug_token') ?? '';
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Pengaturan Firebase'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Isi data dari Firebase Console > Project settings > Your apps. '
                    'Data ini disimpan di perangkat, bukan di GitHub.',
                    style: TextStyle(fontSize: 12, color: Color(0xFFB7B9C8)),
                  ),
                  const SizedBox(height: 12),
                  _field(_apiKey, 'Firebase API Key'),
                  _field(_appId, 'Firebase App ID'),
                  _field(_projectId, 'Project ID'),
                  _field(_senderId, 'Messaging Sender ID'),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('APP CHECK DEBUG TOKEN',
                        style: TextStyle(
                            color: Color(0xFFC4B5FD),
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                  TextField(
                    controller: _debugToken,
                    decoration: const InputDecoration(
                        hintText: 'Token pengujian pribadi'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _debugToken.text = _newToken();
                      refresh(() {});
                    },
                    icon: const Icon(Icons.key),
                    label: const Text('Buat token pengujian'),
                  ),
                  if (_debugToken.text.isNotEmpty) ...[
                    SelectableText(_debugToken.text,
                        style: const TextStyle(fontSize: 11)),
                    TextButton.icon(
                      onPressed: () => Clipboard.setData(
                          ClipboardData(text: _debugToken.text)),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Salin token'),
                    ),
                  ],
                  const Text(
                    'Daftarkan token ini di Firebase Console > App Check > Apps > Manage debug tokens. '
                    'Token debug hanya untuk pengujian, jangan bagikan atau gunakan untuk rilis publik.',
                    style: TextStyle(fontSize: 11, color: Color(0xFFB7B9C8)),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('firebase_api_key', _apiKey.text.trim());
                await prefs.setString('firebase_app_id', _appId.text.trim());
                await prefs.setString(
                    'firebase_project_id', _projectId.text.trim());
                await prefs.setString(
                    'firebase_sender_id', _senderId.text.trim());
                await prefs.setString(
                    'firebase_debug_token', _debugToken.text.trim());
                if (!mounted) return;
                setState(() => _configured = _hasConfig);
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                      content: Text('Konfigurasi disimpan di perangkat.')),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: TextField(
          controller: c,
          autocorrect: false,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Future<void> _connectFirebase() async {
    final p = await SharedPreferences.getInstance();
    final apiKey = p.getString('firebase_api_key') ?? '';
    final appId = p.getString('firebase_app_id') ?? '';
    final projectId = p.getString('firebase_project_id') ?? '';
    final senderId = p.getString('firebase_sender_id') ?? '';
    final token = p.getString('firebase_debug_token') ?? '';

    if ([apiKey, appId, projectId, senderId, token]
        .any((v) => v.trim().isEmpty)) {
      throw Exception('Konfigurasi Firebase belum lengkap. Buka Pengaturan.');
    }

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: senderId,
          projectId: projectId,
        ),
      );
    } else {
      final options = Firebase.app().options;
      if (options.apiKey != apiKey ||
          options.appId != appId ||
          options.projectId != projectId ||
          options.messagingSenderId != senderId) {
        throw Exception(
            'Konfigurasi Firebase berubah. Tutup lalu buka kembali aplikasi.');
      }
    }

    if (!_appCheckActivated) {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: AndroidDebugProvider(debugToken: token),
      );
      _appCheckActivated = true;
    }
  }

  Future<void> _generateOriginalVisual() async {
    if (_script == null || _script!.trim().isEmpty) {
      setState(() => _error = 'Buat naskah recap terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _visualBytes = null;
    });
    try {
      await _connectFirebase();
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-nano-banana-2.1',
        generationConfig: GenerationConfig(
          responseModalities: [ResponseModalities.text, ResponseModalities.image],
        ),
      );
      final prompt = '''
Create one original cinematic illustration for a movie recap video.
Movie title: ${_title.text.trim()}
Story notes: ${_notes.text.trim()}
Recap direction: ${_script!.substring(0, min(_script!.length, 3500))}
Style: high-quality original CGI-inspired 3D animation, dramatic cinematic lighting,
detailed environment, expressive fictional characters, 16:9 landscape composition.
Do not recreate actors, copyrighted movie frames, logos, posters, or existing characters.
Make a new visual interpretation only.
''';
      final response = await model.generateContent([Content.text(prompt)]);
      final images = response.inlineDataParts;
      if (images.isEmpty) {
        throw Exception('Model gambar tidak mengembalikan gambar. Periksa akses model dan kuota Gemini.');
      }
      if (mounted) setState(() => _visualBytes = images.first.bytes);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Pembuatan visual gagal: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createStoryboard() async {
    final script = _script;
    if (script == null || script.trim().isEmpty) {
      setState(() => _error = 'Buat naskah recap terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _scenes = [];
    });
    try {
      await _connectFirebase();
      final model = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true)
          .generativeModel(model: 'gemini-3.8-flash');
      final prompt = '''
Ubah naskah recap berikut menjadi storyboard video yang bisa diproduksi.
Keluarkan HANYA JSON valid, tanpa markdown atau penjelasan, berbentuk:
{"scenes":[{"title":"...","narration":"...","visual_prompt":"..."}]}
Buat 6 sampai 10 adegan berurutan. narration harus Bahasa Indonesia dan membagi SELURUH naskah secara proporsional, tidak menghilangkan bagian penting. visual_prompt harus berupa deskripsi gambar CGI 3D orisinal 16:9, menyebut karakter fiksi secara konsisten, suasana, lokasi, pencahayaan, komposisi. Jangan meniru aktor, frame film, logo, atau karakter berhak cipta. Jangan menambahkan fakta plot baru.
Judul film: ${_title.text.trim()}
Naskah:
$script
''';
      final response = await model.generateContent([Content.text(prompt)]);
      var raw = response.text?.trim() ?? '';
      if (raw.startsWith('```')) {
        final firstLine = raw.indexOf('\n');
        if (firstLine >= 0) raw = raw.substring(firstLine + 1);
        final trimmed = raw.trimRight();
        if (trimmed.endsWith('```')) {
          raw = trimmed.substring(0, trimmed.length - 3).trim();
        }
      }
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start < 0 || end <= start) {
        throw Exception('Format storyboard AI tidak valid.');
      }
      final decoded =
          jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
      final items = decoded['scenes'] as List<dynamic>? ?? [];
      final scenes = items.asMap().entries
          .map((entry) => RecapScene.fromJson(
                Map<String, dynamic>.from(entry.value as Map),
                entry.key,
              ))
          .where((scene) => scene.narration.trim().isNotEmpty)
          .toList();
      if (scenes.length < 2) {
        throw Exception('AI menghasilkan kurang dari dua adegan. Coba lagi.');
      }
      if (mounted) setState(() => _scenes = scenes);
    } catch (e) {
      if (mounted) {
        setState(() => _error =
            'Storyboard gagal dibuat: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  Future<void> _generateSceneVisuals() async {
    if (_scenes.isEmpty) {
      setState(() => _error = 'Buat storyboard terlebih dahulu.');
      return;
    }
    setState(() { _busy = true; _error = null; _sceneImages = List<Uint8List?>.filled(_scenes.length, null); });
    try {
      await _connectFirebase();
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-nano-banana-2.1',
        generationConfig: GenerationConfig(
          responseModalities: [ResponseModalities.image],
          imageConfig: ImageConfig(
            aspectRatio: ImageAspectRatio.landscape16x9,
            imageSize: ImageSize.size1K,
          ),
        ),
      );
      for (var i = 0; i < _scenes.length; i++) {
        final scene = _scenes[i];
        final prompt = 'Create an original cinematic CGI 3D illustration, landscape 16:9. '
            'Scene: ${scene.title}. Visual direction: ${scene.visualPrompt}. '
            'Keep fictional characters and visual style consistent. Do not depict real actors, copyrighted characters, film frames, logos, or posters.';
        final response = await model.generateContent([Content.text(prompt)]);
        final images = response.inlineDataParts;
        if (images.isEmpty) throw Exception('AI tidak menghasilkan gambar untuk adegan ${scene.number}.');
        if (mounted) setState(() => _sceneImages[i] = images.first.bytes);
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Visual adegan gagal: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportMultiSceneMp4() async {
    if (_scenes.isEmpty || _sceneImages.length != _scenes.length || _sceneImages.any((image) => image == null)) {
      setState(() => _error = 'Buat storyboard dan seluruh visual adegan terlebih dahulu.');
      return;
    }
    setState(() { _busy = true; _error = null; _exportedVideoPath = null; });
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap');
      await dir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final concatFile = File('${dir.path}/concat_$stamp.txt');
      final segments = <File>[];
      for (var i = 0; i < _scenes.length; i++) {
        final scene = _scenes[i];
        final imageFile = File('${dir.path}/scene_${stamp}_$i.png');
        final audioFile = File('${dir.path}/scene_${stamp}_$i.wav');
        final segmentFile = File('${dir.path}/segment_${stamp}_$i.mp4');
        await imageFile.writeAsBytes(_sceneImages[i]!, flush: true);
        final narration = scene.narration.replaceAll(RegExp(r'[#*_>\[\]()]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        await _tts.setLanguage('id-ID');
        await _tts.setSpeechRate(0.48);
        await _tts.setPitch(1.0);
        await _tts.synthesizeToFile(narration, audioFile.path, true);
        if (!await audioFile.exists() || await audioFile.length() < 44) throw Exception('Audio adegan ${scene.number} gagal dibuat.');
        final command = '-y -loop 1 -framerate 30 -i "${imageFile.path}" -i "${audioFile.path}" '
            '-vf "scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,zoompan=z=min(zoom+0.00035\\,1.08):d=1:s=1280x720:fps=30,format=yuv420p" '
            '-c:v mpeg4 -q:v 4 -c:a aac -b:a 128k -shortest -movflags +faststart "${segmentFile.path}"';
        final session = await FFmpegKit.execute(command);
        final code = await session.getReturnCode();
        if (!ReturnCode.isSuccess(code) || !await segmentFile.exists() || await segmentFile.length() == 0) {
          throw Exception('Render adegan ${scene.number} gagal.');
        }
        segments.add(segmentFile);
      }
      await concatFile.writeAsString(segments.map((file) => "file '${file.path}'").join('\n'), flush: true);
      final outputFile = File('${dir.path}/ALPHA_RECAP_$stamp.mp4');
      final merge = await FFmpegKit.execute('-y -f concat -safe 0 -i "${concatFile.path}" -c copy -movflags +faststart "${outputFile.path}"');
      final mergeCode = await merge.getReturnCode();
      if (!ReturnCode.isSuccess(mergeCode) || !await outputFile.exists() || await outputFile.length() == 0) throw Exception('Penggabungan adegan menjadi MP4 gagal.');
      if (!mounted) return;
      setState(() => _exportedVideoPath = outputFile.path);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video multi-adegan berhasil dibuat.')));
      await _shareExportedVideo();
    } catch (e) {
      if (mounted) setState(() => _error = 'Ekspor multi-adegan gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  Future<void> _pickMovie() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: false,
      );
      if (result == null || result.files.single.path == null) return;
      final picked = result.files.single;
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap/source');
      await dir.create(recursive: true);
      final ext = picked.extension ?? 'mp4';
      final destination = File('${dir.path}/source_${DateTime.now().millisecondsSinceEpoch}.$ext');
      await File(picked.path!).copy(destination.path);
      if (!mounted) return;
      setState(() {
        _moviePath = destination.path;
        _movieName = picked.name;
        _script = null;
        _scenes = [];
        _sceneImages = [];
        _exportedVideoPath = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membuka film: $e');
    }
  }

  Future<void> _makeShortRecapFromMovie() async {
    final source = _moviePath;
    if (source == null || !await File(source).exists()) {
      setState(() => _error = 'Pilih file film terlebih dahulu.');
      return;
    }
    setState(() { _busy = true; _error = null; _exportedVideoPath = null; });
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap/cuts');
      await dir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final metadata = File('${dir.path}/scenes_$stamp.txt');
      final detect = await FFmpegKit.execute(
        '-y -i "$source" -vf "select=gt(scene\\,0.30),metadata=print:file=${metadata.path}" -an -f null -',
      );
      final detectCode = await detect.getReturnCode();
      if (!ReturnCode.isSuccess(detectCode) || !await metadata.exists()) {
        throw Exception('Analisis perubahan adegan gagal. Pastikan file video dapat dibaca.');
      }
      final raw = await metadata.readAsString();
      final matches = RegExp(r'pts_time:([0-9]+(?:\\.[0-9]+)?)').allMatches(raw);
      final times = matches.map((m) => double.parse(m.group(1)!)).toList();
      if (times.isEmpty) {
        throw Exception('Tidak ditemukan perubahan adegan yang cukup jelas pada film ini.');
      }
      final wantedSeconds = switch (_duration) {
        '1 menit' => 60,
        '3 menit' => 180,
        '5 menit' => 300,
        _ => 600,
      };
      final candidateCount = min(30, times.length);
      final candidateTimes = <double>[];
      for (var i = 0; i < candidateCount; i++) {
        final index = candidateCount == 1 ? 0 : (i * (times.length - 1) / (candidateCount - 1)).round();
        final value = times[index];
        if (candidateTimes.isEmpty || candidateTimes.last != value) candidateTimes.add(value);
      }
      await _connectFirebase();
      final frameParts = <InlineDataPart>[];
      final frameTimes = <double>[];
      for (var i = 0; i < candidateTimes.length; i++) {
        final frame = File('${dir.path}/frame_${stamp}_$i.jpg');
        final frameResult = await FFmpegKit.execute('-y -ss ${candidateTimes[i]} -i "$source" -frames:v 1 -vf "scale=384:-2" -q:v 7 "${frame.path}"');
        final frameCode = await frameResult.getReturnCode();
        if (ReturnCode.isSuccess(frameCode) && await frame.exists() && await frame.length() > 0) {
          frameParts.add(InlineDataPart('image/jpeg', await frame.readAsBytes()));
          frameTimes.add(candidateTimes[i]);
        }
      }
      if (frameParts.length < 3) throw Exception('Tidak cukup frame untuk analisis AI.');
      final mapping = [for (var i = 0; i < frameTimes.length; i++) '${i + 1}=${frameTimes[i].toStringAsFixed(2)} detik'];
      final requestedClips = min(24, max(8, (wantedSeconds / 15).round()));
      final model = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true).generativeModel(model: 'gemini-3.8-flash');
      final prompt = TextPart('Kamu editor film profesional. Gambar berikut adalah frame berurutan dari satu film. Urutan indeks dan timestamp: ${mapping.join('; ')}. Pilih tepat $requestedClips indeks yang paling mewakili momen penting cerita, konflik, perubahan situasi, variasi adegan, dan klimaks. Hindari frame berulang atau kosong. Pertahankan urutan waktu asli. Balas HANYA JSON valid: {"selected_indices":[1,4,7]}.');
      final analysis = await model.generateContent([Content.multi([prompt, ...frameParts])]);
      final answer = analysis.text?.trim() ?? '';
      final jsonStart = answer.indexOf('{');
      final jsonEnd = answer.lastIndexOf('}');
      if (jsonStart < 0 || jsonEnd <= jsonStart) throw Exception('AI tidak mengembalikan pilihan adegan valid.');
      final selection = jsonDecode(answer.substring(jsonStart, jsonEnd + 1)) as Map<String, dynamic>;
      final indices = (selection['selected_indices'] as List<dynamic>? ?? []).map((v) => int.tryParse(v.toString())).whereType<int>().where((v) => v >= 1 && v <= frameParts.length).toSet().toList()..sort();
      if (indices.length < 3) throw Exception('AI memilih terlalu sedikit adegan. Coba ulangi.');
      final selected = indices.map((index) => frameTimes[index - 1]).toList();
      final clipSeconds = wantedSeconds / selected.length;
      final clips = <File>[];
      for (var i = 0; i < selected.length; i++) {
        final start = max(0.0, selected[i] - 1.5);
        final clip = File('${dir.path}/clip_${stamp}_$i.mp4');
        final result = await FFmpegKit.execute(
          '-y -ss $start -i "$source" -t $clipSeconds -map 0:v:0 -map 0:a? -c:v mpeg4 -q:v 4 -c:a aac -b:a 128k -avoid_negative_ts make_zero -movflags +faststart "${clip.path}"',
        );
        final code = await result.getReturnCode();
        if (ReturnCode.isSuccess(code) && await clip.exists() && await clip.length() > 0) {
          clips.add(clip);
        }
      }
      if (clips.isEmpty) throw Exception('Tidak ada potongan video yang berhasil dibuat.');
      final concat = File('${dir.path}/concat_$stamp.txt');
      await concat.writeAsString(clips.map((f) => "file '${f.path}'").join('\\n'));
      final output = File('${dir.path}/ALPHA_MOVIE_RECAP_$stamp.mp4');
      final merge = await FFmpegKit.execute(
        '-y -f concat -safe 0 -i "${concat.path}" -c copy -movflags +faststart "${output.path}"',
      );
      final mergeCode = await merge.getReturnCode();
      if (!ReturnCode.isSuccess(mergeCode) || !await output.exists() || await output.length() == 0) {
        throw Exception('Penggabungan hasil potongan gagal.');
      }
      if (!mounted) return;
      setState(() => _exportedVideoPath = output.path);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recap video selesai: ${clips.length} potongan adegan digabungkan.')),
      );
      await _shareExportedVideo();
    } catch (e) {
      if (mounted) setState(() => _error = 'Pemrosesan film gagal: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  Future<void> _processVideoLink() async {
    final videoUrl = _videoUrlController.text.trim();
    final baseUrl = _apiBaseUrlController.text.trim().replaceAll(RegExp(r'/+
    final text = _script;
    if (text == null || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      final plainText = text
          .replaceAll(RegExp(r'[#*_>\[\]()]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (mounted) setState(() => _speaking = true);
      final result = await _tts.speak(plainText);
      if (result != 1 && mounted) {
        setState(() => _speaking = false);
        throw Exception('Mesin suara Android tidak dapat memulai narasi.');
      }
      if (mounted) setState(() => _speaking = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _speaking = false;
          _error = 'Suara narasi gagal: $e';
        });
      }
    }
  }

  Future<void> _stopNarration() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _exportMp4() async {
    if (_script == null || _script!.trim().isEmpty) {
      setState(() => _error = 'Buat naskah recap terlebih dahulu.');
      return;
    }
    if (_visualBytes == null || _visualBytes!.isEmpty) {
      setState(() => _error = 'Buat visual CGI orisinal terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _exportedVideoPath = null;
    });
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap');
      await dir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final imageFile = File('${dir.path}/recap_${stamp}.png');
      final audioFile = File('${dir.path}/narration_${stamp}.wav');
      final outputFile = File('${dir.path}/ALPHA_RECAP_${stamp}.mp4');
      await imageFile.writeAsBytes(_visualBytes!, flush: true);
      final plain = _script!
          .replaceAll(RegExp(r'[#*_>\[\]()]+'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.synthesizeToFile(plain, audioFile.path, true);
      if (!await audioFile.exists() || await audioFile.length() < 44) {
        throw Exception('Suara Bahasa Indonesia belum tersedia atau gagal dibuat.');
      }
      final imagePath = '"${imageFile.path}"';
      final audioPath = '"${audioFile.path}"';
      final videoPath = '"${outputFile.path}"';
      final command = '-y -loop 1 -framerate 30 -i $imagePath -i $audioPath '
          '-vf "scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,'
          'zoompan=z=min(zoom+0.0004\\,1.08):d=1:s=1280x720:fps=30,format=yuv420p" '
          '-c:v mpeg4 -q:v 4 -c:a aac -b:a 128k -shortest -movflags +faststart $videoPath';
      final session = await FFmpegKit.execute(command);
      final code = await session.getReturnCode();
      if (!ReturnCode.isSuccess(code) ||
          !await outputFile.exists() ||
          await outputFile.length() == 0) {
        throw Exception('FFmpeg tidak berhasil membuat video MP4.');
      }
      if (!mounted) return;
      setState(() => _exportedVideoPath = outputFile.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video MP4 berhasil dibuat.')),
      );
      await _shareExportedVideo();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Ekspor MP4 gagal: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareExportedVideo() async {
    final path = _exportedVideoPath;
    if (path == null || !await File(path).exists()) return;
    await SharePlus.instance.share(
      ShareParams(
        title: 'ALPHA MOVIE RECAP AI',
        text: 'Video recap dibuat dengan ALPHA MOVIE RECAP AI.',
        files: [XFile(path, mimeType: 'video/mp4')],
      ),
    );
  }

  Future<void> _createRecap() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Masukkan judul film terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _script = null;
      _visualBytes = null;
    });
    try {
      await _connectFirebase();
      final model =
          FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true)
              .generativeModel(model: 'gemini-3.8-flash');
      final notes = _notes.text.trim().isEmpty
          ? 'Belum ada sinopsis. Jangan mengarang detail plot spesifik yang tidak dapat dipastikan dari informasi yang diberikan.'
          : _notes.text.trim();
      final prompt = '''
Kamu adalah penulis naskah recap film profesional.
Buat naskah recap orisinal dalam Bahasa Indonesia untuk video berdurasi $_duration.

Judul film: $title
Sinopsis atau catatan pengguna:
$notes

Ketentuan:
- Narasi runtut, menarik, mudah dibacakan, dan sesuai durasi.
- Awali dengan hook, lanjutkan konteks, konflik, perkembangan, klimaks, dan penutup.
- Jangan menyalin dialog, subtitle, atau naskah film.
- Jangan mengarang detail plot yang tidak didukung bahan pengguna.
- Sertakan arahan visual orisinal per bagian, bukan instruksi mengambil cuplikan film.
- Berikan hasil dengan heading yang jelas.
''';
      final response = await model.generateContent([Content.text(prompt)]);
      final result = response.text?.trim() ?? '';
      if (result.isEmpty) throw Exception('Gemini tidak mengembalikan naskah.');
      if (mounted) setState(() => _script = result);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ALPHA MOVIE RECAP AI',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Pengaturan Firebase',
              onPressed: _configure,
              icon: Icon(Icons.settings,
                  color: _configured ? Colors.greenAccent : null),
            )
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF30205F), Color(0xFF151827)],
                  ),
                  border: Border.all(color: const Color(0xFF514080)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.movie_creation_outlined,
                        size: 34, color: Color(0xFFC4B5FD)),
                    SizedBox(height: 16),
                    Text('CERITAKAN FILM DENGAN CARA BARU',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    SizedBox(height: 8),
                    Text(
                      'Buat naskah recap berbahasa Indonesia dengan Gemini AI.',
                      style: TextStyle(color: Color(0xFFC6C8D3)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('01  FILE FILM SUMBER', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickMovie,
                icon: const Icon(Icons.video_library_outlined),
                label: Text(_movieName ?? 'PILIH FILE FILM DARI PERANGKAT'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
              if (_moviePath != null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Film diproses secara lokal di perangkat.', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _duration,
                decoration: const InputDecoration(labelText: 'Durasi target recap'),
                items: ['1 menit', '3 menit', '5 menit', '10 menit'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) { if (v != null) setState(() => _duration = v); },
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy || _moviePath == null ? null : _makeShortRecapFromMovie,
                icon: const Icon(Icons.content_cut),
                label: Text(_busy ? 'MEMPROSES FILM...' : 'POTONG FILM MENJADI RECAP'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: const Color(0xFF7654DB)),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Color(0xFFFFB9B9))),
              ],
              if (_exportedVideoPath != null)
                OutlinedButton.icon(onPressed: _busy ? null : _shareExportedVideo, icon: const Icon(Icons.share), label: const Text('BAGIKAN VIDEO RECAP')),
              const Divider(height: 32),
              const Text('OPSIONAL: NASKAH RECAP DARI TEKS', style: TextStyle(fontWeight: FontWeight.bold)),

              const Text('Judul film dan sinopsis (opsional)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                    labelText: 'Judul film',
                    prefixIcon: Icon(Icons.movie_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Sinopsis, catatan, atau alur cerita',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Gunakan materi yang boleh kamu gunakan. Aplikasi tidak mengunduh film dari situs lain.',
                style: TextStyle(color: Color(0xFF9298AE), fontSize: 12),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _busy ? null : _createRecap,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(_busy ? 'AI SEDANG MENULIS...' : 'BUAT NASKAH DENGAN AI'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: const Color(0xFF7654DB),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!,
                    style: const TextStyle(color: Color(0xFFFFB9B9))),
              ],
              if (_script != null) ...[
                const SizedBox(height: 24),
                const Text('03  NASKAH RECAP AI',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151827),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SelectableText(_script!,
                      style: const TextStyle(height: 1.6, fontSize: 13)),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Clipboard.setData(
                          ClipboardData(text: _script!)),
                      icon: const Icon(Icons.copy),
                      label: const Text('Salin naskah'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _speaking ? _stopNarration : _playNarration,
                      icon: Icon(_speaking ? Icons.stop : Icons.volume_up),
                      label: Text(_speaking ? 'Hentikan suara' : 'Dengarkan narasi'),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

              ],
              const SizedBox(height: 26),
              const Divider(color: Color(0xFF292E42)),
              const Text('TAHAP PENGEMBANGAN',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle, color: Colors.greenAccent),
                title: Text('AI Script Generator'),
                subtitle: Text('Firebase AI Logic + Gemini (naskah)'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle, color: Colors.greenAccent),
                title: Text('Android Text-to-Speech'),
                subtitle: Text('Narasi Bahasa Indonesia dari mesin suara perangkat'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle, color: Colors.greenAccent),
                title: Text('Local Movie Import'),
                subtitle: Text('Memilih file film dari penyimpanan Android'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle_outline),
                title: Text('AI Scene Ranking'),
                subtitle: Text('Gemini menilai frame film dan memilih momen penting'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle_outline),
                title: Text('Original Movie Clip Editor'),
                subtitle: Text('FFmpeg memotong dan menggabungkan klip asli menjadi MP4'),
              ),
            ],
          ),
        ),
      );
}
), '');
    if (videoUrl.isEmpty || !(videoUrl.startsWith('https://') || videoUrl.startsWith('http://'))) {
      setState(() => _error = 'Masukkan link video yang valid (https:// atau http://).');
      return;
    }
    if (baseUrl.isEmpty) {
      setState(() => _error = 'Server AI belum disambungkan. Backend perlu dideploy terlebih dahulu.');
      return;
    }
    setState(() { _busy = true; _error = null; _exportedVideoPath = null; });
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
      final request = await client.postUrl(Uri.parse('$baseUrl/api/recap/from-url'));
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({
        'video_url': videoUrl,
        'duration_minutes': int.tryParse(_duration.split(' ').first) ?? 5,
      }));
      final response = await request.close().timeout(const Duration(minutes: 45));
      final bytes = await consolidateHttpClientResponseBytes(response).timeout(const Duration(minutes: 45));
      if (response.statusCode != 200) {
        String detail = 'Server gagal memproses link video (HTTP ${response.statusCode}).';
        try {
          final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
          detail = (data['detail'] ?? detail).toString();
        } catch (_) {}
        throw Exception(detail);
      }
      if (bytes.length < 1024) throw Exception('File recap yang diterima tidak valid.');
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap');
      await dir.create(recursive: true);
      final output = File('${dir.path}/ALPHA_MOVIE_RECAP_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await output.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _exportedVideoPath = output.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video recap MP4 berhasil dibuat.')),
      );
      await _shareExportedVideo();
    } catch (e) {
      if (mounted) setState(() => _error = 'Recap gagal: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      client?.close(force: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playNarration() async {
    final text = _script;
    if (text == null || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      final plainText = text
          .replaceAll(RegExp(r'[#*_>\[\]()]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (mounted) setState(() => _speaking = true);
      final result = await _tts.speak(plainText);
      if (result != 1 && mounted) {
        setState(() => _speaking = false);
        throw Exception('Mesin suara Android tidak dapat memulai narasi.');
      }
      if (mounted) setState(() => _speaking = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _speaking = false;
          _error = 'Suara narasi gagal: $e';
        });
      }
    }
  }

  Future<void> _stopNarration() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _exportMp4() async {
    if (_script == null || _script!.trim().isEmpty) {
      setState(() => _error = 'Buat naskah recap terlebih dahulu.');
      return;
    }
    if (_visualBytes == null || _visualBytes!.isEmpty) {
      setState(() => _error = 'Buat visual CGI orisinal terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _exportedVideoPath = null;
    });
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alpha_movie_recap');
      await dir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final imageFile = File('${dir.path}/recap_${stamp}.png');
      final audioFile = File('${dir.path}/narration_${stamp}.wav');
      final outputFile = File('${dir.path}/ALPHA_RECAP_${stamp}.mp4');
      await imageFile.writeAsBytes(_visualBytes!, flush: true);
      final plain = _script!
          .replaceAll(RegExp(r'[#*_>\[\]()]+'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.synthesizeToFile(plain, audioFile.path, true);
      if (!await audioFile.exists() || await audioFile.length() < 44) {
        throw Exception('Suara Bahasa Indonesia belum tersedia atau gagal dibuat.');
      }
      final imagePath = '"${imageFile.path}"';
      final audioPath = '"${audioFile.path}"';
      final videoPath = '"${outputFile.path}"';
      final command = '-y -loop 1 -framerate 30 -i $imagePath -i $audioPath '
          '-vf "scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,'
          'zoompan=z=min(zoom+0.0004\\,1.08):d=1:s=1280x720:fps=30,format=yuv420p" '
          '-c:v mpeg4 -q:v 4 -c:a aac -b:a 128k -shortest -movflags +faststart $videoPath';
      final session = await FFmpegKit.execute(command);
      final code = await session.getReturnCode();
      if (!ReturnCode.isSuccess(code) ||
          !await outputFile.exists() ||
          await outputFile.length() == 0) {
        throw Exception('FFmpeg tidak berhasil membuat video MP4.');
      }
      if (!mounted) return;
      setState(() => _exportedVideoPath = outputFile.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video MP4 berhasil dibuat.')),
      );
      await _shareExportedVideo();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Ekspor MP4 gagal: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareExportedVideo() async {
    final path = _exportedVideoPath;
    if (path == null || !await File(path).exists()) return;
    await SharePlus.instance.share(
      ShareParams(
        title: 'ALPHA MOVIE RECAP AI',
        text: 'Video recap dibuat dengan ALPHA MOVIE RECAP AI.',
        files: [XFile(path, mimeType: 'video/mp4')],
      ),
    );
  }

  Future<void> _createRecap() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Masukkan judul film terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _script = null;
      _visualBytes = null;
    });
    try {
      await _connectFirebase();
      final model =
          FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true)
              .generativeModel(model: 'gemini-3.8-flash');
      final notes = _notes.text.trim().isEmpty
          ? 'Belum ada sinopsis. Jangan mengarang detail plot spesifik yang tidak dapat dipastikan dari informasi yang diberikan.'
          : _notes.text.trim();
      final prompt = '''
Kamu adalah penulis naskah recap film profesional.
Buat naskah recap orisinal dalam Bahasa Indonesia untuk video berdurasi $_duration.

Judul film: $title
Sinopsis atau catatan pengguna:
$notes

Ketentuan:
- Narasi runtut, menarik, mudah dibacakan, dan sesuai durasi.
- Awali dengan hook, lanjutkan konteks, konflik, perkembangan, klimaks, dan penutup.
- Jangan menyalin dialog, subtitle, atau naskah film.
- Jangan mengarang detail plot yang tidak didukung bahan pengguna.
- Sertakan arahan visual orisinal per bagian, bukan instruksi mengambil cuplikan film.
- Berikan hasil dengan heading yang jelas.
''';
      final response = await model.generateContent([Content.text(prompt)]);
      final result = response.text?.trim() ?? '';
      if (result.isEmpty) throw Exception('Gemini tidak mengembalikan naskah.');
      if (mounted) setState(() => _script = result);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ALPHA MOVIE RECAP AI',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF30205F), Color(0xFF151827)],
                  ),
                  border: Border.all(color: const Color(0xFF514080)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.movie_creation_outlined,
                        size: 34, color: Color(0xFFC4B5FD)),
                    SizedBox(height: 16),
                    Text('FILM MENJADI RECAP OTOMATIS',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    SizedBox(height: 8),
                    Text(
                      'Tempel link video. AI memahami isi film, memilih cuplikan asli yang penting, lalu menyusunnya menjadi video recap MP4.',
                      style: TextStyle(color: Color(0xFFC6C8D3)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text('LINK FILM / VIDEO', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              TextField(
                controller: _videoUrlController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  hintText: 'Tempel link video di sini',
                  prefixIcon: Icon(Icons.link),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _duration,
                decoration: const InputDecoration(labelText: 'Durasi recap'),
                items: ['1 menit', '3 menit', '5 menit', '10 menit'].map(
                  (v) => DropdownMenuItem(value: v, child: Text(v)),
                ).toList(),
                onChanged: _busy ? null : (v) {
                  if (v != null) setState(() => _duration = v);
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _processVideoLink,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.movie_filter_outlined),
                label: Text(_busy ? 'AI SEDANG MENGANALISIS FILM...' : 'BUAT VIDEO RECAP'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: const Color(0xFF7654DB),
                ),
              ),
              if (_busy) ...[
                const SizedBox(height: 14),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                const Text('Mengambil video, memahami cerita, memilih adegan, dan merender MP4. Proses dapat memerlukan waktu.',
                  style: TextStyle(color: Color(0xFFB7B9C8), fontSize: 12)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: const TextStyle(color: Color(0xFFFFB9B9))),
              ],
              if (_exportedVideoPath != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _shareExportedVideo,
                  icon: const Icon(Icons.share),
                  label: const Text('BAGIKAN VIDEO RECAP MP4'),
                ),
              ],
              const SizedBox(height: 28),
              const Divider(color: Color(0xFF292E42)),
              const Text('ALUR PEMROSESAN AI', style: TextStyle(fontWeight: FontWeight.bold)),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.link, color: Color(0xFFC4B5FD)),
                title: Text('1. Ambil video dari link'),
                subtitle: Text('Sumber publik yang dapat diakses dan boleh kamu gunakan.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.psychology, color: Color(0xFFC4B5FD)),
                title: Text('2. Pahami isi film'),
                subtitle: Text('Gemini menganalisis video lengkap dan urutan ceritanya.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.movie_filter, color: Color(0xFFC4B5FD)),
                title: Text('3. Pilih cuplikan asli'),
                subtitle: Text('AI menentukan bagian penting secara kronologis.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.video_file, color: Color(0xFFC4B5FD)),
                title: Text('4. Render video recap'),
                subtitle: Text('FFmpeg menyusun cuplikan menjadi satu file MP4.'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Catatan: hanya gunakan link video yang kamu miliki atau berhak olah. Video dengan DRM atau akses yang dibatasi tidak akan dibobol.',
                style: TextStyle(color: Color(0xFF9298AE), fontSize: 12),
              ),
            ],
          ),
        ),
      );
}
