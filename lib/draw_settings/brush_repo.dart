import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'brush_preset.dart';

/// Kalem/silgi ayarlarının JSON dosyalarını yönetir.
///
/// * [userDirectory] verilmezse sadece yerleşik ayarlar ([BrushPreset.builtIns])
///   döner ve [save]/[delete] hata verir.
/// * Klasördeki her `.json` dosyası tek bir ayardır. Bozuk dosyalar atlanır,
///   diğerlerinin yüklenmesini engellemez.
/// * Dosyadaki `id`, yerleşik bir ayarla aynıysa yerleşik olanın yerine geçer
///   (yerleşik ayarı özelleştirmenin yolu budur; dosyayı silmek orijinaline döndürür).
class BrushRepository {
  BrushRepository({this.userDirectory});

  final Directory? userDirectory;

  Future<List<BrushPreset>> load() async {
    final byId = <String, BrushPreset>{
      for (final p in BrushPreset.builtIns) p.id: p,
    };

    final dir = userDirectory;
    if (dir != null && await dir.exists()) {
      final files = <File>[];
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.json')) files.add(entity);
      }
      files.sort((a, b) => a.path.compareTo(b.path));

      for (final file in files) {
        try {
          final decoded = jsonDecode(await file.readAsString());
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Kök nesne bir JSON object olmalı');
          }
          final preset = BrushPreset.fromJson(decoded);
          byId[preset.id] = preset;
        } catch (e) {
          debugPrint('Fırça dosyası atlandı (${file.path}): $e');
        }
      }
    }
    return byId.values.toList(growable: false);
  }

  /// `<klasör>/<id>.json` olarak yazar. Önce geçici dosyaya yazıp yeniden
  /// adlandırır; yazma yarıda kesilirse eski dosya bozulmaz.
  Future<void> save(BrushPreset preset) async {
    final dir = _requireDir();
    await dir.create(recursive: true);
    final target = File(_pathFor(dir, preset.id));
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(preset.toJson()),
      flush: true,
    );
    await tmp.rename(target.path);
  }

  Future<void> delete(String id) async {
    final dir = userDirectory;
    if (dir == null) return;
    final file = File(_pathFor(dir, id));
    if (await file.exists()) await file.delete();
  }

  Directory _requireDir() {
    final dir = userDirectory;
    if (dir == null) {
      throw StateError(
        'BrushRepository: kaydetmek için userDirectory verilmeli.',
      );
    }
    return dir;
  }

  String _pathFor(Directory dir, String id) {
    final safe = id.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return '${dir.path}${Platform.pathSeparator}$safe.json';
  }
}