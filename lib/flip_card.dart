import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'style.dart';

/// The back of a card: the same design everywhere it appears.
class CardBack extends StatelessWidget {
  final double iconSize;
  const CardBack({super.key, this.iconSize = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [night2, Color(0xFF242B3D)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.fromBorderSide(BorderSide(color: gold, width: 1)),
      ),
      child: Center(child: Icon(Icons.auto_awesome, color: gold, size: iconSize)),
    );
  }
}

/// The card art, decoded at the size it is drawn: a grid of 78 cards should
/// not hold 78 full-size bitmaps in memory.
///
/// One function, used by the card and by the screens that warm it before it is
/// shown. A precache at any other width is a different cache key and buys
/// nothing, which is why this is not written out twice.
ImageProvider cardImage(TarotCard card, double width, BuildContext context) => ResizeImage(
      AssetImage(card.assetPath()),
      width: (width * MediaQuery.of(context).devicePixelRatio).round(),
      allowUpscaling: false,
    );

/// Warm the exact image the card will ask for, and swallow a failure: a card
/// whose art cannot be decoded shows its own placeholder, and a precache that
/// fails must not take the screen down with it.
void warmCardImage(TarotCard card, double width, BuildContext context) {
  precacheImage(cardImage(card, width, context), context, onError: (_, __) {});
}

/// One card face, still. Face down it shows the back, face up the art.
class CardFace extends StatelessWidget {
  final TarotCard card;
  final bool reversed;
  final bool faceDown;
  final VoidCallback? onTurn;
  final double width;

  const CardFace({
    super.key,
    required this.card,
    required this.reversed,
    this.faceDown = false,
    this.onTurn,
    this.width = 220,
  });

  @override
  Widget build(BuildContext context) {
    final height = width * 1.68;
    return GestureDetector(
      onTap: faceDown ? onTurn : null,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: faceDown
            ? const CardBack()
            : RotatedBox(
                quarterTurns: reversed ? 2 : 0,
                child: Image(
                  image: cardImage(card, width, context),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => const Center(
                    child: Icon(Icons.image_not_supported_outlined, color: gold),
                  ),
                ),
              ),
      ),
    );
  }
}

/// A card that is turned rather than switched on: the face rotates in 3D,
/// the tap has weight, and the turn ends with a small haptic beat.
class FlipCard extends StatefulWidget {
  final TarotCard card;
  final bool reversed;
  final double width;

  /// When true the card is already turned (a card drawn earlier today, or a
  /// spread laid before this screen was built).
  final bool revealed;

  /// Turn by itself, a beat after it appears. Used when a card is dealt into
  /// a slot the reader just tapped.
  final bool autoStart;

  final VoidCallback? onRevealed;

  /// Called when the card is already face up and is tapped. The card is the
  /// target: its own detector takes the tap, so a wrapping detector would
  /// never see it.
  final VoidCallback? onOpen;

  const FlipCard({
    super.key,
    required this.card,
    required this.reversed,
    required this.width,
    this.revealed = false,
    this.autoStart = false,
    this.onRevealed,
    this.onOpen,
  });

  @override
  State<FlipCard> createState() => FlipCardState();
}

class FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  bool _pressed = false;

  bool get _isUp => _turn.value >= 0.5;

  @override
  void initState() {
    super.initState();
    if (widget.revealed) {
      _turn.value = 1;
    } else if (widget.autoStart) {
      Future.delayed(const Duration(milliseconds: 140), () {
        if (mounted && _turn.value == 0) _flip();
      });
    }
  }

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealed && _turn.value == 0) _turn.value = 1;
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _haptic(Future<void> Function() f) {
    if (kIsWeb) return;
    f().catchError((_) {});
  }

  /// Turn the card from outside, for a hint that says "turn it" but is not
  /// the card itself.
  Future<void> flip() => _flip();

  Future<void> _flip() async {
    if (_isUp || _turn.isAnimating) return;
    _haptic(HapticFeedback.mediumImpact);
    await _turn.forward();
    if (!mounted) return;
    _haptic(HapticFeedback.lightImpact);
    widget.onRevealed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width * 1.68;
    // Opaque: the card's own bounds are the target. A card turned face up is
    // drawn through a 180-degree rotateY transform, and a tap cannot be mapped
    // back through it, so the detector has to take the tap itself rather than
    // defer to the painted child.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        if (_isUp) {
          widget.onOpen?.call();
        } else {
          _flip();
        }
      },
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.width,
          height: height,
          child: AnimatedBuilder(
            animation: _turn,
            builder: (context, _) {
              final angle = _turn.value * math.pi;
              final faceUp = angle > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: faceUp
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: CardFace(
                          card: widget.card,
                          reversed: widget.reversed,
                          width: widget.width,
                        ),
                      )
                    : SizedBox(
                        width: widget.width,
                        height: height,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 8)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: const CardBack(),
                          ),
                        ),
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}
