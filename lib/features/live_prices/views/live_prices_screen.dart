import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/haptics.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../buy_sell_ticket/views/buy_sell_ticket_screen.dart';
import '../widgets/market_telemetry_panel.dart';
import '../widgets/stock_card.dart';

export '../widgets/stock_card.dart';

class LivePricesScreen extends ConsumerStatefulWidget {
  const LivePricesScreen({super.key});

  @override
  ConsumerState<LivePricesScreen> createState() => _LivePricesScreenState();
}

class _LivePricesScreenState extends ConsumerState<LivePricesScreen> {
  bool _showControls = false;
  bool _showSearch = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tickInterval = ref.watch(tickIntervalProvider);
    final isStress = tickInterval <= AppConstants.stressTickIntervalMs;
    final symbolOrder = ref.watch(filteredMarketSymbolsProvider);
    final feed = ref.watch(marketDataFeedProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final currentFilter = ref.watch(marketFilterProvider);
    final currentSort = ref.watch(marketSortProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogoMark(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text('Live Market', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Center(
              child: LiveFeedStatusDot(
                isRunning: feed.isRunning,
                isStress: isStress,
              ),
            ),
          ),
          IconButton(
            icon: Icon(_showSearch ? Icons.search_off : Icons.search),
            tooltip: 'Search Stocks',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  ref.read(marketSearchQueryProvider.notifier).state = '';
                }
              });
            },
          ),
          IconButton(
            icon: Icon(_showControls ? Icons.tune : Icons.tune_outlined),
            tooltip: 'Configure Tick Rate & Telemetry',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _showControls = !_showControls),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _showControls
                ? StressTelemetryPanel(tickInterval: tickInterval)
                : const SizedBox.shrink(),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: _showSearch
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: SizedBox(
                      height: 42,
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: const TextStyle(fontSize: 13.5),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          hintText: 'Search stock or sector...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 38,
                            maxHeight: 42,
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 17),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                            marketSearchQueryProvider.notifier)
                                        .state = '';
                                  },
                                )
                              : null,
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 36,
                            maxHeight: 42,
                          ),
                        ),
                        onChanged: (v) {
                          ref.read(marketSearchQueryProvider.notifier).state =
                              v;
                        },
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          // Market Control Strip: Filters + Breadth + Sort
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: theme.scaffoldBackgroundColor,
            child: Row(
              children: [
                // Segmented Filter Pills
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: theme.dividerColor, width: 0.7),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: MarketFilter.values.map((filter) {
                            final selected = currentFilter == filter;
                            return InkWell(
                              onTap: () {
                                AppHaptics.selection();
                                ref.read(marketFilterProvider.notifier).state =
                                    filter;
                              },
                              borderRadius: BorderRadius.circular(7),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? theme.colorScheme.primary
                                          .withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  filter.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? theme.colorScheme.primary
                                        : theme.textTheme.bodyMedium?.color,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const CompactBreadthPill(),
                const SizedBox(width: 6),
                PopupMenuButton<MarketSort>(
                  tooltip: 'Sort Market',
                  initialValue: currentSort,
                  offset: const Offset(0, 38),
                  elevation: 8,
                  color: theme.cardColor,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.dividerColor, width: 0.8),
                  ),
                  onSelected: (v) {
                    AppHaptics.selection();
                    ref.read(marketSortProvider.notifier).state = v;
                  },
                  itemBuilder: (context) => MarketSort.values
                      .map((s) => PopupMenuItem(
                            value: s,
                            child: Row(
                              children: [
                                Icon(
                                  s == currentSort
                                      ? Icons.check
                                      : Icons.sort,
                                  size: 16,
                                  color: s == currentSort
                                      ? theme.colorScheme.primary
                                      : theme.hintColor,
                                ),
                                const SizedBox(width: 8),
                                Text(s.label,
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          ))
                      .toList(),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: theme.dividerColor, width: 0.7),
                    ),
                    child: Icon(Icons.sort, size: 18, color: theme.hintColor),
                  ),
                ),
              ],
            ),
          ),
          const TradingColumnHeader(
            leftLabel: 'STOCK / RANGE',
            centerLabel: 'TREND',
            rightLabel: 'LTP / CHG',
          ),
          Expanded(
            child: symbolOrder.symbols.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.filter_list_off,
                    title: 'No Matching Stocks',
                    subtitle: 'Adjust your filter or search query',
                  )
                : ListView.builder(
                    key: const ValueKey('live-prices-list'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.zero,
                    itemExtent: 86,
                    itemCount: symbolOrder.symbols.length,
                    itemBuilder: (context, index) {
                      final symbol = symbolOrder.symbols[index];
                      return StockCard(
                        key: ValueKey('live-$symbol'),
                        symbol: symbol,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  BuySellTicketScreen(initialSymbol: symbol),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
