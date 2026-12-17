import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AkisApp());
}

class AkisApp extends StatelessWidget {
  const AkisApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Akış',
    theme: ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xFFB8F56A),
      useMaterial3: true,
    ),
    home: const Studio(),
  );
}

class Studio extends StatefulWidget {
  const Studio({super.key});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _scroll = ScrollController();
  SharedPreferencesAsync get _prefs => SharedPreferencesAsync();
  CameraController? _camera;
  List<CameraDescription> _cameras = [];
  late final Ticker _ticker;
  Duration? _lastTick;
  String _text =
      'Merhaba! Kanalıma hoş geldiniz.\n\nBugün sizlerle paylaşmak istediğim çok güzel bir konu var.\n\nRahat bir nefes alın, kameraya bakın ve kendi hızınızda anlatın.\n\nHazırsanız başlayalım!';
  String? _error;
  bool _playing = false, _busy = false, _recording = false, _mirror = false;
  double _speed = 35, _fontSize = 30, _opacity = .55;
  DateTime? _started;
  Timer? _clock;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    _load();
    _openCamera();
  }

  Future<void> _load() async {
    try {
      final text = await _prefs.getString('script');
      if (mounted && text != null) setState(() => _text = text);
    } catch (_) {
      /* Keep the editable default if local storage is unavailable. */
    }
  }

  void _tick(Duration elapsed) {
    final delta = _lastTick == null
        ? 0.0
        : (elapsed - _lastTick!).inMicroseconds / 1000000;
    _lastTick = elapsed;
    if (!_playing || !_scroll.hasClients) return;
    final next = (_scroll.offset + delta * _speed).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.jumpTo(next);
    if (next >= _scroll.position.maxScrollExtent) {
      setState(() => _playing = false);
    }
  }

  Future<void> _openCamera({CameraDescription? selected}) async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    final old = _camera;
    _camera = null;
    await old?.dispose();
    CameraController? controller;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw StateError('Bu cihazda kamera bulunamadı.');
      final camera =
          selected ??
          _cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => _cameras.first,
          );
      controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: true,
      );
      await controller.initialize();
      if (!mounted || generation != _generation) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _busy = false;
      });
    } catch (e) {
      await controller?.dispose();
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _error =
              'Kamera açılamadı. Ayarlardan kamera ve mikrofon izinlerini kontrol edin.\n$e';
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _suspend();
    }
    if (state == AppLifecycleState.resumed) {
      _openCamera();
    }
  }

  Future<void> _suspend() async {
    if (_recording) await _stopRecording(share: false);
    _playing = false;
    ++_generation;
    final camera = _camera;
    _camera = null;
    await camera?.dispose();
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _record() async {
    if (_busy || _camera == null) return;
    if (_recording) {
      await _stopRecording();
      return;
    }
    setState(() => _busy = true);
    try {
      await _camera!.startVideoRecording();
      await WakelockPlus.enable();
      _started = DateTime.now();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      if (mounted) {
        setState(() {
          _recording = true;
          _playing = true;
        });
      }
    } catch (e) {
      _message('Kayıt başlatılamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopRecording({bool share = true}) async {
    setState(() => _busy = true);
    try {
      final video = await _camera!.stopVideoRecording();
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/recordings');
      await folder.create(recursive: true);
      final saved = await File(video.path).copy(
        '${folder.path}/akis_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      _message('Video kaydedildi. Kayıtlar bölümünden paylaşabilirsin.');
      if (mounted) {
        setState(() {
          _recording = false;
          _playing = false;
        });
      }
      if (share && mounted) await _share(saved.path);
    } catch (e) {
      _message('Kayıt tamamlanamadı: $e');
    } finally {
      _clock?.cancel();
      await WakelockPlus.disable();
      if (mounted) {
        setState(() {
          _recording = false;
          _playing = false;
          _busy = false;
        });
      }
    }
  }

  Future<void> _share(String path) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path)],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _recordings() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/recordings');
    final files = await folder.exists()
        ? await folder.list().where((f) => f.path.endsWith('.mp4')).toList()
        : <FileSystemEntity>[];
    files.sort((a, b) => b.path.compareTo(a.path));
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 400,
          child: files.isEmpty
              ? const Center(child: Text('Henüz kayıt yok. İlk videonu çek!'))
              : ListView(
                  children: [
                    const ListTile(
                      title: Text('Kayıtların'),
                      subtitle: Text(
                        'Paylaşarak galeriye veya dosyalara kaydet.',
                      ),
                    ),
                    ...files.map(
                      (f) => ListTile(
                        leading: const Icon(Icons.movie_outlined),
                        title: Text(f.path.split('/').last.split('\\').last),
                        trailing: const Icon(Icons.ios_share),
                        onTap: () async {
                          try {
                            await _share(f.path);
                          } catch (e) {
                            _message('Paylaşılamadı: $e');
                          }
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _edit() async {
    final input = TextEditingController(text: _text);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konuşma metnin'),
        content: SizedBox(
          width: 500,
          child: TextField(
            controller: input,
            maxLines: 12,
            minLines: 6,
            decoration: const InputDecoration(
              hintText: 'Videoda söyleyeceklerini buraya yaz…',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await _prefs.setString('script', result);
      if (mounted) {
        setState(() {
          _text = result;
          _playing = false;
        });
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }
    }
  }

  void _settings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Widget slider(
            String label,
            double value,
            double min,
            double max,
            ValueChanged<double> change,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              Slider(
                value: value,
                min: min,
                max: max,
                onChanged: (v) {
                  setState(() => change(v));
                  update(() {});
                },
              ),
            ],
          );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  slider(
                    'Akış hızı · ${_speed.round()} piksel/sn',
                    _speed,
                    10,
                    100,
                    (v) => _speed = v,
                  ),
                  slider(
                    'Yazı boyutu · ${_fontSize.round()}',
                    _fontSize,
                    20,
                    56,
                    (v) => _fontSize = v,
                  ),
                  slider('Metin zemini', _opacity, .1, .9, (v) => _opacity = v),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Metni aynala'),
                    subtitle: const Text('Teleprompter aynası için'),
                    value: _mirror,
                    onChanged: (v) {
                      setState(() => _mirror = v);
                      update(() {});
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ++_generation;
    _ticker.dispose();
    _clock?.cancel();
    _scroll.dispose();
    _camera?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _started == null
        ? 0
        : DateTime.now().difference(_started!).inSeconds;
    return Scaffold(
      backgroundColor: const Color(0xFF00160E),
      body: Stack(
        children: [
          Positioned.fill(
            child: _camera?.value.isInitialized == true
                ? Center(
                    child: AspectRatio(
                      aspectRatio:
                          MediaQuery.orientationOf(context) ==
                              Orientation.portrait
                          ? 1 / _camera!.value.aspectRatio
                          : _camera!.value.aspectRatio,
                      child: CameraPreview(_camera!),
                    ),
                  )
                : const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF26382D), Color(0xFF101410)],
                      ),
                    ),
                  ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/branding/akis-header.png',
                          width: 36,
                          height: 36,
                          semanticLabel: 'Akış logosu',
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Akış',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 25,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const Spacer(),
                      if (_recording)
                        Text(
                          '● ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      IconButton(
                        tooltip: 'Kayıtlar',
                        onPressed: _recording ? null : _recordings,
                        icon: const Icon(Icons.video_library_outlined),
                      ),
                      IconButton(
                        tooltip: 'Ayarlar',
                        onPressed: _settings,
                        icon: const Icon(Icons.tune),
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(_error!, maxLines: 5),
                            TextButton(
                              onPressed: () => _openCamera(),
                              child: const Text('Tekrar dene'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: _opacity),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: LayoutBuilder(
                                builder: (context, constraints) =>
                                    Transform.flip(
                                      flipX: _mirror,
                                      child: ListView(
                                        controller: _scroll,
                                        padding: EdgeInsets.fromLTRB(
                                          24,
                                          60,
                                          24,
                                          constraints.maxHeight * .8,
                                        ),
                                        children: [
                                          Text(
                                            _text,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: _fontSize,
                                              height: 1.65,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              ),
                            ),
                            const Positioned(
                              top: 22,
                              left: 12,
                              child: Icon(
                                Icons.play_arrow,
                                size: 18,
                                color: Color(0xFFB8F56A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _playing
                      ? 'Metin akıyor · Dokunarak duraklat'
                      : 'Kendi hızında anlat.',
                  style: const TextStyle(color: Colors.white70),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: 'Metni düzenle',
                        onPressed: _recording ? null : _edit,
                        icon: const Icon(Icons.edit_note, size: 30),
                      ),
                      IconButton(
                        tooltip: 'Başa dön',
                        onPressed: () {
                          setState(() => _playing = false);
                          _scroll.jumpTo(0);
                        },
                        icon: const Icon(Icons.restart_alt),
                      ),
                      FilledButton.tonal(
                        onPressed: () {
                          setState(() => _playing = !_playing);
                          if (_playing) {
                            WakelockPlus.enable();
                          } else if (!_recording) {
                            WakelockPlus.disable();
                          }
                        },
                        child: Icon(_playing ? Icons.pause : Icons.play_arrow),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: _recording
                              ? Colors.red
                              : const Color(0xFFB8F56A),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.all(18),
                        ),
                        tooltip: _recording ? 'Kaydı bitir' : 'Video kaydet',
                        onPressed: _busy ? null : _record,
                        icon: Icon(
                          _recording ? Icons.stop : Icons.fiber_manual_record,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Kamerayı çevir',
                        onPressed: _recording || _busy || _cameras.length < 2
                            ? null
                            : () {
                                final current = _cameras.indexWhere(
                                  (c) => c.name == _camera?.description.name,
                                );
                                _openCamera(
                                  selected:
                                      _cameras[(current + 1) % _cameras.length],
                                );
                              },
                        icon: const Icon(Icons.flip_camera_ios_outlined),
                      ),
                    ],
                  ),
                ),
                if (_busy) const LinearProgressIndicator(minHeight: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
