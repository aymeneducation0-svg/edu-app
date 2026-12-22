import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

const listUrl =
    'https://raw.githubusercontent.com/aymeneducation0-svg/edu-app/main/files.json';

void main() => runApp(MaterialApp(
      title: 'ትምህርት',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1B5E4B)),
      home: const Home(),
    ));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List items = [];
  Directory? dir;
  final progress = <String, double>{};
  String message = 'በመጫን ላይ...';

  @override
  void initState() {
    super.initState();
    load();
  }

  File fileFor(Map item) =>
      File('${dir!.path}/${Uri.parse(item['url']).pathSegments.last}');

  Future<void> load() async {
    dir = await getApplicationDocumentsDirectory();
    final cache = File('${dir!.path}/list_cache.json');
    try {
      final res = await Dio().get<String>(listUrl,
          options: Options(responseType: ResponseType.plain));
      items = jsonDecode(res.data!);
      await cache.writeAsString(res.data!);
    } catch (_) {
      if (await cache.exists()) {
        items = jsonDecode(await cache.readAsString());
      }
    }
    message = 'ዝርዝሩ አልተገኘም። ኢንተርኔት ያብሩና ወደ ታች ይሳቡ።';
    if (mounted) setState(() {});
  }

  Future<void> download(Map item) async {
    final url = item['url'] as String;
    final file = fileFor(item);
    setState(() => progress[url] = 0);
    try {
      await Dio().download(url, '${file.path}.part',
          onReceiveProgress: (got, total) {
        if (total > 0 && mounted) setState(() => progress[url] = got / total);
      });
      await File('${file.path}.part').rename(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('ማውረድ አልተሳካም። ኢንተርኔትዎን ይፈትሹ።')));
      }
    }
    if (mounted) setState(() => progress.remove(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ትምህርቶች')),
      body: RefreshIndicator(
        onRefresh: load,
        child: items.isEmpty
            ? ListView(children: [
                Padding(
                    padding: const EdgeInsets.all(24), child: Text(message))
              ])
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final item = items[i] as Map;
                  final saved = fileFor(item).existsSync();
                  final p = progress[item['url']];
                  final icon = item['type'] == 'pdf'
                      ? Icons.picture_as_pdf
                      : item['type'] == 'video'
                          ? Icons.play_circle
                          : Icons.image;
                  return ListTile(
                    leading: Icon(icon),
                    title: Text(item['title']),
                    subtitle: p != null
                        ? LinearProgressIndicator(value: p)
                        : Text(saved ? 'ወርዷል' : 'ለማውረድ ይንኩ'),
                    trailing:
                        Icon(saved ? Icons.check_circle : Icons.download),
                    onTap: p != null
                        ? null
                        : saved
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => Viewer(item['title'],
                                        item['type'], fileFor(item))))
                            : () => download(item),
                  );
                },
              ),
      ),
    );
  }
}

class Viewer extends StatelessWidget {
  const Viewer(this.title, this.type, this.file, {super.key});
  final String title, type;
  final File file;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: type == 'pdf'
            ? PDFView(filePath: file.path)
            : type == 'video'
                ? Video(file)
                : Center(child: InteractiveViewer(child: Image.file(file))),
      );
}

class Video extends StatefulWidget {
  const Video(this.file, {super.key});
  final File file;
  @override
  State<Video> createState() => _VideoState();
}

class _VideoState extends State<Video> {
  late final VideoPlayerController c = VideoPlayerController.file(widget.file);

  @override
  void initState() {
    super.initState();
    c.initialize().then((_) {
      if (mounted) setState(() => c.play());
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return GestureDetector(
      onTap: () => c.value.isPlaying ? c.pause() : c.play(),
      child: Center(
        child: AspectRatio(
          aspectRatio: c.value.aspectRatio,
          child: Stack(alignment: Alignment.bottomCenter, children: [
            VideoPlayer(c),
            VideoProgressIndicator(c, allowScrubbing: true),
          ]),
        ),
      ),
    );
  }
}
