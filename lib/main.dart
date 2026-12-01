import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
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
  final _notes = TextEditingController();
  final _apiKey = TextEditingController();
  final _appId = TextEditingController();
  final _projectId = TextEditingController();
  final _senderId = TextEditingController();
  final _debugToken = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;

  String _duration = '5 menit';
  String? _script;
  Uint8List? _visualBytes;
  String? _error;
  bool _busy = false;
  bool _configured = false;
  bool _appCheckActivated = false;

  @override
  void initState() {
    super.initState();
    _loadConfig();
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setCancelHandler((_) {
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
      if (mounted) setState(() => _visualBytes = images.first.data);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Pembuatan visual gagal: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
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
          .replaceAll(RegExp(r'\\s+'), ' ')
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
              const Text('01  SUMBER CERITA',
                  style: TextStyle(fontWeight: FontWeight.bold)),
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
              const Text('02  PENGATURAN VIDEO',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _duration,
                decoration: const InputDecoration(labelText: 'Durasi target'),
                items: ['1 menit', '3 menit', '5 menit', '10 menit']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _duration = v);
                },
              ),
              const SizedBox(height: 18),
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
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _generateOriginalVisual,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Buat visual CGI orisinal dengan AI'),
                ),
                if (_visualBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(_visualBytes!, fit: BoxFit.cover),
                  ),
                ],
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
                title: Text('Original CGI Visual Generator'),
                subtitle: Text('Gemini Nano Banana 2.1 — gambar orisinal'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.radio_button_unchecked),
                title: Text('AI Voice & Video Renderer'),
                subtitle: Text('Narasi suara dan ekspor video MP4'),
              ),
            ],
          ),
        ),
      );
}
