import 'package:flutter/material.dart';

import '../game_state.dart';
import '../sfx.dart';
import '../theme.dart';
import '../widgets/hint_sheet.dart';
import '../widgets/inventory_drawer.dart';
import '../widgets/workbench.dart';
import 'encyclopedia_screen.dart';

/// Oyunun ana ekranı: başlık, çalışma alanı ve alttaki envanter çekmecesi.
///
/// Bu ekran parçaları yerleştirir ve sınırları ölçer; sürükleme ve
/// birleştirme [Workbench]'te, envanter [InventoryDrawer]'da.
class CraftScreen extends StatefulWidget {
  const CraftScreen({super.key, required this.game});
  final GameState game;

  @override
  State<CraftScreen> createState() => _CraftScreenState();
}

class _CraftScreenState extends State<CraftScreen> {
  GameState get game => widget.game;

  /// Çekmece açılırken çalışma alanına en az bu kadar yer kalır.
  static const _minWorkHeight = 220.0;

  final _areaKey = GlobalKey();
  final _headerKey = GlobalKey();
  final _drawerKey = GlobalKey();
  final _bench = GlobalKey<WorkbenchState>();
  final _zone = ValueNotifier(DragZone.none);

  // Ölçülen yerleşim: başlığın altı, çekmecenin üstü ve alanın yüksekliği.
  double _workTop = 80, _workBottom = 500, _areaHeight = 0;

  WorkbenchState? get _benchState => _bench.currentState;

  @override
  void initState() {
    super.initState();
    // Boyut bildirimleri ilk yerleşimde gelmez; ilk ölçüm burada.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBounds());
  }

  @override
  void dispose() {
    _zone.dispose();
    super.dispose();
  }

  /// Çalışma alanının sınırlarını ölçer. Başlığın, çekmecenin ya da tüm
  /// alanın boyu değişince (satır sayısı, klavye) yeniden çağrılır.
  void _syncBounds() {
    final area = _areaKey.currentContext?.findRenderObject() as RenderBox?;
    final header = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    final drawer = _drawerKey.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || area == null || header == null || drawer == null) return;
    final top = area
        .globalToLocal(header.localToGlobal(Offset(0, header.size.height)))
        .dy;
    final bottom = area.globalToLocal(drawer.localToGlobal(Offset.zero)).dy;
    final height = area.size.height;
    if ((top - _workTop).abs() > .5 ||
        (bottom - _workBottom).abs() > .5 ||
        height != _areaHeight) {
      setState(() {
        _workTop = top;
        _workBottom = bottom;
        _areaHeight = height;
      });
    }
  }

  Future<void> _onHint() async {
    // Yalnızca ipucu sesi: dokunma sesiyle üst üste binmesin.
    game.sfx(Sfx.hint);
    final Hint? hint;
    if (game.hintAccess == HintAccess.locked) {
      // Ödüllü reklam yüklenmemişse (ör. çevrimdışı açılış) şimdi yeniden dene.
      game.retryAds();
      game.ackHint();
      game.buzz(Haptic.tick);
      final watch = await showHintOutSheet(context, game);
      if (watch != true || !mounted) return;
      if (!await game.watchRewarded() || !mounted) return;
      hint = game.useHint(rewarded: true);
    } else {
      hint = game.useHint();
    }
    game.buzz(hint != null ? Haptic.soft : Haptic.tick);
    final place = await showHintSheet(context, game, hint: hint);
    if (place == true && hint != null && mounted) {
      _benchState?.placePair(hint.a.id, hint.b.id);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: game,
    builder: (context, _) => Scaffold(
      // Yerleşim sırasında gelen boyut bildirimi, kare bitince ölçülür.
      body: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _syncBounds());
          return true;
        },
        child: SizeChangedLayoutNotifier(
          child: Stack(
            key: _areaKey,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: SizeChangedLayoutNotifier(child: _header()),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SizeChangedLayoutNotifier(child: _drawer()),
              ),
              _edgeGlow(left: true),
              _edgeGlow(left: false),
              // Parçalar en üstte: çekmecenin üstüne de sürüklenebilir.
              Positioned.fill(
                child: Workbench(
                  key: _bench,
                  game: game,
                  top: _workTop,
                  bottom: _workBottom,
                  zone: _zone,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _drawer() => InventoryDrawer(
    key: _drawerKey,
    game: game,
    maxRows: InventoryDrawer.rowsThatFit(
      _areaHeight - _workTop - _minWorkHeight,
      MediaQuery.textScalerOf(context),
      // Tezgâha en az bir parça sığmalı (üst/alt payıyla); ölçülmeden önce
      // sınır yok.
      room: _areaHeight > 0
          ? _areaHeight - _workTop - game.pieceSize - 16
          : null,
    ),
    zone: _zone,
    onTap: (id) => _benchState?.spawnCenter(id),
    onLongPress: (item) => openEntry(context, game, item),
    onDragStart: (id, at) => _benchState?.startFromInventory(id, at),
    onDragUpdate: (id, at) => _benchState?.dragTo(id, at),
    onDragEnd: (id, {required cancelled}) =>
        _benchState?.endDrag(id, cancelled: cancelled),
  );

  /// Sürükleme sırasında sol/sağ kenarda beliren "silme bölgesi".
  Widget _edgeGlow({required bool left}) => Positioned(
    top: 0,
    bottom: 0,
    left: left ? 0 : null,
    right: left ? null : 0,
    width: 44,
    child: IgnorePointer(
      child: ValueListenableBuilder(
        valueListenable: _zone,
        builder: (context, zone, child) => AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: switch (zone) {
            DragZone.none => 0,
            DragZone.edge => 1,
            _ => .35,
          },
          child: child,
        ),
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
            label: game.t('back'),
            child: const Icon(Icons.arrow_back_rounded, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, box) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // Dar ekranda yer sayaca kalsın, etiket kısalır.
                      Flexible(
                        child: Text(
                          game.t('found'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink2,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      // Sayaç bile sığmıyorsa (çok dar ekran) küçülür.
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$n / $total',
                            style: serif.copyWith(
                              color: AppColors.gold2,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                GoldBar(value: n / total),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _HintPulse(
            active: game.hintNudge,
            still: game.reduceMotion,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SquareButton(
                  key: const ValueKey('hint-button'),
                  onTap: _onHint,
                  label: game.t('hintTitle'),
                  child: Text('💡', style: emojiStyle(20)),
                ),
                Positioned(
                  right: -5,
                  top: -5,
                  child: _HintBadge(game.hintCharges),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SquareButton(
            onTap: () => _benchState?.clear(),
            label: game.t('clear'),
            child: Text('🧹', style: emojiStyle(20)),
          ),
        ],
      ),
    );
  }
}

/// İpucu butonunun köşesinde kalan hak sayısı.
class _HintBadge extends StatelessWidget {
  const _HintBadge(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      key: const ValueKey('hint-badge'),
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: count > 0 ? AppColors.gold : const Color(0xFF3A2C66),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFF160D38), width: 1.5),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: count > 0 ? const Color(0xFF2B1A00) : AppColors.ink2,
        ),
      ),
    ),
  );
}

/// Oyuncu takılınca ipucu butonu nabız gibi atar ve altın renginde parlar.
/// "Animasyonları azalt" açıkken yalnızca sabit bir parıltı kalır.
class _HintPulse extends StatefulWidget {
  const _HintPulse({
    required this.active,
    required this.still,
    required this.child,
  });
  final bool active, still;
  final Widget child;

  @override
  State<_HintPulse> createState() => _HintPulseState();
}

class _HintPulseState extends State<_HintPulse>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_HintPulse old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.still != widget.still) _sync();
  }

  void _sync() {
    if (widget.active && !widget.still) {
      if (!_beat.isAnimating) _beat.repeat(reverse: true);
    } else {
      _beat
        ..stop()
        ..value = widget.active ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      key: const ValueKey('hint-nudge'),
      animation: _beat,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_beat.value);
        return Transform.scale(
          scale: 1 + .1 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: .5 + .5 * t),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: .25 + .45 * t),
                  blurRadius: 10 + 14 * t,
                  spreadRadius: 1 + 2 * t,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
