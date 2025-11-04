import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MediaJournalApp());
}

class MediaJournalApp extends StatelessWidget {
  const MediaJournalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediaJournal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      home: const HomePage(),
    );
  }
}

enum PageMode { notes, camera, video }

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PageMode _mode = PageMode.notes;
  final TextEditingController _notesController = TextEditingController();
  String _loadedText = '';

  List<String> get _lines => _loadedText.isEmpty
      ? const []
      : _loadedText.split('\n').where((e) => e.trim().isNotEmpty).toList();

  Future<File> _notesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'notes.txt'));
  }

  Future<void> _saveNotes() async {
    final file = await _notesFile();
    await file.writeAsString(_notesController.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil disimpan!')),
      );
    }
  }

  Future<void> _loadNotes() async {
    try {
      final file = await _notesFile();
      if (await file.exists()) {
        final text = await file.readAsString();
        setState(() => _loadedText = text);
      } else {
        setState(() => _loadedText = '');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal memuat catatan: $e')));
      }
    }
  }

  final ImagePicker _picker = ImagePicker();
  File? _pickedImage;
  Future<void> _pickFromGallery() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.gallery);
    if (x != null && mounted) setState(() => _pickedImage = File(x.path));
  }

  Future<void> _pickFromCamera() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.camera);
    if (x != null && mounted) setState(() => _pickedImage = File(x.path));
  }

  late final VideoPlayerController _videoController;
  Future<void>? _videoInit;

  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.network(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    );
    _videoInit = _videoController.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _titleForMode(_mode),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<PageMode>(
            color: Colors.indigo.shade50,
            icon: const Icon(Icons.menu, color: Colors.white),
            onSelected: (m) => setState(() => _mode = m),
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: PageMode.notes, child: Text('Catatan')),
              PopupMenuItem(value: PageMode.camera, child: Text('Kamera')),
              PopupMenuItem(value: PageMode.video, child: Text('Video')),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff4e54c8), Color(0xff8f94fb)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  String _titleForMode(PageMode mode) {
    switch (mode) {
      case PageMode.notes:
        return '📝 Catatan Pribadi';
      case PageMode.camera:
        return '📸 Kamera & Galeri';
      case PageMode.video:
        return '🎬 Pemutar Video';
    }
  }

  Widget _buildBody() {
    switch (_mode) {
      case PageMode.notes:
        return _notesView();
      case PageMode.camera:
        return _cameraView();
      case PageMode.video:
        return _videoView();
    }
  }

  Widget _notesView() {
    return Column(
      children: [
        Card(
          elevation: 6,
          color: Colors.white.withOpacity(0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _notesController,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Tulis catatan di sini...',
                hintStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _saveNotes,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.indigo,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.save),
              label: const Text('Simpan'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _loadNotes,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.download),
              label: const Text('Muat'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Card(
            color: Colors.white.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: _lines.isEmpty
                ? const Center(
                    child: Text('Belum ada catatan tersimpan.',
                        style: TextStyle(color: Colors.white70)))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _lines.length,
                    itemBuilder: (ctx, i) => ListTile(
                      leading: const Icon(Icons.note, color: Colors.white),
                      title: Text(_lines[i],
                          style: const TextStyle(color: Colors.white)),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _cameraView() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              child: _pickedImage == null
                  ? const Text(
                      '📷 Belum ada gambar\nPilih dari kamera atau galeri',
                      key: ValueKey('empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(
                        _pickedImage!,
                        key: ValueKey('image'),
                        width: 260,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _pickFromCamera,
              icon: const Icon(Icons.photo_camera),
              label: const Text('Kamera'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.indigo,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _pickFromGallery,
              icon: const Icon(Icons.photo_library),
              label: const Text('Galeri'),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _videoView() {
    return Column(
      children: [
        FutureBuilder(
          future: _videoInit,
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            return ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: _videoController.value.aspectRatio,
                child: VideoPlayer(_videoController),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () {
            if (_videoController.value.isPlaying) {
              _videoController.pause();
            } else {
              _videoController.play();
            }
            setState(() {});
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.indigo,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          icon: Icon(
            _videoController.value.isPlaying ? Icons.pause : Icons.play_arrow,
          ),
          label: Text(
            _videoController.value.isPlaying ? 'Pause' : 'Play',
          ),
        ),
      ],
    );
  }
}
