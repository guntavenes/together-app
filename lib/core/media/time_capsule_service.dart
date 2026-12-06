import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/shared/domain/models.dart';

enum CapsulePeriod { weekly, monthly, yearly }

class TimeCapsuleService {
  static const _channel = MethodChannel('together/time_capsule_video');

  Future<File> createVideo({
    required CapsulePeriod period,
    required List<Memory> memories,
    required String coupleNames,
  }) async {
    final now = DateTime.now();
    final since = switch (period) {
      CapsulePeriod.weekly => now.subtract(const Duration(days: 7)),
      CapsulePeriod.monthly => DateTime(now.year, now.month - 1, now.day),
      CapsulePeriod.yearly => DateTime(now.year - 1, now.month, now.day),
    };
    final selected = memories
        .where((memory) => !memory.date.isBefore(since))
        .take(8)
        .toList(growable: false);
    if (selected.isEmpty) throw StateError('capsule_is_empty');

    final directory = await getTemporaryDirectory();
    final jobDirectory = Directory(
      '${directory.path}/capsule_${DateTime.now().millisecondsSinceEpoch}',
    );
    await jobDirectory.create(recursive: true);
    final frames = <File>[];
    frames.add(
      await _renderFrame(
        file: File('${jobDirectory.path}/000.png'),
        eyebrow: 'together.',
        title: _periodTitle(period),
        body: '$coupleNames\n${selected.length} güzel an',
        footer: DateFormat('dd.MM.yyyy').format(now),
        index: 0,
      ),
    );
    for (var index = 0; index < selected.length; index++) {
      final memory = selected[index];
      frames.add(
        await _renderFrame(
          file: File(
            '${jobDirectory.path}/${(index + 1).toString().padLeft(3, '0')}.png',
          ),
          eyebrow: memory.placeName ?? 'BİZİM ANIMIZ',
          title: memory.tag ?? memory.title,
          body: memory.description.isEmpty
              ? '${memory.rating ?? 0}/10 puan'
              : '${memory.description}\n\n${memory.rating ?? 0}/10 puan',
          footer: DateFormat('d MMMM yyyy', 'tr').format(memory.date),
          index: index + 1,
        ),
      );
    }
    frames.add(
      await _renderFrame(
        file: File('${jobDirectory.path}/999.png'),
        eyebrow: 'together.',
        title: 'Daha nice\nanılara.',
        body: 'Aşkımız, dünyamız.',
        footer: '#together',
        index: selected.length + 1,
      ),
    );

    final output = File('${jobDirectory.path}/together_capsule.mp4');
    final path = await _channel.invokeMethod<String>('encodeFrames', {
      'frames': frames.map((file) => file.path).toList(),
      'outputPath': output.path,
      'width': 1080,
      'height': 1920,
      'fps': 30,
      'secondsPerFrame': 2,
    });
    if (path == null || !await File(path).exists()) {
      throw StateError('video_encoding_failed');
    }
    return File(path);
  }

  Future<void> shareVideo(File file, Rect origin) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'video/mp4')],
        text: 'Bizim zaman kapsülümüz 💞 #together',
        title: 'together. zaman kapsülü',
        sharePositionOrigin: origin,
      ),
    );
  }

  Future<File> _renderFrame({
    required File file,
    required String eyebrow,
    required String title,
    required String body,
    required String footer,
    required int index,
  }) async {
    const width = 1080.0;
    const height = 1920.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));
    final gradient = ui.Gradient.linear(
      Offset(index.isEven ? 0 : width, 0),
      Offset(index.isEven ? width : 0, height),
      const [Color(0xFF2B1119), Color(0xFF7C1F3D), Color(0xFFFF9BB0)],
      const [0, .58, 1],
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..shader = gradient,
    );
    canvas.drawCircle(
      const Offset(920, 180),
      310,
      Paint()..color = Colors.white.withValues(alpha: .08),
    );
    canvas.drawCircle(
      const Offset(80, 1660),
      390,
      Paint()..color = Colors.white.withValues(alpha: .06),
    );
    _paragraph(canvas, eyebrow, const Offset(88, 170), 42, FontWeight.w800, .9);
    _paragraph(canvas, title, const Offset(88, 650), 92, FontWeight.w800, 1);
    _paragraph(canvas, body, const Offset(92, 1040), 42, FontWeight.w500, .82);
    _paragraph(canvas, footer, const Offset(92, 1700), 34, FontWeight.w600, .7);
    final image = await recorder.endRecording().toImage(
      width.toInt(),
      height.toInt(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('frame_render_failed');
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    image.dispose();
    return file;
  }

  void _paragraph(
    Canvas canvas,
    String text,
    Offset offset,
    double size,
    FontWeight weight,
    double opacity,
  ) {
    final builder =
        ui.ParagraphBuilder(
          ui.ParagraphStyle(maxLines: 6, textDirection: ui.TextDirection.ltr),
        )..pushStyle(
          ui.TextStyle(
            color: Colors.white.withValues(alpha: opacity),
            fontSize: size,
            fontWeight: weight,
            height: 1.16,
          ),
        );
    builder.addText(text);
    final paragraph = builder.build()
      ..layout(const ui.ParagraphConstraints(width: 900));
    canvas.drawParagraph(paragraph, offset);
  }

  String _periodTitle(CapsulePeriod period) => switch (period) {
    CapsulePeriod.weekly => 'Geçen\nhaftamız',
    CapsulePeriod.monthly => 'Bir ay\nbiz',
    CapsulePeriod.yearly => 'Bir yıl\nbirlikte',
  };
}
