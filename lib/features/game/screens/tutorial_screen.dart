import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../engine/models.dart';
import '../widgets/match_button.dart';
import '../widgets/stimulus_grid.dart';

class _Step {
  const _Step(
    this.text,
    this.cell,
    this.letter, {
    this.position = false,
    this.audio = false,
  });

  final String text;
  final int cell;
  final int letter;
  final bool position;
  final bool audio;
}

// Each step is compared with the one before it (1-back).
const _steps = [
  _Step(
    'In 1-Back you compare each turn with the turn just before it. '
    'Remember this square and this letter, then tap Next.',
    0,
    0,
  ),
  _Step('Same square as last turn? Tap Position.', 0, 1, position: true),
  _Step('Same letter as last turn? Tap Sound.', 5, 1, audio: true),
  _Step(
    'Both the same? Tap both buttons. This is a dual match.',
    5,
    1,
    position: true,
    audio: true,
  ),
  _Step('Nothing matches? Press nothing and tap Next.', 7, 4),
];

class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  int _index = 0;
  bool _position = false;
  bool _audio = false;
  String? _hint;

  bool get _done => _index >= _steps.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  void _speak() {
    if (mounted && !_done) {
      ref.read(audioProvider).speakLetter(_steps[_index].letter);
    }
  }

  void _press(StimulusStream stream) {
    ref.read(audioProvider).click();
    final step = _steps[_index];
    final isPosition = stream == StimulusStream.position;
    if (!(isPosition ? step.position : step.audio)) {
      setState(() => _hint = 'That one does not match. Look again.');
      return;
    }
    setState(() {
      _hint = null;
      isPosition ? _position = true : _audio = true;
    });
    if (_position == step.position && _audio == step.audio) _advance();
  }

  void _next() {
    final step = _steps[_index];
    if (step.position || step.audio) {
      setState(() => _hint = 'There is a match here. Tap it first.');
    } else {
      _advance();
    }
  }

  void _advance() {
    setState(() {
      _index++;
      _position = false;
      _audio = false;
      _hint = null;
    });
    _speak();
  }

  void _close() {
    ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(tutorialSeen: true));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final step = _done ? null : _steps[_index];
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref
              .read(settingsProvider.notifier)
              .change((v) => v.copyWith(tutorialSeen: true));
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('How to play'),
          actions: [TextButton(onPressed: _close, child: const Text('Skip'))],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: step == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'That is all. In N-Back you compare with N turns ago '
                        'instead of one, and the turns move by themselves.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _close,
                        child: const Text('Start training'),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Text(step.text, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(_hint ?? ' ', style: TextStyle(color: scheme.error)),
                      Text(
                        _index == 0
                            ? 'Letter: ${kLetters[step.letter]}'
                            : 'Before: ${kLetters[_steps[_index - 1].letter]}'
                                '  →  Now: ${kLetters[step.letter]}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      IconButton(
                        tooltip: 'Hear the letter again',
                        onPressed: _speak,
                        icon: const Icon(Icons.replay),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            if (_index > 0) ...[
                              Expanded(child: _grid(_steps[_index - 1])),
                              const Icon(Icons.arrow_forward),
                            ],
                            Expanded(child: _grid(step)),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _next,
                        child: const Text('Next'),
                      ),
                      const SizedBox(height: 12),
                      MatchButtons(
                        swap: s.swapButtons,
                        animate: s.animations,
                        onPosition: () => _press(StimulusStream.position),
                        onAudio: () => _press(StimulusStream.audio),
                        positionHighlight: _position ? scheme.primary : null,
                        audioHighlight: _audio ? scheme.primary : null,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _grid(_Step step) => Center(
        child: StimulusGrid(
          activeCell: step.cell,
          nineCells: false,
          showFixation: true,
          animate: false,
        ),
      );
}
