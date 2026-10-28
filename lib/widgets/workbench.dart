import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../screens/discovery_screen.dart';
import '../sfx.dart';
import '../theme.dart';
import 'piece_view.dart';

/// Sürüklenen parçanın bulunduğu yer; ekran silme bölgelerini buna göre
/// parlatır.
enum DragZone {
  /// Sürükleme yok.
  none,

  /// Çalışma alanında.
  work,

  /// Sol ya da sağ kenarda: bırakılırsa silinir.
  edge,

  /// Çekmecenin üstünde: bırakılırsa silinir.
  bin;

  bool get removing => this == edge || this == bin;
}

/// Ekranın sol/sağ kenarına bu kadar yaklaşan (piksel) sürükleme öğeyi siler.
const _edgeZone = 26.0;

/// İki parçanın birleşmesi için merkezleri arasındaki en büyük uzaklık (parça
/// boyu cinsinden). Oynanışın en hassas ayarı.
const _mergeReach = .75;

/// Birleşmeyen ya da henüz erken olan parça hedefin bu kadar uzağına itilir.
const _pushAway = 1.05;

/// Birleşmenin sonucu bu kadar sonra belirir (girdiler kaybolurken).
const _resultDelay = Duration(milliseconds: 120);

/// Zamanla açılan öğenin kutlaması bu kadar sonra gelir.
const _unlockDelay = Duration(milliseconds: 720);

/// Tezgâhın üstündeki kısa notun ekranda kalma süresi.
const _noticeTime = Duration(milliseconds: 2800);

/// Çalışma alanı: parçalar, sürükleme ve birleştirme.
///
/// Ekranın tamamını kaplar ve başlığın da çekmecenin de üstünde çizilir:
/// parçalar çekmeceye sürüklenip silinebilir. Boş yerler dokunmayı alttakilere
/// geçirir. Sürüklemenin her karesinde yalnızca bu katman yeniden kurulur.
///
/// Envanter ve başlık parçaları [WorkbenchState]'in açık metotlarıyla koyar.
class Workbench extends StatefulWidget {
  const Workbench({
    super.key,
    required this.game,
    required this.top,
    required this.bottom,
    required this.zone,
  });

  final GameState game;

  /// Başlığın altı ve çekmecenin üstü (bu alanın içinde); parçalar
  /// aralarında durur.
  final double top, bottom;

  /// Sürüklenen parçanın yeri; ekran silme bölgelerini buradan çizer.
  final ValueNotifier<DragZone> zone;

  @override
  State<Workbench> createState() => WorkbenchState();
}

class WorkbenchState extends State<Workbench> {
  GameState get game => widget.game;

  final List<PieceData> _pieces = [];
  int _nextUid = 0;

  PieceData? _dragging;

  /// Sürüklemeyi başlatan hareket: parçanın kendisi ya da envanterden
  /// gelen öğenin kimliği. Başka parmağın hareketi bu sürüklemeyi
  /// oynatamaz; ikinci sürükleme yok sayılır.
  Object? _dragOwner;
  Offset _dragOffset = Offset.zero;
  PieceData? _hot;

  // yönerge yazısı: ekran açılınca görünür, ilk öğe konunca söner
  bool _introDone = false;

  // kısa bilgi notu (ör. "henüz erken"); birkaç saniye sonra söner
  String? _notice;
  bool _noticeOn = false;
  int _noticeId = 0;

  final _timers = <Timer>[];

  /// Kaç kez temizlendi. Birleşmenin sonucu biraz gecikerek konur; arada
  /// temizlenen tezgâha gelmesin.
  int _clears = 0;

  @override
  void initState() {
    super.initState();
    game.addListener(_onGame);
    // Önceki oturumda eşik geçilip açılış yarım kaldıysa şimdi açılır. İlk
    // kareden sonra: keşif dinleyicileri uyarır, build sırasında olamaz.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _unlockDue();
      showCelebrations(context, game);
    });
  }

  @override
  void didUpdateWidget(Workbench oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Alan daralınca (çekmece büyüdü, klavye açıldı) dışarıda kalan
    // parçalar içeri alınır; sürüklenen parça çekmecede silinmeyi bekliyor
    // olabilir.
    if (oldWidget.top != widget.top || oldWidget.bottom != widget.bottom) {
      for (final p in _pieces) {
        if (!identical(p, _dragging)) p.pos = _clamp(p.pos);
      }
    }
  }

  /// Oyun sırasında düşen kayıt notu (ör. depolama dolu) tezgâhın üstünde.
  void _onGame() {
    if (game.saveNotice != 'saveFail') return;
    game.saveNotice = null;
    _say(game.t('saveFail'));
  }

  @override
  void dispose() {
    game.removeListener(_onGame);
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _later(Duration d, VoidCallback f) {
    late final Timer t;
    t = Timer(d, () {
      _timers.remove(t);
      if (mounted) f();
    });
    _timers.add(t);
  }

  // ---------------- geometri ----------------

  RenderBox get _box => context.findRenderObject() as RenderBox;
  Offset _local(Offset global) => _box.globalToLocal(global);
  double get _width => _box.size.width;
  Offset get _middle => Offset(_width / 2, (widget.top + widget.bottom) / 2);

  /// [width] verilmezse alanın şimdiki genişliği.
  Offset _clamp(Offset p, [double? width]) {
    final h = game.pieceSize / 2 + 6;
    final top = widget.top + h;
    final w = width ?? _width;
    return Offset(
      p.dx.clamp(h, math.max(h, w - h)),
      p.dy.clamp(top, math.max(top, widget.bottom - h - 4)),
    );
  }

  // ---------------- dışarıdan ----------------

  /// Envanterde dokunulan öğe ortaya en yakın boş yere konur.
  void spawnCenter(String id) {
    game.markSeen(id);
    game.sfx(Sfx.pop);
    game.buzz(Haptic.tick);
    _spawn(id, _freeSpot(_middle));
  }

  /// [near]'a en yakın, başka bir parçaya ve adına binmeyen yer. Halkalar
  /// halinde dışa doğru aranır; tezgâh doluysa yakına rastgele konur.
  Offset _freeSpot(Offset near) {
    final r = math.Random();
    final step = game.pieceSize * .6;
    // Başlangıç açısı rastgele: art arda konanlar hep aynı yöne dizilmesin.
    final turn = r.nextDouble() * 2 * math.pi;
    for (var ring = 0; ring < 10; ring++) {
      final n = ring == 0 ? 1 : ring * 6;
      for (var k = 0; k < n; k++) {
        final a = turn + k * 2 * math.pi / n;
        final p = _clamp(
          near + Offset(math.cos(a), math.sin(a)) * (ring * step),
        );
        if (_isFree(p)) return p;
      }
    }
    final jitter = Offset(r.nextDouble() - .5, r.nextDouble() - .5) * 150;
    return _clamp(near + jitter);
  }

  /// Parçanın adı altında durur ve genişçe taşar; dikeyde daha çok pay gerekir.
  bool _isFree(Offset p) {
    final s = game.pieceSize;
    return _pieces.every((q) {
      if (q.gone) return true;
      final d = q.pos - p;
      return d.dx.abs() > s * 1.4 || d.dy.abs() > s * 1.6;
    });
  }

  /// İpucunun iki öğesini ortaya yan yana koyar.
  void placePair(String a, String b) {
    game.markSeen(a);
    game.markSeen(b);
    final gap = Offset(game.pieceSize * .8, 0);
    _spawn(a, _clamp(_middle - gap));
    _spawn(b, _clamp(_middle + gap));
    game.sfx(Sfx.pop);
  }

  /// Tüm parçaları kaldırır.
  void clear() {
    game.sfx(Sfx.delete);
    game.buzz(Haptic.soft);
    _clears++;
    for (final p in List.of(_pieces)) {
      _remove(p);
    }
  }

  /// Envanterden dikey sürüklenen öğe: parmağın biraz üstünde yeni parça.
  void startFromInventory(String id, Offset global) {
    if (_dragging != null) return;
    game.markSeen(id);
    game.sfx(Sfx.pop);
    game.buzz(Haptic.soft);
    _dragOffset = const Offset(0, -34);
    _beginDrag(_spawn(id, _local(global) + _dragOffset), owner: id);
  }

  void dragTo(Object owner, Offset global) {
    final p = _dragging;
    if (p == null || owner != _dragOwner) return;
    final l = _local(global);
    final w = _width;
    final target = l + _dragOffset;
    final zone = l.dy > widget.bottom
        ? DragZone.bin
        : (l.dx < _edgeZone || l.dx > w - _edgeZone)
        ? DragZone.edge
        : DragZone.work;
    if (zone.removing && !widget.zone.value.removing) game.buzz(Haptic.tick);
    widget.zone.value = zone;
    setState(() {
      p.pos = Offset(
        target.dx.clamp(8, w - 8),
        math.max(widget.top, target.dy),
      );
      _hot = zone.removing ? null : _nearest(p);
    });
  }

  void endDrag(Object owner, {bool cancelled = false}) {
    final p = _dragging;
    if (p == null || owner != _dragOwner) return;
    // Sürüklenirken süpürgeyle silinen parça hiçbir şeyle birleşmez.
    final live = !cancelled && !p.gone;
    final removing = widget.zone.value.removing && live;
    final target = live ? _nearest(p) : null;
    widget.zone.value = DragZone.none;
    setState(() {
      _dragging = null;
      _dragOwner = null;
      _hot = null;
    });
    if (removing) {
      game.sfx(Sfx.delete);
      game.buzz(Haptic.tick);
      return _remove(p);
    }
    if (target != null) return _combine(p, target);
    if (p.gone) return;
    game.buzz(Haptic.tick);
    setState(() => p.pos = _clamp(p.pos));
  }

  // ---------------- parçalar ----------------

  PieceData _spawn(String id, Offset pos, {bool fresh = false}) {
    final p = PieceData(uid: _nextUid++, id: id, pos: pos, fresh: fresh);
    setState(() {
      _pieces.add(p);
      _introDone = true; // ilk öğe konunca yönerge yavaşça söner
    });
    return p;
  }

  void _remove(PieceData p) {
    setState(() => p.gone = true);
    _later(pieceFade, () => setState(() => _pieces.remove(p)));
  }

  void _beginDrag(PieceData p, {required Object owner}) {
    _dragging = p;
    _dragOwner = owner;
    widget.zone.value = DragZone.work;
  }

  void _startDragPiece(PieceData p, Offset global) {
    if (_dragging != null || p.gone) return;
    game.buzz(Haptic.tick);
    _beginDrag(p, owner: p);
    _dragOffset = p.pos - _local(global);
    setState(() {
      p.fresh = false; // yeni keşfin parıltısı ilk dokunuşta söner
      _pieces.remove(p);
      _pieces.add(p);
    });
  }

  PieceData? _nearest(PieceData p) {
    PieceData? best;
    var bd = game.pieceSize * _mergeReach;
    for (final o in _pieces) {
      if (o == p || o.gone) continue;
      final d = (o.pos - p.pos).distance;
      if (d < bd) {
        bd = d;
        best = o;
      }
    }
    return best;
  }

  void _duplicate(PieceData p) {
    game.sfx(Sfx.pop);
    game.buzz(Haptic.soft);
    _spawn(p.id, _freeSpot(p.pos + const Offset(30, 30)));
  }

  // ---------------- birleştirme ----------------

  void _combine(PieceData a, PieceData b) {
    final res = game.combine(a.id, b.id);
    final wait = res == null ? game.lockedUntil(a.id, b.id) : null;
    if (wait != null) {
      // Tarif doğru ama sonuç keşif sayısı kilidinde: başarısızlık gibi
      // sallanmaz, boş deneme sayılmaz; oyuncuya ne zaman açılacağı söylenir.
      game.buzz(Haptic.soft);
      _say(game.t('tooEarly').replaceAll('{n}', '$wait'));
      setState(
        () => a.pos = _clamp(b.pos + _away(a, b) * game.pieceSize * _pushAway),
      );
      return;
    }
    if (res == null) {
      game.recordMiss();
      game.sfx(Sfx.fail);
      game.buzz(Haptic.hard);
      setState(() {
        a.shake++;
        b.shake++;
        a.pos = _clamp(b.pos + _away(a, b) * game.pieceSize * _pushAway);
      });
      return;
    }
    final mid = (a.pos + b.pos) / 2;
    final from = (game.book.items[a.id]!, game.book.items[b.id]!);
    _remove(a);
    _remove(b);
    // Keşif hemen kaydedilir: parça ve kutlama gelmeden ekrandan çıkılsa
    // bile kaybolmasın. Yalnızca görsel kısım gecikir.
    final isNew = game.discover(res);
    if (isNew) {
      game.celebrate(Celebration(game.book.items[res]!, from: from));
    } else {
      game.recordMiss();
    }
    game.buzz(Haptic.soft);
    final clears = _clears;
    _later(_resultDelay, () {
      // Keşif kaydedildi; kutlama yine gelir, yalnızca parça konmaz.
      // Arada aynı yere başka parça bırakılmış olabilir: üstüne binmesin.
      if (clears == _clears) _spawn(res, _freeSpot(mid), fresh: isNew);
      if (isNew) {
        showCelebrations(context, game);
      } else {
        game.sfx(Sfx.merge);
      }
    });
    if (isNew) _unlockDue();
  }

  /// [a]'yı [b]'den uzaklaştıran birim yön; üst üsteyse çapraz.
  Offset _away(PieceData a, PieceData b) {
    final dir = a.pos - b.pos;
    return dir.distance == 0
        ? const Offset(1, 1) / math.sqrt2
        : dir / dir.distance;
  }

  /// Çalışma alanının üstünde kısa bir not gösterir; yenisi eskisinin
  /// yerini alır.
  void _say(String text) {
    final id = ++_noticeId;
    setState(() {
      _notice = text;
      _noticeOn = true;
    });
    _later(_noticeTime, () {
      if (id == _noticeId) setState(() => _noticeOn = false);
    });
  }

  /// Eşiği geçilen öğeler (ör. Zaman) hemen kaydedilir ve kutlamaları
  /// sıraya girer; ekran biraz sonra gelir.
  void _unlockDue() {
    final due = game.unlockDue();
    if (due.isEmpty) return;
    for (final u in due) {
      game.celebrate(Celebration(u, byTime: true));
    }
    _later(_unlockDelay, () => showCelebrations(context, game));
  }

  // ---------------- arayüz ----------------

  /// Parçaların en son sığdırıldığı genişlik.
  double? _fitWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Ekran daralınca (döndürme, katlanabilir, bölünmüş ekran) sağda kalan
      // parçalar içeri alınır. Yeni genişlik yalnızca burada bilinir.
      if (_fitWidth != box.maxWidth) {
        _fitWidth = box.maxWidth;
        for (final p in _pieces) {
          if (!identical(p, _dragging)) p.pos = _clamp(p.pos, box.maxWidth);
        }
      }
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _intro(),
          for (final p in List.of(_pieces)) _cachedPiece(p),
          _noticeBox(),
        ],
      );
    },
  );

  /// "Henüz erken" gibi kısa notlar: çalışma alanının tepesinde, dokunmayı
  /// engellemeden belirip söner.
  Widget _noticeBox() => Positioned(
    top: widget.top + 12,
    left: 24,
    right: 24,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: _noticeOn ? 1 : 0,
        duration: Duration(milliseconds: game.reduceMotion ? 1 : 220),
        child: Center(
          child: _notice == null
              ? const SizedBox.shrink()
              : Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg1.withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: .55),
                      ),
                    ),
                    child: Text(
                      _notice!,
                      key: const ValueKey('workbench-notice'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    ),
  );

  /// Başlık ile çekmece arasındaki çalışma alanının tam ortasında durur.
  Widget _intro() => Positioned(
    top: widget.top,
    height: math.max(0, widget.bottom - widget.top),
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: _introDone ? 0 : 1,
        duration: Duration(milliseconds: game.reduceMotion ? 1 : 1400),
        curve: Curves.easeOut,
        // Küçük ekranda ya da büyük yazıda alana sığmazsa küçülür.
        child: LayoutBuilder(
          builder: (context, box) => FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: math.max(0, box.maxWidth - 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(opacity: .7, child: Text('✨', style: emojiStyle(44))),
                  const SizedBox(height: 6),
                  Text(
                    game.t('hint'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.ink3,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Son kurulan parça widget'ları ve kurulurken baktıkları durum. Sürüklerken
  /// tezgâh her karede yeniden kurulur; durumu değişmeyen parçanın aynı widget
  /// nesnesi döndüğü için Flutter onu baştan kurmaz (100 parçada kare başına
  /// 1700 kurulum yerine yalnızca sürüklenen ve vurgulanan parça).
  final _built = <int, (Object, Widget)>{};

  Widget _cachedPiece(PieceData p) {
    final dragged = identical(_dragging, p);
    final state = (
      p.id,
      p.pos,
      p.gone,
      p.fresh,
      p.shake,
      identical(_hot, p),
      dragged,
      dragged && widget.zone.value.removing,
      game.lang,
      game.pieceSize,
      game.reduceMotion,
    );
    final hit = _built[p.uid];
    if (hit != null && hit.$1 == state) return hit.$2;
    if (_built.length > _pieces.length * 2) {
      final live = {for (final q in _pieces) q.uid};
      _built.removeWhere((uid, _) => !live.contains(uid));
    }
    final w = _pieceWidget(p);
    _built[p.uid] = (state, w);
    return w;
  }

  Widget _pieceWidget(PieceData p) {
    final it = game.book.items[p.id]!;
    final dragged = identical(_dragging, p);
    return Positioned(
      key: ValueKey(p.uid),
      left: p.pos.dx - game.pieceSize / 2,
      top: p.pos.dy - game.pieceSize / 2,
      // Birleşen ya da silinen parça kaybolurken dokunulamaz.
      child: IgnorePointer(
        ignoring: p.gone,
        child: GestureDetector(
          onPanStart: (d) => _startDragPiece(p, d.globalPosition),
          onPanUpdate: (d) => dragTo(p, d.globalPosition),
          onPanEnd: (_) => endDrag(p),
          onPanCancel: () => endDrag(p, cancelled: true),
          onDoubleTap: () => _duplicate(p),
          child: PieceView(
            data: p,
            emoji: it.emoji,
            icon: it.icon,
            label: game.label(it),
            lang: game.lang,
            size: game.pieceSize,
            hot: identical(_hot, p),
            dragging: dragged,
            removing: dragged && widget.zone.value.removing,
            reduceMotion: game.reduceMotion,
          ),
        ),
      ),
    );
  }
}
