import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../game_state.dart';
import '../models.dart';
import '../strings.dart';
import '../theme.dart';
import 'filters.dart';
import 'medallion.dart';
import 'workbench.dart' show DragZone;

/// Alttaki envanter çekmecesi: arama, katman süzgeci ve keşfedilen öğeler.
///
/// Tutamaçla satır sayısı değişir. Öğeye dokunmak, uzun basmak ve dikey
/// sürüklemek geri çağrılarla çalışma alanına iletilir; sürükleme öğenin
/// kimliğiyle tanınır. Çalışma alanındaki sürükleme bu çekmeceyi yeniden
/// kurmaz, yalnızca [zone] değişince rengi değişir.
class InventoryDrawer extends StatefulWidget {
  const InventoryDrawer({
    super.key,
    required this.game,
    required this.maxRows,
    required this.zone,
    required this.onTap,
    required this.onLongPress,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final GameState game;

  /// Çalışma alanına yer bırakarak çekmecenin açılabileceği en çok satır
  /// (bkz. [rowsThatFit]).
  final int maxRows;

  /// Parça çekmecenin üstüne sürüklenince ([DragZone.bin]) kırmızılaşır.
  final ValueListenable<DragZone> zone;

  final ValueChanged<String> onTap;
  final ValueChanged<Item> onLongPress;
  final void Function(String id, Offset global) onDragStart, onDragUpdate;
  final void Function(String id, {required bool cancelled}) onDragEnd;

  static const minRows = 2;
  static const _gap = 8.0;

  /// Kutu yüksekliği: madalyon (3 + 54 + 4 px) ve ad için 19 px. Ad payı
  /// yazıyla büyür; büyük yazıda iki satırlık ad "…" ile kesilmeden sığar.
  static double tileHeight(TextScaler scaler) => 61 + scaler.scale(19);

  /// Tutamaç, arama ve süzgeç satırlarının ve iç boşlukların toplam yüksekliği.
  static const _chrome = 200.0;

  /// [height] piksel yüksekliğe sığan satır sayısı; en az [minRows]. [room]
  /// tezgâha bir parça sığdıktan sonra çekmeceye kalan yer: [minRows] satır
  /// ona da sığmıyorsa (bölünmüş ekran gibi çok kısa ekranda) tek satır.
  static int rowsThatFit(double height, TextScaler scaler, {double? room}) {
    final tile = tileHeight(scaler);
    final fewest =
        room != null && room < _chrome + minRows * tile + (minRows - 1) * _gap
        ? 1
        : minRows;
    return math.max(
      fewest,
      ((height - _chrome + _gap) / (tile + _gap)).floor(),
    );
  }

  @override
  State<InventoryDrawer> createState() => _InventoryDrawerState();
}

class _InventoryDrawerState extends State<InventoryDrawer> {
  GameState get game => widget.game;

  int _rows = InventoryDrawer.minRows; // tutamaçla değişir
  int _rowsAtDragStart = InventoryDrawer.minRows;
  double _handleDy = 0;
  String _query = '';
  Set<int> _layers = {}; // boşsa hepsi

  void _setRows(int r) {
    // Çok kısa ekranda en çok satır [InventoryDrawer.minRows]'dan az olabilir.
    final rows = r.clamp(
      math.min<int>(InventoryDrawer.minRows, widget.maxRows),
      widget.maxRows,
    );
    if (rows == _rows) return;
    game.buzz(Haptic.tick);
    setState(() => _rows = rows);
  }

  /// Son süzülen liste ve neye göre süzüldüğü. Çekmece her keşifte, yeni
  /// öğeye dokununca ve boyu değişirken her karede yeniden kurulur; liste
  /// yalnızca girdileri değişince yeniden hesaplanır.
  List<Item>? _list;
  Object? _listInputs;

  /// Dile göre normalleştirilmiş arama metinleri (öğe kimliğiyle).
  final _searchKeys = <String, String>{};
  String? _searchLang;

  List<Item> _inventory() {
    final inputs = (game.found.length, _query, _layers, game.sort, game.lang);
    if (_list case final list? when _listInputs == inputs) return list;
    var list = [for (final id in game.found) game.book.items[id]!];
    if (_layers.isNotEmpty) {
      list = list.where((i) => _layers.contains(i.layer)).toList();
    }
    if (_query.isNotEmpty) {
      if (_searchLang != game.lang) {
        _searchKeys.clear();
        _searchLang = game.lang;
      }
      final q = searchKey(_query);
      list = list
          .where(
            (i) => (_searchKeys[i.id] ??= searchKey(
              i.searchText(game.lang),
            )).contains(q),
          )
          .toList();
    }
    // 'found': keşif sırası; yeni öğeler sağa eklenir, soldakiler yerinde kalır.
    if (game.sort == SortOrder.az) {
      list.sort(
        (a, b) =>
            compareText(game.lang, a.sortKey(game.lang), b.sortKey(game.lang)),
      );
    }
    _listInputs = inputs;
    return _list = list;
  }

  @override
  Widget build(BuildContext context) {
    final tile = InventoryDrawer.tileHeight(MediaQuery.textScalerOf(context));
    const gap = InventoryDrawer._gap;
    // Klavye açıkken (arama) tek satır: çekmece başlığın üstüne taşmasın.
    final rows = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 1
        : math.min(_rows, widget.maxRows);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _handle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SearchField(
            hint: game.t('search'),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        LayerChips(
          game: game,
          selected: _layers,
          onChanged: (next) => setState(() => _layers = next),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: game.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          height: rows * tile + (rows - 1) * gap,
          // Yükseklik animasyonla değişirken satır sayısı o an sığana göre
          // artar ya da azalır; kutular sıkışıp taşmaz.
          child: LayoutBuilder(
            builder: (context, box) => _grid(
              ((box.maxHeight + gap) / (tile + gap)).floor().clamp(1, rows),
            ),
          ),
        ),
      ],
    );
    return ValueListenableBuilder(
      valueListenable: widget.zone,
      child: content,
      builder: (context, zone, child) {
        final bin = zone == DragZone.bin;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.only(
            top: 10,
            bottom: 10 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: bin ? AppColors.danger : AppColors.cardBorder,
              ),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bin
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
          child: child,
        );
      },
    );
  }

  /// Tutamaç: yukarı sürükle = daha çok satır, aşağı = daha az. Dokununca aç/kapa.
  Widget _handle() => GestureDetector(
    key: const ValueKey('drawer-handle'),
    behavior: HitTestBehavior.opaque,
    onTap: () => _setRows(
      _rows == InventoryDrawer.minRows
          ? widget.maxRows
          : InventoryDrawer.minRows,
    ),
    onVerticalDragStart: (_) {
      _rowsAtDragStart = _rows;
      _handleDy = 0;
    },
    onVerticalDragUpdate: (d) {
      _handleDy += d.delta.dy;
      final step =
          InventoryDrawer.tileHeight(MediaQuery.textScalerOf(context)) +
          InventoryDrawer._gap;
      _setRows(_rowsAtDragStart + (-_handleDy / step).round());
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
  );

  Widget _grid(int rows) {
    final list = _inventory();
    if (list.isEmpty) {
      return Center(
        child: Text(
          game.t('none'),
          style: const TextStyle(color: AppColors.ink3),
        ),
      );
    }
    return GridView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: rows,
        mainAxisExtent: 78,
        mainAxisSpacing: InventoryDrawer._gap,
        crossAxisSpacing: InventoryDrawer._gap,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _chip(list[i]),
    );
  }

  Widget _chip(Item it) {
    final isFresh = game.fresh.contains(it.id);
    return GestureDetector(
      key: ValueKey('chip-${it.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onTap(it.id),
      onLongPress: () {
        game.markSeen(it.id);
        widget.onLongPress(it);
      },
      // Rayı yatay kaydırırken çakışma olmasın diye yalnızca dikey sürükleme yeni parça başlatır.
      onVerticalDragStart: (d) => widget.onDragStart(it.id, d.globalPosition),
      onVerticalDragUpdate: (d) => widget.onDragUpdate(it.id, d.globalPosition),
      onVerticalDragEnd: (_) => widget.onDragEnd(it.id, cancelled: false),
      onVerticalDragCancel: () => widget.onDragEnd(it.id, cancelled: true),
      // Üstten hizalı: iki satırlı ad madalyonu yukarı itmesin, satır düz kalsın.
      child: Column(
        children: [
          const SizedBox(height: 3),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Medallion(
                emoji: it.emoji,
                icon: it.icon,
                diameter: Medallion.listDiameter,
              ),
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
          Flexible(
            child: MedallionLabel(
              game.label(it),
              lang: game.lang,
              fontSize: 10.5,
              color: AppColors.ink2,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
