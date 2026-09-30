import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../models.dart';
import '../sfx.dart';
import '../theme.dart';
import '../widgets/medallion.dart';
import '../widgets/hint_sheet.dart';
import '../widgets/piece_view.dart';
import 'discovery_screen.dart';

/// Ekranın sol/sağ kenarına bu kadar yaklaşan (piksel) sürükleme öğeyi siler.
const _edgeZone = 26.0;

class _Discovery {
  const _Discovery(
    this.item, {
    this.from,
    this.earnedHint = false,
    this.byTime = false,
  });
  final Item item;
  final (Item, Item)? from;
  final bool earnedHint, byTime;
}

class CraftScreen extends StatefulWidget {
  const CraftScreen({super.key, required this.game});
  final GameState game;

  @override
  State<CraftScreen> createState() => _CraftScreenState();
}

class _CraftScreenState extends State<CraftScreen> {
  GameState get game => widget.game;

  final _areaKey = GlobalKey();
  final _headerKey = GlobalKey();
  final _drawerKey = GlobalKey();

  final List<PieceData> _pieces = [];
  int _nextUid = 0;

  // sürükleme durumu
  PieceData? _dragging;
  Offset _dragOffset = Offset.zero;
  PieceData? _hot;
  bool _overBin = false;
  bool _overEdge = false;

  // yönerge yazısı: ekran açılınca görünür, ilk öğe konunca söner
  bool _introDone = false;
  double _workTop = 80, _workBottom = 500; // çalışma alanının dikey sınırları

  // envanter
  static const _minRows = 2;
  int _rows = _minRows; // çekmecedeki satır sayısı (tutamaçla değişir)
  int _rowsAtDragStart = _minRows;
  double _handleDy = 0;
  String _query = '';
  final Set<int> _layers = {}; // boşsa hepsi
  final _search = TextEditingController();

  // keşif ekranı kuyruğu
  final List<_Discovery> _queue = [];
  bool _showingDiscovery = false;
  bool _winPending = false;

  final _timers = <Timer>[];

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _search.dispose();
    super.dispose();
  }

  void _later(Duration d, VoidCallback f) {
    _timers.add(
      Timer(d, () {
        if (mounted) f();
      }),
    );
  }

  // ---------------- geometri ----------------

  RenderBox get _area =>
      _areaKey.currentContext!.findRenderObject() as RenderBox;
  Offset _local(Offset global) => _area.globalToLocal(global);

  double get _topBound {
    final h = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    return h == null
        ? 80
        : _area.globalToLocal(h.localToGlobal(Offset(0, h.size.height))).dy;
  }

  double get _bottomBound {
    final d = _drawerKey.currentContext?.findRenderObject() as RenderBox?;
    return d == null
        ? _area.size.height - 300
        : _area.globalToLocal(d.localToGlobal(Offset.zero)).dy;
  }

  Offset _clamp(Offset p) {
    final h = game.pieceSize / 2 + 6;
    return Offset(
      p.dx.clamp(h, math.max(h, _area.size.width - h)),
      p.dy.clamp(_topBound + h, math.max(_topBound + h, _bottomBound - h - 4)),
    );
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

  void _spawnCenter(String id) {
    game.markSeen(id);
    game.sfx(Sfx.pop);
    game.buzz(Haptic.tick);
    final mid = Offset(_area.size.width / 2, (_topBound + _bottomBound) / 2);
    final r = math.Random();
    _spawn(
      id,
      _clamp(
        mid + Offset((r.nextDouble() - .5) * 150, (r.nextDouble() - .5) * 150),
      ),
    );
  }

  void _remove(PieceData p) {
    setState(() => p.gone = true);
    _later(
      const Duration(milliseconds: 240),
      () => setState(() => _pieces.remove(p)),
    );
  }

  // Çalışma alanındaki parçayı sürükleme
  void _startDragPiece(PieceData p, DragStartDetails d) {
    game.buzz(Haptic.tick);
    _dragging = p;
    _dragOffset = p.pos - _local(d.globalPosition);
    setState(() {
      _pieces.remove(p);
      _pieces.add(p);
    });
  }

  // Envanterden yeni parça sürükleme
  void _startDragFromInventory(String id, DragStartDetails d) {
    game.markSeen(id);
    game.sfx(Sfx.pop);
    game.buzz(Haptic.soft);
    _dragOffset = const Offset(0, -34);
    _dragging = _spawn(id, _local(d.globalPosition) + _dragOffset);
  }

  void _dragTo(Offset global) {
    final p = _dragging;
    if (p == null) return;
    final l = _local(global);
    final w = _area.size.width;
    final target = l + _dragOffset;
    setState(() {
      p.pos = Offset(target.dx.clamp(8, w - 8), math.max(_topBound, target.dy));
      final wasRemoving = _overBin || _overEdge;
      _overBin = l.dy > _bottomBound;
      _overEdge = l.dx < _edgeZone || l.dx > w - _edgeZone;
      if (!wasRemoving && (_overBin || _overEdge)) game.buzz(Haptic.tick);
      _hot = (_overBin || _overEdge) ? null : _nearest(p);
    });
  }

  PieceData? _nearest(PieceData p) {
    PieceData? best;
    var bd = game.pieceSize * .75;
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

  void _endDrag({bool cancelled = false}) {
    final p = _dragging;
    if (p == null) return;
    final removing = (_overBin || _overEdge) && !cancelled;
    final target = cancelled ? null : _nearest(p);
    setState(() {
      _dragging = null;
      _hot = null;
      _overBin = false;
      _overEdge = false;
    });
    if (removing) {
      game.sfx(Sfx.delete);
      game.buzz(Haptic.tick);
      return _remove(p);
    }
    if (target != null) return _combine(p, target);
    game.buzz(Haptic.tick);
    setState(() => p.pos = _clamp(p.pos));
  }

  void _duplicate(PieceData p) {
    game.sfx(Sfx.pop);
    game.buzz(Haptic.soft);
    _spawn(p.id, _clamp(p.pos + const Offset(30, 30)));
  }

  // ---------------- birleştirme ----------------

  void _combine(PieceData a, PieceData b) {
    final res = game.book.combine(a.id, b.id);
    if (res == null) {
      game.sfx(Sfx.fail);
      game.buzz(Haptic.hard);
      final dir = a.pos - b.pos;
      final unit = dir.distance == 0
          ? const Offset(1, 1) / math.sqrt2
          : dir / dir.distance;
      setState(() {
        a.shake++;
        b.shake++;
        a.pos = _clamp(b.pos + unit * game.pieceSize * 1.05);
      });
      return;
    }
    final mid = (a.pos + b.pos) / 2;
    final from = (game.book.items[a.id]!, game.book.items[b.id]!);
    _remove(a);
    _remove(b);
    final isNew = !game.has(res);
    game.buzz(Haptic.soft);
    _later(const Duration(milliseconds: 120), () {
      _spawn(res, _clamp(mid), fresh: isNew);
      if (isNew) {
        _discover(res, from: from);
      } else {
        game.sfx(Sfx.merge);
      }
    });
  }

  void _discover(String id, {(Item, Item)? from, bool byTime = false}) {
    if (!game.discover(id)) return;
    final item = game.book.items[id]!;
    _queue.add(
      _Discovery(
        item,
        from: from,
        earnedHint: game.lastDiscoveryEarnedHint,
        byTime: byTime,
      ),
    );
    for (final u in game.dueAutoUnlocks) {
      _later(
        const Duration(milliseconds: 600),
        () => _discover(u.id, byTime: true),
      );
    }
    if (item.goal && !game.won) {
      game.markWon();
      _winPending = true;
    }
    _pump();
  }

  /// Keşif ekranlarını sırayla gösterir; hepsi bitince (varsa) final penceresini açar.
  void _pump() {
    if (_showingDiscovery || !mounted) return;
    if (_queue.isEmpty) {
      if (_winPending) {
        _winPending = false;
        _showWin();
      }
      return;
    }
    final d = _queue.removeAt(0);
    _showingDiscovery = true;
    game.sfx(Sfx.discover);
    game.buzz(Haptic.hard);
    Navigator.of(context)
        .push(
          PageRouteBuilder<void>(
            opaque: false,
            pageBuilder: (_, _, _) => DiscoveryScreen(
              game: game,
              item: d.item,
              from: d.from,
              earnedHint: d.earnedHint,
              byTime: d.byTime,
            ),
            transitionDuration: const Duration(milliseconds: 350),
            reverseTransitionDuration: const Duration(milliseconds: 200),
            transitionsBuilder: (_, anim, _, child) =>
                FadeTransition(opacity: anim, child: child),
          ),
        )
        .then((_) {
          _showingDiscovery = false;
          _pump();
        });
  }

  void _showWin() {
    game.sfx(Sfx.win);
    game.buzz(Haptic.hard);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Text('💎', style: TextStyle(fontSize: 56)),
        title: Text(
          game.t('winTitle'),
          style: serif.copyWith(color: AppColors.gold2),
        ),
        content: Text(
          game.t('winText'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink2),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(game.t('cont2')),
          ),
        ],
      ),
    );
  }

  // ---------------- ipucu ----------------

  Future<void> _onHint() async {
    game.tap();
    final hasAny = game.findHint() != null;
    final hint = game.useHint();
    final outOfHints = hint == null && hasAny;
    game.sfx(Sfx.hint);
    if (hint != null) game.buzz(Haptic.soft);
    final place = await showHintSheet(
      context,
      game,
      hint: hint,
      outOfHints: outOfHints,
    );
    if (place == true && hint != null && mounted) {
      final mid = Offset(_area.size.width / 2, (_topBound + _bottomBound) / 2);
      final gap = game.pieceSize * .8;
      _spawn(hint.a.id, _clamp(mid - Offset(gap, 0)));
      _spawn(hint.b.id, _clamp(mid + Offset(gap, 0)));
      game.sfx(Sfx.pop);
    }
  }

  // ---------------- envanter ----------------

  static const _tile = 80.0, _gap = 8.0;

  /// Çalışma alanı en az ~220 px kalacak şekilde çekmecenin alabileceği en çok satır.
  int get _maxRows {
    final free =
        _area.size.height -
        _topBound -
        220 -
        200; // 200: arama, filtre, tutamaç
    return math.max(_minRows, ((free + _gap) / (_tile + _gap)).floor());
  }

  void _setRows(int r) {
    final rows = r.clamp(_minRows, _maxRows);
    if (rows == _rows) return;
    game.buzz(Haptic.tick);
    setState(() => _rows = rows);
    // Çekmece büyüyünce altta kalan parçaları çalışma alanına geri al.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        for (final p in _pieces) {
          p.pos = _clamp(p.pos);
        }
      });
    });
  }

  List<Item> _inventory() {
    var list = [for (final id in game.found) game.book.items[id]!];
    if (_layers.isNotEmpty)
      list = list.where((i) => _layers.contains(i.layer)).toList();
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where((i) => '${i.name} ${i.nameTr}'.toLowerCase().contains(q))
          .toList();
    }
    // 'found': keşif sırası; yeni öğeler sağa eklenir, soldakiler yerinde kalır.
    if (game.sort == 'az') {
      list.sort(
        (a, b) =>
            game.label(a).toLowerCase().compareTo(game.label(b).toLowerCase()),
      );
    }
    return list;
  }

  // ---------------- arayüz ----------------

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBounds());
    return _buildBody();
  }

  Widget _buildBody() => ListenableBuilder(
    listenable: game,
    builder: (context, _) => Scaffold(
      body: Stack(
        key: _areaKey,
        children: [
          _hintText(),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(bottom: false, child: _header()),
          ),
          Positioned(bottom: 0, left: 0, right: 0, child: _drawer()),
          _edgeGlow(left: true),
          _edgeGlow(left: false),
          // Parçalar en üstte: çekmecenin üstüne de sürüklenebilir.
          Positioned.fill(
            child: Stack(
              clipBehavior: Clip.none,
              children: [for (final p in List.of(_pieces)) _pieceWidget(p)],
            ),
          ),
        ],
      ),
    ),
  );

  /// Header ile çekmece arasındaki çalışma alanının tam ortasında durur.
  Widget _hintText() => Positioned(
    top: _workTop,
    height: math.max(0, _workBottom - _workTop),
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: _introDone ? 0 : 1,
        duration: Duration(milliseconds: game.reduceMotion ? 1 : 1400),
        curve: Curves.easeOut,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Opacity(
                  opacity: .7,
                  child: Text('✨', style: TextStyle(fontSize: 44)),
                ),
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
  );

  /// Yerleşim bittikten sonra çalışma alanı sınırlarını ölçer (çekmece boyu değişince de).
  void _syncBounds() {
    if (!mounted || _areaKey.currentContext == null) return;
    final t = _topBound, b = _bottomBound;
    if ((t - _workTop).abs() > .5 || (b - _workBottom).abs() > .5) {
      setState(() {
        _workTop = t;
        _workBottom = b;
      });
    }
  }

  /// Sürükleme sırasında sol/sağ kenarda beliren "silme bölgesi".
  Widget _edgeGlow({required bool left}) => Positioned(
    top: 0,
    bottom: 0,
    left: left ? 0 : null,
    right: left ? null : 0,
    width: 44,
    child: IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: _dragging == null ? 0 : (_overEdge ? 1 : .35),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: left ? Alignment.centerLeft : Alignment.centerRight,
              end: left ? Alignment.centerRight : Alignment.centerLeft,
              colors: [
                AppColors.danger.withValues(alpha: .65),
                AppColors.danger.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _header() {
    final n = game.found.length, total = game.book.total;
    return Padding(
      key: _headerKey,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          SquareButton(
            onTap: () {
              game.tap();
              Navigator.pop(context);
            },
            child: const Icon(Icons.arrow_back_rounded, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      game.t('found'),
                      style: const TextStyle(
                        color: AppColors.ink2,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '$n / $total',
                      style: serif.copyWith(
                        color: AppColors.gold2,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                GoldBar(value: n / total),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Badge(
            label: Text(
              '${game.hints}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            backgroundColor: game.hints > 0 ? AppColors.gold : AppColors.ink3,
            textColor: const Color(0xFF2B1A00),
            offset: const Offset(-2, -2),
            child: SquareButton(
              onTap: _onHint,
              child: const Text('💡', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 10),
          SquareButton(
            onTap: () {
              game.sfx(Sfx.delete);
              game.buzz(Haptic.soft);
              for (final p in List.of(_pieces)) {
                _remove(p);
              }
            },
            child: const Text('🧹', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  Widget _pieceWidget(PieceData p) {
    final it = game.book.items[p.id]!;
    return Positioned(
      key: ValueKey(p.uid),
      left: p.pos.dx - game.pieceSize / 2,
      top: p.pos.dy - game.pieceSize / 2,
      child: GestureDetector(
        onPanStart: (d) => _startDragPiece(p, d),
        onPanUpdate: (d) => _dragTo(d.globalPosition),
        onPanEnd: (_) => _endDrag(),
        onPanCancel: () => _endDrag(cancelled: true),
        onDoubleTap: () => _duplicate(p),
        child: PieceView(
          data: p,
          emoji: it.emoji,
          icon: it.icon,
          label: game.label(it),
          size: game.pieceSize,
          hot: identical(_hot, p),
          dragging: identical(_dragging, p),
          removing: identical(_dragging, p) && (_overBin || _overEdge),
          reduceMotion: game.reduceMotion,
        ),
      ),
    );
  }

  Widget _drawer() {
    final list = _inventory();
    return AnimatedContainer(
      key: _drawerKey,
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
        top: 10,
        bottom: 10 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: _overBin ? AppColors.danger : AppColors.cardBorder,
          ),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _overBin
              ? const [Color(0xEB5A1428), Color(0xFA280814)]
              : const [Color(0xE6140C30), Color(0xFA0B071A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            blurRadius: 40,
            offset: Offset(0, -12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tutamaç: yukarı sürükle = daha çok satır, aşağı = daha az. Dokununca aç/kapa.
          GestureDetector(
            key: const ValueKey('drawer-handle'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _setRows(_rows == _minRows ? _maxRows : _minRows),
            onVerticalDragStart: (_) {
              _rowsAtDragStart = _rows;
              _handleDy = 0;
            },
            onVerticalDragUpdate: (d) {
              _handleDy += d.delta.dy;
              _setRows(
                _rowsAtDragStart + (-_handleDy / (_tile + _gap)).round(),
              );
            },
            child: SizedBox(
              width: double.infinity,
              height: 26,
              child: Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim()),
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                isDense: true,
                hintText: game.t('search'),
                hintStyle: const TextStyle(color: AppColors.ink3),
                filled: true,
                fillColor: AppColors.card,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.gold),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: 7,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                // 0 = Tümü (seçim yok); 1..6 birden fazla seçilebilir.
                final on = i == 0 ? _layers.isEmpty : _layers.contains(i);
                return GestureDetector(
                  onTap: () {
                    game.tap();
                    setState(() {
                      if (i == 0) {
                        _layers.clear();
                      } else if (!_layers.remove(i)) {
                        _layers.add(i);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? AppColors.gold : AppColors.card,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: on ? AppColors.gold : AppColors.cardBorder,
                      ),
                    ),
                    child: Text(
                      game.t('layer.$i'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: on ? const Color(0xFF2B1A00) : AppColors.ink2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          AnimatedContainer(
            duration: game.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 160),
            height: _rows * _tile + (_rows - 1) * _gap,
            child: list.isEmpty
                ? Center(
                    child: Text(
                      game.t('none'),
                      style: const TextStyle(color: AppColors.ink3),
                    ),
                  )
                : GridView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _rows,
                      mainAxisExtent: 78,
                      mainAxisSpacing: _gap,
                      crossAxisSpacing: _gap,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _chip(list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(Item it) {
    final isFresh = game.fresh.contains(it.id);
    return GestureDetector(
      key: ValueKey('chip-${it.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _spawnCenter(it.id),
      // Rayı yatay kaydırırken çakışma olmasın diye yalnızca dikey sürükleme yeni parça başlatır.
      onVerticalDragStart: (d) => _startDragFromInventory(it.id, d),
      onVerticalDragUpdate: (d) => _dragTo(d.globalPosition),
      onVerticalDragEnd: (_) => _endDrag(),
      onVerticalDragCancel: () => _endDrag(cancelled: true),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Medallion(emoji: it.emoji, icon: it.icon, diameter: 54),
              if (isFresh)
                Positioned(
                  top: -1,
                  right: -1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.gold,
                      border: Border.all(color: AppColors.bg1, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          MedallionLabel(game.label(it), fontSize: 10.5, color: AppColors.ink2),
        ],
      ),
    );
  }
}
