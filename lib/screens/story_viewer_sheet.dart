import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../theme/app_theme.dart';

class StoryViewerSheet extends StatefulWidget {
  const StoryViewerSheet({
    super.key,
    required this.story,
    required this.displayName,
    required this.avatarEmoji,
    required this.onClose,
  });

  final StoryBubble story;
  final String displayName;
  final String avatarEmoji;
  final VoidCallback onClose;

  @override
  State<StoryViewerSheet> createState() => _StoryViewerSheetState();
}

class _StoryViewerSheetState extends State<StoryViewerSheet> {
  int _slideIndex = 0;

  void _next() {
    if (_slideIndex < widget.story.slides.length - 1) {
      setState(() => _slideIndex++);
    } else {
      widget.onClose();
    }
  }

  void _prev() {
    if (_slideIndex > 0) setState(() => _slideIndex--);
  }

  @override
  Widget build(BuildContext context) {
    final slide = widget.story.slides[_slideIndex];

    return Material(
      color: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Row(
                    children: List.generate(widget.story.slides.length, (i) {
                      return Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: i <= _slideIndex ? Colors.white : Colors.white24,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white24,
                        child: Text(widget.avatarEmoji, style: const TextStyle(fontSize: 16)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.displayName,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            Text(
                              '${widget.story.themeEmoji} ${widget.story.themeLabel}',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(slide, style: const TextStyle(fontSize: 96)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Thème : ${widget.story.themeLabel} ${widget.story.themeEmoji} — croise avec la bio du profil.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, height: 1.4),
                  ),
                ),
              ],
            ),
            Positioned.fill(
              child: Row(
                children: [
                  Expanded(flex: 1, child: GestureDetector(onTap: _prev, behavior: HitTestBehavior.translucent)),
                  Expanded(flex: 2, child: GestureDetector(onTap: _next, behavior: HitTestBehavior.translucent)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
