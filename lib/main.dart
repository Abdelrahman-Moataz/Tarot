import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'info.dart';

import 'draw.dart';
import 'flip_card.dart';
import 'magician.dart';
import 'music.dart';
import 'reader.dart';
import 'reading_screen.dart';
import 'share_reading.dart';
import 'models.dart';
import 'notifications.dart';
import 'style.dart';

void main() {
  runApp(const TarotApp());
}

String arDigits(String input) {
  const western = '0123456789';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  return input.split('').map((ch) {
    final i = western.indexOf(ch);
    return i == -1 ? ch : arabic[i];
  }).join();
}

const _ink = ink;
const _gold = gold;
const _night = night;
const _night2 = night2;

ThemeData tarotTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: _night,
    colorScheme: base.colorScheme.copyWith(primary: _gold, surface: _night2),
    textTheme: base.textTheme.apply(fontFamily: 'Tajawal', bodyColor: _ink, displayColor: _ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 18, color: _ink, fontWeight: FontWeight.w500),
    ),
  );
}

class TarotApp extends StatelessWidget {
  const TarotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تاروت',
      debugShowCheckedModeBanner: false,
      theme: tarotTheme(),
      locale: const Locale('ar'),
      // No music on the way in: the track is fetched only when the speaker is
      // tapped. See Music.
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: kIsWeb
          ? (const String.fromEnvironment('START_VIEW').isEmpty
              ? const LandingScreen()
              : Shell(
                  initialTab: const String.fromEnvironment('START_VIEW') == 'spread' ? 1 : 0,
                  autoLay: const String.fromEnvironment('START_VIEW') == 'spread',
                ))
          : const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  final int initialTab;
  final bool autoLay;
  const Shell({super.key, this.initialTab = 0, this.autoLay = false});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _tab = widget.initialTab;
  List<TarotCard>? _deck;

  /// A tab is built the first time it is opened, and stays alive after that.
  ///
  /// IndexedStack built all three at once, so opening the app painted the
  /// library's grid off-screen and fetched the first fifteen card images -
  /// about 1.5MB - for a tab nobody had asked for yet.
  final Set<int> _opened = {};

  @override
  void initState() {
    super.initState();
    _opened.add(_tab);
    Deck.load().then((d) {
      if (mounted) setState(() => _deck = d);
    });
  }

  void _select(int i) => setState(() {
        _tab = i;
        _opened.add(i);
      });

  @override
  Widget build(BuildContext context) {
    if (_deck == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: _gold)));
    }
    final pages = [
      DailyScreen(deck: _deck!),
      SpreadScreen(deck: _deck!, autoLay: widget.autoLay),
      LibraryScreen(deck: _deck!),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TopBar(),
            Expanded(
              child: Stack(
                children: [
                  for (var i = 0; i < pages.length; i++)
                    if (_opened.contains(i))
                      Offstage(offstage: _tab != i, child: pages[i]),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: TarotNavBar(index: _tab, onSelect: _select),
    );
  }
}

/// The one strip every screen shares: the app's name, and the two switches
/// that are about the app itself rather than the screen - the privacy note and
/// the music. It used to be a floating speaker pinned over the page, which put
/// it on top of the first card in the library and over the spread's heading.
class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 16, 0),
      child: Row(
        children: [
          const Text('تاروت',
              style: TextStyle(fontSize: 15, color: _gold, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
          const Spacer(),
          IconButton(
            tooltip: 'معلومات',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            color: muted,
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const InfoScreen()),
            ),
          ),
          const MusicButton(),
        ],
      ),
    );
  }
}

class DailyScreen extends StatefulWidget {
  final List<TarotCard> deck;
  const DailyScreen({super.key, required this.deck});
  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  final _cardKey = GlobalKey<FlipCardState>();
  bool _drawn = false;
  late DrawnCard _today;
  int? _hour;
  int? _minute;
  bool? _scheduled;

  String get _key => 'daily_drawn_${DailyDraw.dateKey(DateTime.now())}';

  @override
  void initState() {
    super.initState();
    _today = DailyDraw.draw(widget.deck, DateTime.now());
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _drawn = prefs.getBool(_key) ?? false;
        _hour = prefs.getInt(Reminders.prefsHour);
        _minute = prefs.getInt(Reminders.prefsMinute);
      });
      _refreshSchedule();
      // Decode today's art while the card is still face down, so turning it
      // shows the card and not a black rectangle: on the web the art is a
      // fetch and a decode, and the turn takes 560ms.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        warmCardImage(_today.card, 240, context);
      });
    });
  }

  Future<void> _refreshSchedule() async {
    if (!Reminders.supported) return;
    final has = await Reminders.hasScheduled();
    if (mounted) setState(() => _scheduled = has);
  }

  Future<void> _turn() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
    if (mounted) setState(() => _drawn = true);
    // A reminder to do something already done is the fastest way to get
    // notifications switched off, so today's is dropped and tomorrow's kept.
    if (Reminders.supported && _hour != null && _minute != null) {
      await Reminders.skipToday(hour: _hour!, minute: _minute!);
    }
  }

  String _fmt(int h, int m) {
    final suffix = h < 12 ? 'ص' : 'م';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:${m.toString().padLeft(2, '0')} $suffix';
  }

  Future<void> _testReminder() async {
    final granted = await Reminders.requestPermission();
    if (!mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(Reminders.lastError == null
            ? 'مفيش إذن تنبيهات، افتحه من إعدادات الموبايل الأول.'
            : 'التنبيهات مش شغالة: ${Reminders.lastError}'),
      ));
      return;
    }
    final ok = await Reminders.showTest();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'بعتناه. لو مش ظهر، شوف إعدادات التنبيهات للموبايل.'
          : 'التنبيه ما اتبعتش: ${Reminders.lastError}'),
    ));
  }

  Future<void> _pickReminder() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour ?? 9, minute: _minute ?? 0),
      helpText: 'اختار وقت التنبيه',
    );
    if (picked == null || !mounted) return;
    final granted = await Reminders.requestPermission();
    if (!mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('من غير إذن التنبيهات مش هينفع ننبهك. تقدر تفتحه من إعدادات الموبايل.'),
      ));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(Reminders.prefsHour, picked.hour);
    await prefs.setInt(Reminders.prefsMinute, picked.minute);
    final ok = await Reminders.scheduleDaily(
      hour: picked.hour,
      minute: picked.minute,
      fromTomorrow: _drawn,
    );
    if (!mounted) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
    await _refreshSchedule();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('التنبيه ماتسجلش: ${Reminders.lastError}'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const Text('كارت النهاردة', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(arDigits(DailyDraw.dateKey(DateTime.now())), style: const TextStyle(fontSize: 12, color: Color(0xFF9AA0B0))),
        const SizedBox(height: 24),
        Center(
          child: FlipCard(
            key: _cardKey,
            card: _today.card,
            reversed: _today.reversed,
            width: 240,
            revealed: _drawn,
            onRevealed: _turn,
          ),
        ),
        const SizedBox(height: 18),
        if (!_drawn)
          Center(
            child: GestureDetector(
              onTap: () => _cardKey.currentState?.flip(),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                child: Text('اقلب الكارت',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 15,
                        color: _gold,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          )
        else
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
            ),
            // The reading is the point of turning the card, so it arrives with
            // it: one tap from opening the app to the text, with no second
            // button and no screen to come back from.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 22),
                Text(
                  '${_today.card.nameAr} · ${_today.reversed ? 'مقلوب' : 'طالع'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SuitColour.of(_today.card),
                  ),
                ),
                const SizedBox(height: 10),
                for (final p in _today.card.reading(_today.reversed).split('\n\n'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      p,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.85,
                        color: SuitColour.inkOf(_today.card),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                const Text('كارت واحد بس في اليوم. كارت بكرة هييجي بعد نص الليل.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF9AA0B0))),
              ],
            ),
          ),
        if (Reminders.supported) ...[
          const SizedBox(height: 24),
          const Divider(color: Color(0xFF2A3040)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active_outlined, color: _gold),
            title: const Text('تنبيه يومي', style: TextStyle(fontSize: 15)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hour == null
                      ? 'من غير تنبيه'
                      : 'كل يوم ${_fmt(_hour!, _minute ?? 0)} · ${Reminders.nextFireLabel(_hour!, _minute ?? 0)}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF9AA0B0)),
                ),
                if (_hour != null)
                  Text(
                    '${_scheduled == null ? 'بنتأكد…' : (_scheduled! ? 'مجدول في النظام' : 'مش مجدول في النظام')} · ${Reminders.timezoneName()}',
                    style: TextStyle(
                      fontSize: 11,
                      color: _scheduled == false ? const Color(0xFFE08A6A) : const Color(0xFF6F7686),
                    ),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: _testReminder,
                  child: const Text('جرّب',
                      style: TextStyle(fontFamily: 'Tajawal', color: Color(0xFF9AA0B0))),
                ),
                TextButton(
                  onPressed: _pickReminder,
                  child: Text(_hour == null ? 'اختار الوقت' : 'تغيير',
                      style: const TextStyle(fontFamily: 'Tajawal', color: _gold)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class SpreadScreen extends StatefulWidget {
  final List<TarotCard> deck;
  final bool autoLay;
  const SpreadScreen({super.key, required this.deck, this.autoLay = false});
  @override
  State<SpreadScreen> createState() => _SpreadScreenState();
}

class _SpreadScreenState extends State<SpreadScreen> with TickerProviderStateMixin {
  List<DrawnCard>? _spread;
  int _laid = 0;
  final _question = TextEditingController();
  ReaderResult? _reading;
  bool _readingBusy = false;

  Future<void> _readSpread() async {
    if (_spread == null || _readingBusy) return;
    setState(() {
      _readingBusy = true;
      _reading = null;
    });
    final cards = [
      for (var i = 0; i < _spread!.length; i++)
        ReaderCard(position: Spread.positions[i], card: _spread![i].card, reversed: _spread![i].reversed),
    ];
    final result = await Reader.read(question: _question.text, cards: cards);
    if (!mounted) return;
    setState(() {
      _reading = result;
      _readingBusy = false;
    });
  }
  int _drawingIndex = -1;

  final _playKey = GlobalKey();
  final _ballKey = GlobalKey();
  final _slotKeys = List.generate(3, (_) => GlobalKey());

  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );
  @override
  void initState() {
    super.initState();
    if (widget.autoLay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _spread = Spread.lay(widget.deck, 3);
          _laid = 3;
        });
      });
    }
  }

  @override
  void dispose() {
    _question.dispose();
    _draw.dispose();
    super.dispose();
  }

  /// One tap lays the whole spread. It used to take three taps on the same
  /// ball, one card each, which asked the person to do the same thing three
  /// times to get one answer.
  void _tap() {
    if (_laid >= 3 || _drawingIndex >= 0) return;
    if (!kIsWeb) HapticFeedback.mediumImpact();
    _drawAll();
  }

  Future<void> _drawAll() async {
    while (_laid < 3) {
      await _drawCard();
      if (!mounted || _laid >= 3) return;
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }

  /// One tap on the ball draws exactly one card: it comes up out of the ball,
  /// travels to the next empty slot, and turns itself when it lands.
  Future<void> _drawCard() async {
    setState(() {
      if (_spread == null) {
        _spread = Spread.lay(widget.deck, 3);
        // Warm the three faces while the backs are in flight: the turn at the
        // end of the flight must show the card, not a black rectangle.
        for (final d in _spread!) {
          warmCardImage(d.card, 94, context);
        }
      }
      _drawingIndex = _laid;
    });
    await _draw.forward(from: 0);
    if (!mounted) return;
    if (!kIsWeb) HapticFeedback.lightImpact();
    setState(() {
      _laid += 1;
      _drawingIndex = -1;
    });
  }

  Rect? _rectInPlay(GlobalKey key) {
    final play = _playKey.currentContext?.findRenderObject() as RenderBox?;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (play == null || box == null) return null;
    final topLeft = play.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  Widget _slots(double slotW, double slotH) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++)
          SizedBox(
            width: slotW,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: slotW,
                  height: slotH,
                  child: KeyedSubtree(
                    key: _slotKeys[i],
                    child: (_spread != null && i < _laid)
                        ? Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SuitColour.of(_spread![i].card), width: 2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: FlipCard(
                                key: ValueKey('slot-$i'),
                                card: _spread![i].card,
                                reversed: _spread![i].reversed,
                                width: slotW - 10,
                                autoStart: true,
                                onOpen: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ReadingScreen(
                                      card: _spread![i].card,
                                      reversed: _spread![i].reversed,
                                      position: Spread.positions[i],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : _EmptySlot(width: slotW),
                  ),
                ),
                // What the card is, and what it is standing in for. The card
                // stays the thing you touch: the two lines under it are text,
                // not a button, so a tap here does nothing at all.
                if (_spread != null && i < _laid) ...[
                  const SizedBox(height: 9),
                  Text(
                    Spread.positions[i],
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: gold,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _spread![i].card.nameAr,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    // The magician owns the bottom of the screen while there are cards to
    // draw, because tapping him is the only thing to do. Once the three are
    // out he is gone: the reading is what the screen is for, and he was
    // sitting on the first paragraph of it.
    final magH = (screenH * 0.30).clamp(150.0, 260.0).toDouble();
    const slotW = 104.0;
    final slotH = slotW * 1.68;

    // The magician is pinned to the bottom of the screen, not to the end of the
    // list: with no cards laid yet the list is short, and a magician that
    // floats up at two thirds of the screen leaves the bottom third empty.
    // The card's flight starts from the ball's own rect, so it works the same
    // whether the ball sits inside the list or over it.
    return Stack(
      key: _playKey,
      clipBehavior: Clip.none,
      children: [
        Column(
          children: [
            // One scroll view for the whole page: the header, the question,
            // the cards and the reading all live in it and it sizes to its
            // content. When the reading block had an Expanded of its own it
            // was handed whatever height was left over - on his phone about
            // 80px - so three readings of 350 characters each were laid out
            // inside a strip too short to show them, and the first line was
            // clipped to a row of glyph tops that read as dots.
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تلات كروت', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                        SizedBox(height: 6),
                        Text('دوس على الكورة والتلاتة هيطلعوا مع بعض.',
                            style: TextStyle(fontSize: 14, color: Color(0xFF9AA0B0), height: 1.6)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _slots(slotW, slotH),
                  ),
                  if (_laid == 3) ...[
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _question,
                        textDirection: TextDirection.rtl,
                        maxLength: 200,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'لو عندك سؤال، اكتبه هنا (اختياري)',
                          hintStyle: const TextStyle(fontSize: 15, color: muted),
                          counterText: '',
                          isDense: true,
                          filled: true,
                          fillColor: night2,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: hair),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: hair),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _SpreadReading(
                        busy: _readingBusy,
                        result: _reading,
                        cards: [
                          for (var i = 0; i < _spread!.length; i++)
                            ReaderCard(
                              position: Spread.positions[i],
                              card: _spread![i].card,
                              reversed: _spread![i].reversed,
                            ),
                        ],
                        onRead: _readSpread,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: SizedBox(
                key: _ballKey,
                width: double.infinity,
                height: _laid == 3 ? 0 : magH,
                child: _laid == 3
                    ? null
                    : AnimatedBuilder(
                        animation: _draw,
                        builder: (context, _) => MagicianBall(
                          height: magH,
                          draw: _drawingIndex >= 0 ? _draw.value : 0,
                          onTap: _tap,
                        ),
                      ),
              ),
            ),
          ],
        ),
        // the card on its way out of the ball
        AnimatedBuilder(
          animation: _draw,
          builder: (context, _) {
            if (_drawingIndex < 0) return const SizedBox.shrink();
            final from = _rectInPlay(_ballKey);
            final to = _rectInPlay(_slotKeys[_drawingIndex]);
            if (from == null || to == null) return const SizedBox.shrink();
            final t = Curves.easeOutCubic.transform(_draw.value);
            final startCenter = Offset(from.center.dx, from.top + from.height * MagicianBall.ballYFactor);
            final endCenter = to.center;
            final center = Offset.lerp(startCenter, endCenter, t)!;
            final scale = 0.16 + 0.84 * t;
            final w = slotW * scale;
            final h = slotH * scale;
            return Positioned(
              left: center.dx - w / 2,
              top: center.dy - h / 2,
              width: w,
              height: h,
              child: IgnorePointer(
                child: Opacity(
                  opacity: (0.25 + 0.75 * t).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: (1 - t) * 0.18,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12 * scale),
                      child: const CardBack(iconSize: 18),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The slot a card will land in: the shape of a card, and nothing else.
class _EmptySlot extends StatelessWidget {
  final double width;
  const _EmptySlot({required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hair, width: 1),
        color: night2.withValues(alpha: 0.35),
      ),
    );
  }
}

class LibraryScreen extends StatefulWidget {
  final List<TarotCard> deck;
  const LibraryScreen({super.key, required this.deck});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

/// The 78 cards, with a row of suit filters on top. Scrolling past 78 cards to
/// find one is the whole cost of this screen, and five taps remove it.
class _LibraryScreenState extends State<LibraryScreen> {
  static const _filters = <String, String>{
    'all': 'الكل',
    'major': 'الكبار',
    'wands': 'العصي',
    'cups': 'الكؤوس',
    'swords': 'السيوف',
    'pentacles': 'الدراهم',
  };

  String _filter = 'all';

  bool _match(TarotCard c) {
    if (_filter == 'all') return true;
    if (_filter == 'major') return SuitColour.isMajor(c);
    return c.suit == _filter;
  }

  Widget _chip(String key, String label) {
    final selected = _filter == key;
    return Material(
      color: selected ? gold.withValues(alpha: 0.18) : night2,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _filter = key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? gold : hair),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? gold : muted,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.deck.where(_match).toList(growable: false);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in _filters.entries) _chip(f.key, f.value),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.62,
              crossAxisSpacing: 12,
              mainAxisSpacing: 14,
            ),
            itemCount: cards.length,
            itemBuilder: (context, i) {
              final card = cards[i];
              return GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CardDetailScreen(card: card),
                )),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: CardFace(card: card, reversed: false, width: 200)),
                    const SizedBox(height: 6),
                    Text(card.nameAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _ink)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class CardDetailScreen extends StatefulWidget {
  final TarotCard card;
  const CardDetailScreen({super.key, required this.card});
  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  bool _reversed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.card.nameAr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(child: CardFace(card: widget.card, reversed: _reversed, width: 200)),
          const SizedBox(height: 18),
          Center(
            child: SegmentedButton<bool>(
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: _gold.withValues(alpha: 0.22),
                foregroundColor: _ink,
                side: const BorderSide(color: Color(0xFF2A3040)),
              ),
              segments: const [
                ButtonSegment(value: false, label: Text('طالع')),
                ButtonSegment(value: true, label: Text('مقلوب')),
              ],
              selected: {_reversed},
              onSelectionChanged: (s) => setState(() => _reversed = s.first),
            ),
          ),
          const SizedBox(height: 20),
          ReadButton(card: widget.card, reversed: _reversed),
          const SizedBox(height: 24),
          Text(widget.card.themesAr.join(' · '),
              style: const TextStyle(fontSize: 13, color: Color(0xFF9AA0B0))),
        ],
      ),
    );
  }
}

/// The front door for the website: what this is, how to draw, and the Android
/// download. The app itself is one tap away, same code, same rules.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  /// Filled in when the APK release exists; until then the button says so
  /// rather than pointing at a link that does not resolve.
  static const String apkUrl = String.fromEnvironment('APK_URL');

  /// The 32-bit build, for phones that cannot take the arm64 one. Empty until
  /// the release carries it, and the link stays hidden until then.
  static const String apkUrl32 = String.fromEnvironment('APK_URL_32');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: _gold, size: 34),
                  const SizedBox(height: 18),
                  const Text('تاروت', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  const Text(
                    '٧٨ كارت من ديك رايدر وايت الأصلي، وقراءة بالمصري لكل كارت في الوضعين: طالع ومقلوب.',
                    style: TextStyle(fontSize: 16, height: 1.8, color: Color(0xFFC9CBD6)),
                  ),
                  const SizedBox(height: 28),
                  _step('١', 'اطلب كارت النهاردة', 'كارت واحد في اليوم، وبيتغير بعد نص الليل. مش هتقدر تسحب تاني.'),
                  _step('٢', 'أو اطلب تلات كروت', 'الماضي، الحاضر، والمستقبل. دوسة واحدة والتلاتة بيطلعوا مع بعض.'),
                  _step('٣', 'اقرا القراءة', 'كل كارت ليه قراءة بالمصري طالع ومقلوب، والتلاتة مع بعض ليهم قراءة واحدة.'),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _night,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const Shell()),
                      ),
                      child: const Text('ابدأ',
                          style: TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        side: const BorderSide(color: Color(0xFF3A4152)),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: apkUrl.isEmpty
                          ? null
                          : () => launchUrl(
                                Uri.parse(apkUrl),
                                mode: LaunchMode.externalApplication,
                              ),
                      icon: const Icon(Icons.android, size: 20),
                      label: Text(
                        apkUrl.isEmpty ? 'نسخة الأندرويد قريب' : 'نزّل نسخة الأندرويد',
                        style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15),
                      ),
                    ),
                  ),
                  if (apkUrl32.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed: () => launchUrl(
                          Uri.parse(apkUrl32),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text('موبايل قديم؟ النسخة الخفيفة',
                            style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF9AA0B0))),
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  const Text('مجاني، من غير إعلانات، ومن غير حساب.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF9AA0B0))),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                        ),
                        child: const Text('الخصوصية',
                            style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF9AA0B0))),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
                        ),
                        child: const Text('عن التطبيق',
                            style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF9AA0B0))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(String n, String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _gold.withValues(alpha: 0.6)),
              ),
              child: Text(n, style: const TextStyle(fontSize: 14, color: _gold, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(fontSize: 13, height: 1.7, color: Color(0xFF9AA0B0))),
                ],
              ),
            ),
          ],
        ),
      );
}

/// The spread read as one answer, or an honest no.
///
/// When the chain is down the block prints the three card readings it was
/// given, word for word, instead of a paragraph: the reader never fills the
/// space with something invented, and the person still has the three written
/// readings they already trust.
class _SpreadReading extends StatelessWidget {
  final bool busy;
  final ReaderResult? result;
  final List<ReaderCard> cards;
  final VoidCallback onRead;

  const _SpreadReading({
    required this.busy,
    required this.result,
    required this.cards,
    required this.onRead,
  });

  Widget _action(String label) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: gold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: const Key('spread-read-button'),
          borderRadius: BorderRadius.circular(14),
          onTap: onRead,
          child: Container(
            // A tap target is never allowed to shrink below this, whatever
            // space the screen has left for it.
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gold.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: gold)),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.auto_awesome, color: gold, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Why there is no joined reading, in plain words. A transport failure and
  /// a provider failure are different things and the screen says which one it
  /// hit, so a dead connection does not look like the reading still coming.
  static String? _why(ReaderDown r) {
    switch (r.reason) {
      case 'unreachable':
      case 'no_endpoint':
        return 'مش قادر أوصل للسيرفر. اتأكد من النت وجرب تاني.';
      case 'unavailable':
        return 'خدمة القراءة مشغولة دلوقتي. جرب تاني بعد شوية.';
      case 'not_configured':
        return 'خدمة القراءة لسه مش متظبطة.';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    // The three written readings are the floor of this screen, never the
    // fallback to something else: they come straight out of cards.json and
    // are laid out the moment the third card lands, with nothing async in
    // between the tap and the text. The full reading, when there is one,
    // is added above them.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r is ReaderOk) ...[
          const Text('القراءة الكاملة',
              style: TextStyle(fontSize: 15, color: gold, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(r.reading, style: const TextStyle(fontSize: 19, height: 1.85, color: Color(0xFFEDEEF3))),
          const SizedBox(height: 4),
          TextButton(onPressed: onRead, child: const Text('اقراها تاني', style: TextStyle(fontSize: 14))),
          const SizedBox(height: 14),
          const Divider(color: hair, height: 1),
          const SizedBox(height: 18),
          const Text('قراءة كل كارت لوحده',
              style: TextStyle(fontSize: 15, color: gold, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
        ] else ...[
          Text(
            busy
                ? 'بنجهز القراءة الكاملة…'
                : r is ReaderDown
                    ? 'القراءة الكاملة مجتش المرة دي.'
                    : 'القراءة الكاملة بتحكي التلاتة مع بعض في باراجراف واحد. تحت، قراية كل كارت لوحده.',
            style: const TextStyle(fontSize: 15, color: muted, height: 1.6),
          ),
          if (r is ReaderDown && _why(r) != null) ...[
            const SizedBox(height: 6),
            Text(_why(r)!,
                style: const TextStyle(fontSize: 13, color: Color(0xFF9AA0B0), height: 1.5)),
          ],
          const SizedBox(height: 16),
          _action(busy ? 'بنجهز…' : (r is ReaderDown ? 'حاول تاني' : 'اقرا التلاتة')),
          const SizedBox(height: 20),
        ],
        for (final c in cards) ...[
          Text('${c.position} · ${c.card.nameAr}',
              style: TextStyle(fontSize: 15, color: SuitColour.of(c.card), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(c.card.reading(c.reversed),
              style: TextStyle(fontSize: 17, height: 1.8, color: SuitColour.inkOf(c.card))),
          const SizedBox(height: 16),
        ],
        // The reading is the thing people send to each other; it leaves the
        // app as plain words, the three cards and the joined reading if there
        // is one.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => ReadingShare.send(
              context,
              ReadingShare.spread(
                cards: [for (final c in cards) c.card],
                reversed: [for (final c in cards) c.reversed],
                positions: [for (final c in cards) c.position],
                joined: r is ReaderOk ? r.reading : null,
              ),
              subject: 'تاروت — التلات كروت',
            ),
            icon: const Icon(Icons.ios_share, size: 18, color: gold),
            label: const Text('ابعت القراءة', style: TextStyle(fontSize: 14, color: gold)),
          ),
        ),
      ],
    );
  }
}

/// The bottom bar, on its own so the real one can be captured and read.
class TarotNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const TarotNavBar({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: _night2,
        indicatorColor: _gold.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: _ink),
        ),
      ),
      child: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onSelect,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.wb_twilight, color: _ink), label: 'النهاردة'),
          NavigationDestination(icon: Icon(Icons.style_outlined, color: _ink), label: 'تلات كروت'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded, color: _ink), label: 'الكروت'),
        ],
      ),
    );
  }
}
