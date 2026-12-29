import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/lottery_models.dart';
import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';

/// Opens the interactive [AddTicketSheet] modal bottom sheet.
Future<LotteryTicket?> showAddTicketSheet(
  BuildContext context, {
  String? initialGameId,
}) {
  return showModalBottomSheet<LotteryTicket>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AddTicketSheet(initialGameId: initialGameId),
  );
}

/// Saved tickets tracker with KPI summary, winners filter, undoable delete,
/// and interactive ticket picker sheet.
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  bool _winnersOnly = false;

  Future<void> _deleteWithUndo(
    BuildContext context,
    LotteryStore store,
    LotteryTicket ticket,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await store.deleteTicket(ticket.id);
    if (!context.mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Removed "${ticket.label.isEmpty ? 'Saved Ticket' : ticket.label}"',
        ),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.goldDark,
          onPressed: () {
            store.restoreTicket(ticket);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final theme = Theme.of(context);
    final palette = context.lottoPalette;
    final allTickets = store.tickets;

    final filteredTickets = _winnersOnly
        ? allTickets.where((t) {
            final best = store.getBestMatchForTicket(t);
            final latest = store.getLatestMatchForTicket(t);
            return (best?.isWinner ?? false) || (latest?.isWinner ?? false);
          }).toList()
        : allTickets;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My Tickets',
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Auto-checked against every draw result',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: palette.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Quick Add Ticket',
                          onPressed: () => showAddTicketSheet(context),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Summary KPI row.
                    Row(
                      children: [
                        Expanded(
                          child: _KpiTile(
                            label: 'Active Tickets',
                            value: '${allTickets.length}',
                            icon: Icons.confirmation_number_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _KpiTile(
                            label: 'Winners',
                            value: '${store.winningTicketsCount}',
                            icon: Icons.emoji_events_rounded,
                            color: palette.gold,
                            highlight: store.winningTicketsCount > 0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _KpiTile(
                            label: 'Games',
                            value: '${store.games.length}',
                            icon: Icons.public_rounded,
                            color: palette.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        FilterChip(
                          label: Text(
                            'Winners Only (${store.winningTicketsCount})',
                          ),
                          avatar: Icon(
                            Icons.emoji_events_outlined,
                            size: 16,
                            color: _winnersOnly
                                ? palette.goldStrong
                                : palette.mutedText,
                          ),
                          selected: _winnersOnly,
                          onSelected: (selected) {
                            setState(() => _winnersOnly = selected);
                          },
                        ),
                        const Spacer(),
                        Text(
                          '${filteredTickets.length} shown',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
            if (filteredTickets.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: palette.subtleSurface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _winnersOnly
                                ? Icons.emoji_events_outlined
                                : Icons.confirmation_number_outlined,
                            size: 32,
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _winnersOnly
                              ? 'No winning tickets yet'
                              : 'No saved tickets yet',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _winnersOnly
                              ? 'Switch off the filter or add more tickets to track future draws.'
                              : 'Tap "Add Ticket" to pick numbers or generate a Quick Pick.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_winnersOnly)
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => _winnersOnly = false),
                            child: const Text('Show All Tickets'),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () => showAddTicketSheet(context),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Add First Ticket'),
                          ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                sliver: SliverList.separated(
                  itemCount: filteredTickets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final ticket = filteredTickets[index];
                    final game = store.gameById(ticket.gameId);
                    final latestMatch = store.getLatestMatchForTicket(ticket);
                    final bestMatch = store.getBestMatchForTicket(ticket);
                    final displayMatch =
                        (bestMatch?.isWinner ?? false)
                            ? bestMatch
                            : (latestMatch ?? bestMatch);

                    return _TicketCard(
                      ticket: ticket,
                      game: game,
                      match: displayMatch,
                      onDelete: () => _deleteWithUndo(context, store, ticket),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddTicketSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Ticket'),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.lottoPalette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: highlight
            ? palette.goldContainer.withValues(alpha: 0.6)
            : theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight
              ? palette.gold.withValues(alpha: 0.45)
              : palette.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTheme.tabular(
              theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.game,
    required this.match,
    required this.onDelete,
  });

  final LotteryTicket ticket;
  final LotteryGame? game;
  final MatchResult? match;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.lottoPalette;
    final accent = AppTheme.parseHexColor(game?.accentHex ?? '#0B6E4F');
    final bonusColor = AppTheme.parseHexColor(
      game?.bonusHex ?? '#F5B700',
      fallback: AppTheme.goldAccent,
    );
    final isWinner = match?.isWinner ?? false;
    final matchedMain = match?.matchedMain.toSet() ?? const <int>{};
    final matchedBonus = match?.matchedBonus.toSet() ?? const <int>{};
    final hasAnyMatch = matchedMain.isNotEmpty || matchedBonus.isNotEmpty;
    final dateFmt = DateFormat('MMM d, y');
    final drawDateFmt = DateFormat('EEE, MMM d');

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isWinner
              ? palette.gold.withValues(alpha: 0.65)
              : palette.cardBorder,
          width: isWinner ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    game?.shortName ?? ticket.gameId.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            ticket.label.isEmpty
                                ? (game?.name ?? 'Saved Ticket')
                                : ticket.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (ticket.isQuickPick)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: palette.subtleSurface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    size: 11,
                                    color: palette.mutedText,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    'Quick Pick',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: palette.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${game?.name ?? ticket.gameId} · Added ${dateFmt.format(ticket.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete ticket',
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: palette.mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LotteryBallRow(
              mainNumbers: ticket.mainNumbers,
              bonusNumbers: ticket.bonusNumbers,
              bonusLabel: game?.bonusLabel ?? '',
              accentColor: accent,
              bonusColor: bonusColor,
              matchedMain: matchedMain,
              matchedBonus: matchedBonus,
              dimUnmatched: hasAnyMatch,
              size: LotteryBallSize.normal,
              spacing: 6,
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: palette.cardBorder),
            const SizedBox(height: 10),
            Row(
              children: [
                if (match != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isWinner
                          ? palette.goldContainer
                          : palette.subtleSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isWinner
                            ? palette.gold.withValues(alpha: 0.55)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isWinner
                              ? Icons.emoji_events_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 13,
                          color: isWinner
                              ? palette.onGoldContainer
                              : palette.mutedText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          match!.prizeTier,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isWinner
                                ? palette.onGoldContainer
                                : palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                if (match != null)
                  Text(
                    'vs ${drawDateFmt.format(match!.drawDate)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive modal sheet for creating a new lottery ticket with a circular
/// number picker grid and Quick Pick generator.
class AddTicketSheet extends StatefulWidget {
  const AddTicketSheet({super.key, this.initialGameId});

  final String? initialGameId;

  @override
  State<AddTicketSheet> createState() => _AddTicketSheetState();
}

class _AddTicketSheetState extends State<AddTicketSheet> {
  late String _selectedGameId;
  final Set<int> _selectedMain = {};
  final Set<int> _selectedBonus = {};
  final TextEditingController _labelController = TextEditingController();
  bool _usedQuickPick = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<LotteryStore>();
    if (widget.initialGameId != null &&
        store.gameById(widget.initialGameId!) != null) {
      _selectedGameId = widget.initialGameId!;
    } else if (store.gameById(store.pinnedWidgetGameId) != null) {
      _selectedGameId = store.pinnedWidgetGameId;
    } else {
      _selectedGameId = store.games.isNotEmpty ? store.games.first.id : '';
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  void _selectGame(String gameId) {
    if (_selectedGameId == gameId) return;
    setState(() {
      _selectedGameId = gameId;
      _selectedMain.clear();
      _selectedBonus.clear();
      _usedQuickPick = false;
    });
  }

  void _toggleMain(LotteryGame game, int number) {
    HapticFeedback.selectionClick();
    setState(() {
      _usedQuickPick = false;
      if (_selectedMain.contains(number)) {
        _selectedMain.remove(number);
      } else if (_selectedMain.length < game.mainCount) {
        _selectedMain.add(number);
      }
    });
  }

  void _toggleBonus(LotteryGame game, int number) {
    HapticFeedback.selectionClick();
    setState(() {
      _usedQuickPick = false;
      if (_selectedBonus.contains(number)) {
        _selectedBonus.remove(number);
      } else if (_selectedBonus.length < game.bonusCount) {
        _selectedBonus.add(number);
      }
    });
  }

  void _quickPick(LotteryStore store) {
    HapticFeedback.mediumImpact();
    final pick = store.generateQuickPick(_selectedGameId);
    setState(() {
      _selectedMain
        ..clear()
        ..addAll(pick.main);
      _selectedBonus
        ..clear()
        ..addAll(pick.bonus);
      _usedQuickPick = true;
    });
  }

  void _clear() {
    setState(() {
      _selectedMain.clear();
      _selectedBonus.clear();
      _usedQuickPick = false;
    });
  }

  Future<void> _save(LotteryStore store, LotteryGame game) async {
    if (_saving) return;
    setState(() => _saving = true);
    final sortedMain = _selectedMain.toList()..sort();
    final sortedBonus = _selectedBonus.toList()..sort();
    final labelText = _labelController.text.trim();
    final saved = await store.addTicket(
      gameId: game.id,
      mainNumbers: sortedMain,
      bonusNumbers: sortedBonus,
      label: labelText.isEmpty
          ? (_usedQuickPick ? 'Quick Pick' : 'Saved Pick')
          : labelText,
      isQuickPick: _usedQuickPick,
    );
    if (!mounted) return;
    Navigator.of(context).pop(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved ${game.name} ticket!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final game = store.gameById(_selectedGameId) ??
        (store.games.isNotEmpty ? store.games.first : null);
    final theme = Theme.of(context);
    final palette = context.lottoPalette;

    if (game == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('No lottery games available.'),
      );
    }

    final accent = AppTheme.parseHexColor(game.accentHex);
    final bonusColor = AppTheme.parseHexColor(
      game.bonusHex,
      fallback: AppTheme.goldAccent,
    );
    final isComplete =
        _selectedMain.length == game.mainCount &&
        _selectedBonus.length == game.bonusCount;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Ticket',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Pick your numbers or tap Quick Pick',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _quickPick(store),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('Quick Pick'),
                  ),
                ],
              ),
            ),
            // Game selector strip.
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: store.games.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final g = store.games[index];
                  final selected = g.id == game.id;
                  return ChoiceChip(
                    label: Text(g.name),
                    selected: selected,
                    onSelected: (_) => _selectGame(g.id),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            // Live selection preview strip.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: palette.subtleSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${_selectedMain.length}/${game.mainCount} picked',
                          style: AppTheme.tabular(
                            theme.textTheme.labelLarge?.copyWith(
                              color: _selectedMain.length == game.mainCount
                                  ? palette.success
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (game.bonusCount > 0) ...[
                          const SizedBox(width: 10),
                          Text(
                            '· ${_selectedBonus.length}/${game.bonusCount} ${game.bonusLabel.isEmpty ? "bonus" : game.bonusLabel}',
                            style: AppTheme.tabular(
                              theme.textTheme.labelLarge?.copyWith(
                                color: _selectedBonus.length == game.bonusCount
                                    ? palette.gold
                                    : palette.mutedText,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (_selectedMain.isNotEmpty ||
                            _selectedBonus.isNotEmpty)
                          TextButton(
                            onPressed: _clear,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                    if (_selectedMain.isNotEmpty ||
                        _selectedBonus.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      LotteryBallRow(
                        mainNumbers: (_selectedMain.toList()..sort()),
                        bonusNumbers: (_selectedBonus.toList()..sort()),
                        bonusLabel: game.bonusLabel,
                        accentColor: accent,
                        bonusColor: bonusColor,
                        size: LotteryBallSize.compact,
                        spacing: 5,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Scrollable picker grids + label field.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _labelController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Ticket label (optional)',
                        hintText: 'e.g. Birthday Picks, Friday Luck',
                        prefixIcon: Icon(Icons.label_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Pick ${game.mainCount} Main Numbers (1–${game.mainMax})',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    _NumberPickerGrid(
                      maxNumber: game.mainMax,
                      selected: _selectedMain,
                      selectedColor: theme.colorScheme.primary,
                      onSelectedInk: theme.colorScheme.onPrimary,
                      onTap: (n) => _toggleMain(game, n),
                    ),
                    if (game.bonusCount > 0 && game.bonusMax > 0) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Pick ${game.bonusCount} ${game.bonusLabel.isEmpty ? "Bonus" : game.bonusLabel} ${game.bonusCount == 1 ? "Number" : "Numbers"} (1–${game.bonusMax})',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      _NumberPickerGrid(
                        maxNumber: game.bonusMax,
                        selected: _selectedBonus,
                        selectedColor: bonusColor,
                        onSelectedInk: bonusColor.computeLuminance() > 0.56
                            ? const Color(0xFF1F1600)
                            : Colors.white,
                        onTap: (n) => _toggleBonus(game, n),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Sticky Save bar.
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                border: Border(top: BorderSide(color: palette.cardBorder)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isComplete && !_saving
                        ? () => _save(store, game)
                        : null,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      isComplete
                          ? 'Save Ticket'
                          : 'Select ${game.mainCount - _selectedMain.length} more main'
                                '${game.bonusCount > _selectedBonus.length ? " · ${game.bonusCount - _selectedBonus.length} bonus" : ""}',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberPickerGrid extends StatelessWidget {
  const _NumberPickerGrid({
    required this.maxNumber,
    required this.selected,
    required this.selectedColor,
    required this.onSelectedInk,
    required this.onTap,
  });

  final int maxNumber;
  final Set<int> selected;
  final Color selectedColor;
  final Color onSelectedInk;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.lottoPalette;
    final theme = Theme.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int n = 1; n <= maxNumber; n++)
          _NumberCircleButton(
            number: n,
            isSelected: selected.contains(n),
            selectedColor: selectedColor,
            onSelectedInk: onSelectedInk,
            surfaceColor: theme.colorScheme.surfaceContainerLowest,
            borderColor: palette.cardBorder,
            textColor: theme.colorScheme.onSurface,
            onTap: () => onTap(n),
          ),
      ],
    );
  }
}

class _NumberCircleButton extends StatelessWidget {
  const _NumberCircleButton({
    required this.number,
    required this.isSelected,
    required this.selectedColor,
    required this.onSelectedInk,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  final int number;
  final bool isSelected;
  final Color selectedColor;
  final Color onSelectedInk;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? selectedColor : surfaceColor,
      shape: CircleBorder(
        side: BorderSide(
          color: isSelected ? selectedColor : borderColor,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Text(
              AppTheme.formatBallNumber(number),
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? onSelectedInk : textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
