import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/comic_chip.dart';
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/panel_effect.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

/// Changes how one moment looks in the comic. The event stays as it is.
class EditPanelPage extends StatefulWidget {
  final ComicMoment moment;
  final bool showPlace;

  /// Called for every change, so going back never loses anything.
  final ValueChanged<ComicMoment> onChanged;
  final VoidCallback onLeaveOut;

  /// Plays a sound word, like in the video.
  final ValueChanged<String> onListen;

  const EditPanelPage({
    super.key,
    required this.moment,
    required this.showPlace,
    required this.onChanged,
    required this.onLeaveOut,
    required this.onListen,
  });

  @override
  State<EditPanelPage> createState() => _EditPanelPageState();
}

class _EditPanelPageState extends State<EditPanelPage> {
  static const _panelSize = Size(450, 270);

  late ComicMoment _moment = widget.moment;
  late final _words = TextEditingController(text: _moment.words);
  late final _sound = TextEditingController(text: _moment.sound);

  /// The one it has now is the first, so it can be found.
  late final _pictures = [
    _moment.picture,
    ...pictures.keys.where((name) => name != widget.moment.picture),
  ];

  @override
  void dispose() {
    _words.dispose();
    _sound.dispose();
    super.dispose();
  }

  void _change(ComicMoment moment) {
    setState(() => _moment = moment);
    widget.onChanged(moment);
  }

  void _setSound(String sound) {
    _sound.text = sound;
    _change(_moment.copyWith(sound: sound));
    if (sound.isNotEmpty) widget.onListen(sound);
  }

  @override
  Widget build(BuildContext context) {
    final isPhoto = _moment.photoUrl != null;
    final aiSound = widget.moment.sound;
    final sounds = {if (aiSound.isNotEmpty) aiSound, ...comicSounds};

    return Desk(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          titleSpacing: 0,
          title: const FittedBox(child: StickerText('This panel', size: 32)),
        ),
        bottomNavigationBar: ColoredBox(
          color: AppColors.desk,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 17, 10),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  ComicButton(
                    'Leave it out',
                    textColor: AppColors.danger,
                    icon: const Icon(Icons.visibility_off, size: 20),
                    onPressed: () {
                      widget.onLeaveOut();
                      Navigator.pop(context);
                    },
                  ),
                  ComicButton.main(
                    'Done',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: LayoutBuilder(
          builder:
              (context, constraints) => Column(
                children: [
                  // Stays there while the choices scroll.
                  SizedBox(
                    height: min(constraints.maxHeight * 0.42, 260),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: _buildPanel(),
                    ),
                  ),
                  Expanded(
                    child: Material(
                      color: AppColors.paper,
                      shape: const Border(top: inkSide),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                        children: [
                          TextField(
                            controller: _words,
                            maxLines: null,
                            maxLength: 90,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Words',
                            ),
                            onChanged:
                                (words) =>
                                    _change(_moment.copyWith(words: words)),
                          ),
                          const SizedBox(height: 4),
                          _buildChips([
                            for (final shape in WordShape.values)
                              ComicChip(
                                shape.label,
                                isSelected: _moment.shape == shape,
                                onTap:
                                    () =>
                                        _change(_moment.copyWith(shape: shape)),
                              ),
                          ]),
                          const SizedBox(height: 22),
                          TextField(
                            controller: _sound,
                            maxLength: 14,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Sound',
                            ),
                            onChanged:
                                (sound) =>
                                    _change(_moment.copyWith(sound: sound)),
                          ),
                          const SizedBox(height: 4),
                          _buildChips([
                            ComicChip(
                              'None',
                              isSelected: _moment.sound.isEmpty,
                              onTap: () => _setSound(''),
                            ),
                            for (final sound in sounds)
                              ComicChip(
                                sound,
                                isSelected: _moment.sound == sound,
                                onTap: () => _setSound(sound),
                              ),
                          ]),
                          const SizedBox(height: 22),
                          const _Label('Effect'),
                          _buildChips([
                            for (final effect in PanelEffect.values)
                              ComicChip(
                                effect.label,
                                isSelected: _moment.effect == effect,
                                onTap:
                                    () => _change(
                                      _moment.copyWith(effect: effect),
                                    ),
                              ),
                          ]),
                          const SizedBox(height: 22),
                          if (isPhoto) ...[
                            const _Label('Photo'),
                            _buildChips([
                              ComicChip(
                                'Drawn',
                                isSelected: _moment.isDrawn,
                                onTap:
                                    () => _change(
                                      _moment.copyWith(isDrawn: true),
                                    ),
                              ),
                              ComicChip(
                                'Real',
                                isSelected: !_moment.isDrawn,
                                onTap:
                                    () => _change(
                                      _moment.copyWith(isDrawn: false),
                                    ),
                              ),
                            ]),
                          ] else ...[
                            const _Label('Drawing'),
                            _buildPictures(),
                            const SizedBox(height: 22),
                            const _Label('Background'),
                            _buildColors(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  Widget _buildPanel() {
    return FittedBox(
      child: MediaQuery.withNoTextScaling(
        child: SizedBox.fromSize(
          size: _panelSize,
          child: ComicPanel(
            shape: PanelShape(
              const Offset(4, 12),
              Offset(_panelSize.width - 4, 4),
              Offset(_panelSize.width - 4, _panelSize.height - 12),
              Offset(4, _panelSize.height - 4),
              kind: PanelKind.large,
            ),
            moment: _moment,
            showPlace: widget.showPlace,
          ),
        ),
      ),
    );
  }

  Widget _buildChips(List<Widget> chips) =>
      Wrap(spacing: 8, runSpacing: 8, children: chips);

  Widget _buildPictures() {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _pictures.length,
        separatorBuilder: (context, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final name = _pictures[i];
          final isSelected = _moment.picture == name;
          return Semantics(
            button: true,
            selected: isSelected,
            label: name,
            child: Material(
              color: isSelected ? AppColors.yellow : AppColors.paper,
              shape: const RoundedRectangleBorder(side: inkSide),
              child: InkWell(
                onTap: () => _change(_moment.copyWith(picture: name)),
                child: SizedBox.square(
                  dimension: 72,
                  child: SvgPicture.asset(pictureAsset(name)),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildColors() {
    return _buildChips([
      for (var color = 0; color < ComicBackground.count; color++)
        Semantics(
          button: true,
          selected: _moment.color % ComicBackground.count == color,
          label: 'Background ${color + 1}',
          child: GestureDetector(
            onTap: () => _change(_moment.copyWith(color: color)),
            child: Container(
              width: 56,
              height: 56,
              clipBehavior: Clip.hardEdge,
              foregroundDecoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.ink,
                  width:
                      _moment.color % ComicBackground.count == color ? 6 : 2.5,
                ),
              ),
              decoration: const BoxDecoration(),
              child: CustomPaint(painter: ComicBackground(color)),
            ),
          ),
        ),
    ]);
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: comicFont,
        fontSize: 22,
        height: 1.1,
        fontWeight: FontWeight.w400,
      ),
    ),
  );
}
