import 'package:flutter/material.dart';

import 'artwork_doodle.dart';
import 'biome.dart';
import 'garden_world.dart';
import 'terrain_painter.dart';

/// Bir çizime dokununca açılan sayfa: kim çizmiş, yakınında kimler var,
/// mektup bırak.
Future<void> showArtworkSheet(
  BuildContext context, {
  required Artwork art,
  required List<Artwork> nearby,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ArtworkSheet(art: art, nearby: nearby),
  );
}

String _initial(String name) => name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

class _ArtworkSheet extends StatefulWidget {
  const _ArtworkSheet({required this.art, required this.nearby});
  final Artwork art;
  final List<Artwork> nearby;

  @override
  State<_ArtworkSheet> createState() => _ArtworkSheetState();
}

class _ArtworkSheetState extends State<_ArtworkSheet> {
  final _text = TextEditingController();
  bool _writing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final msg = _text.text.trim();
    if (msg.isEmpty) return;
    widget.art.letters.add(Letter(from: 'Sen', text: msg, at: DateTime.now()));
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('Mektubun ${widget.art.artist}\'e doğru yola çıktı')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFFBF2),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AspectRatio(
                aspectRatio: 1.6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: ArtworkDoodle(look: art.look),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                art.title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: art.biome.base,
                    child: Text(
                      _initial(art.artist),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(art.artist, style: const TextStyle(fontSize: 16)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: art.biome.base,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      art.biome.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              if (widget.nearby.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Bu alanda sergileyenler',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in widget.nearby)
                      Chip(
                        avatar: CircleAvatar(
                          backgroundColor: n.biome.base,
                          child: Text(
                            _initial(n.artist),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        label: Text(n.artist),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              if (!_writing)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => setState(() => _writing = true),
                    icon: const Icon(Icons.mail_outline_rounded),
                    label: const Text('Mektup bırak'),
                  ),
                )
              else ...[
                TextField(
                  controller: _text,
                  autofocus: true,
                  maxLines: 5,
                  minLines: 3,
                  maxLength: 400,
                  decoration: InputDecoration(
                    hintText: '${art.artist}\'e bir şeyler yaz...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Gönder'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
