import 'dart:async';
import 'dart:math' as math;

import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../controllers/home_controller.dart';
import '../models/operator.dart';
import '../models/queue.dart';
import '../models/queue_group.dart';
import '../services/action_errors.dart';
import '../services/auth_service.dart';
import '../services/brand_palette.dart';
import '../services/deep_link.dart';
import '../services/goal_risk.dart';
import '../services/group_service.dart';
import '../services/home_grouping.dart';
import '../services/join_url.dart';
import '../services/haptics.dart';
import '../services/home_prompts.dart';
import '../services/push_service.dart';
import '../services/queue_sort.dart';
import '../services/onboarding_service.dart';
import '../services/operator_service.dart';
import '../services/queue_service.dart';
import '../theme/qio_colors.dart';
import '../theme/qio_text_styles.dart';
import '../widgets/group_alerts_dialog.dart';
import '../widgets/group_batch_menu.dart';
import '../widgets/group_picker.dart';
import '../widgets/move_to_group_sheet.dart';
import '../widgets/onboarding_tour.dart';
import '../widgets/qio_empty_state.dart';
import '../widgets/queue_panel/status_message_dialog.dart';
import '../widgets/qio_responsive_body.dart';
import '../widgets/shell/glass_bar.dart';
import '../widgets/shell/queue_row.dart';
import 'account_screen.dart';
import 'create_queue_screen.dart';
import 'groups_screen.dart';
import 'join_operator_screen.dart';
import 'metrics_screen.dart';
import 'qr_poster_screen.dart';
import 'queue_panel_screen.dart';
import '../theme/qio_palette.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.auth,
    this.queues,
    this.operators,
    this.enableIntegrations = true,
    this.prompts,
    this.groups,
    this.collapseStore,
  });

  final AuthService? auth;
  final QueueService? queues;
  final OperatorService? operators;
  @visibleForTesting
  final bool enableIntegrations;
  @visibleForTesting
  final HomePrompts? prompts;
  final GroupService? groups;
  @visibleForTesting
  final GroupCollapseStore? collapseStore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  QueueService get _queues => widget.queues ?? QueueService.instance;
  OperatorService get _operators =>
      widget.operators ?? OperatorService.instance;

  late final HomeController _controller = HomeController(
    ownedSource: _queues.watchOwnerQueues,
    operatingSource: _operators.watchMyOperatorQueues,
    requestsSource: _operators.watchMyRequests,
    groupsSource: _watchGroups,
  );

  StreamSubscription<Uri>? _linkSub;
  HomePrompts? _prompts;
  String _query = '';
  final _searchController = TextEditingController();
  QueueSort _sort = QueueSort.name;
  final Map<String, int> _waiting = {};
  final Map<String, StreamSubscription<int>> _waitingSubs = {};
  Set<String> _collapsed = {};
  bool _collapsedTouched = false;

  GroupCollapseStore get _collapseStore =>
      widget.collapseStore ?? const SharedPrefsGroupCollapseStore();

  String get _uid =>
      (widget.auth ?? AuthService.instance).currentUser?.uid ?? '';

  Stream<List<QueueGroup>> _watchGroups() {
    try {
      return (widget.groups ?? GroupService.instance).watchGroups();
    } catch (_) {
      return Stream.value(const <QueueGroup>[]);
    }
  }

  final Set<String> _batchBusy = {};
  bool _selecting = false;
  bool _moving = false;
  Set<String> _selected = {};

  List<String> _selectedOwned() {
    final owned = {for (final q in _controller.ownedQueues) q.id};
    return [
      for (final id in _selected)
        if (owned.contains(id)) id,
    ];
  }

  void _enterSelection([String? queueId]) {
    if (queueId != null) Haptics.instance.selection();
    setState(() {
      _selecting = true;
      _selected = {?queueId};
    });
  }

  void _exitSelection() {
    setState(() {
      _selecting = false;
      _selected = {};
    });
  }

  void _toggleSelect(String queueId) {
    final next = {..._selected};
    if (!next.remove(queueId)) next.add(queueId);
    setState(() => _selected = next);
  }

  Future<void> _moveSelected() async {
    if (_moving) return;
    final ids = _selectedOwned();
    if (ids.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final service = widget.groups ?? GroupService.instance;
    final target = await showMoveToGroupSheet(
      context,
      groups: _controller.groups,
      count: ids.length,
    );
    if (target == null || !mounted) return;
    setState(() => _moving = true);
    String message;
    var failed = false;
    var done = false;
    try {
      var groupId = target.groupId;
      var groupName = l10n.groupNone;
      if (target.createNew) {
        final name = await showGroupNameDialog(context, title: l10n.groupNew);
        if (name == null || !mounted) return;
        final created = await service.createGroup(name);
        groupId = created.id;
        groupName = created.name;
      } else if (groupId != null) {
        groupName = _controller.groups.firstWhere((g) => g.id == groupId).name;
      }
      final result = await service.setQueuesGroup(ids, groupId);
      if (result.isEmpty) {
        message = l10n.moveGroupEmpty;
        failed = true;
      } else if (result.isComplete) {
        message = l10n.moveGroupDone(result.updated, groupName);
        done = true;
      } else if (result.isPartial) {
        message = l10n.moveGroupPartial(result.updated, result.total);
        failed = true;
      } else {
        message = l10n.genericActionError;
        failed = true;
      }
    } on Exception catch (e) {
      message = groupErrorMessage(l10n, e);
      failed = true;
    } finally {
      if (mounted) setState(() => _moving = false);
    }
    if (done && mounted) _exitSelection();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed ? QioColors.error : null,
        ),
      );
  }

  Future<void> _groupBatch(HomeSection s, GroupBatchAction action) async {
    final group = s.group;
    if (group == null || !_batchBusy.add(group.id)) return;
    setState(() {});
    try {
      await runGroupBatch(
        context,
        service: _queues,
        groupId: group.id,
        groupName: group.name,
        count: s.queues.length,
        action: action,
      );
    } finally {
      _batchBusy.remove(group.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _groupAlerts(HomeSection s) async {
    final group = s.group;
    if (group == null || !_batchBusy.add(group.id)) return;
    setState(() {});
    try {
      await runGroupApplyAlerts(
        context,
        service: _queues,
        groupId: group.id,
        groupName: group.name,
        queues: s.queues,
      );
    } finally {
      _batchBusy.remove(group.id);
      if (mounted) setState(() {});
    }
  }

  void _toggleSection(String id) {
    final next = {..._collapsed};
    if (!next.remove(id)) next.add(id);
    setState(() {
      _collapsed = next;
      _collapsedTouched = true;
    });
    _collapseStore.save(_uid, next);
  }

  @override
  void initState() {
    super.initState();
    QueueSortPrefs.load().then((sort) {
      if (!mounted) return;
      setState(() => _sort = sort);
      _syncWaitingSubs();
    });
    _collapseStore.load(_uid).then((saved) {
      if (!mounted || _collapsedTouched) return;
      setState(() => _collapsed = saved);
    });
    _controller.addListener(_syncWaitingSubs);
    _prompts =
        widget.prompts ??
        (widget.enableIntegrations ? _defaultPrompts() : null);
    if (_prompts != null) _controller.addListener(_onControllerChanged);
    if (!widget.enableIntegrations) return;
    final links = AppLinks();
    links.getInitialLink().then((uri) {
      if (uri != null && mounted) _openLink(uri);
    });
    _linkSub = links.uriLinkStream.listen(_openLink);
    if (PushService.instance.supported) _initPush();
  }

  StreamSubscription<RemoteMessage>? _pushSub;

  Future<void> _initPush() async {
    try {
      await PushService.instance.registerIfAllowed();
    } on Exception {
      // push is optional
    }
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    final initialId = initial == null ? null : queueIdFromPush(initial.data);
    if (initialId != null && mounted) _openQueue(initialId);
    _pushSub = FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final id = queueIdFromPush(m.data);
      if (id != null) _openQueue(id);
    });
  }

  HomePrompts _defaultPrompts() => HomePrompts(
    runTour: _runTour,
    shouldPromptPush: () async =>
        PushService.instance.supported &&
        await PushService.instance.shouldPrompt(),
    askPush: _askForPush,
    canShowDialog: () => mounted,
  );

  bool _wasCurrent = true;

  bool _routeCurrent() => ModalRoute.of(context)?.isCurrent ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = _routeCurrent();
    final returned = current && !_wasCurrent;
    _wasCurrent = current;
    if (returned && _prompts != null) _onControllerChanged();
  }

  void _syncWaitingSubs() {
    final needed = {
      ..._controller.ownedQueues.map((q) => q.id),
      ..._controller.operatingQueues.map((o) => o.queueId),
    };
    for (final id in _waitingSubs.keys.toList()) {
      if (!needed.contains(id)) {
        _waitingSubs.remove(id)?.cancel();
        _waiting.remove(id);
      }
    }
    for (final id in needed) {
      if (_waitingSubs.containsKey(id)) continue;
      _waitingSubs[id] = _queues.watchWaitingCount(id).listen((count) {
        if (!mounted) return;
        setState(() => _waiting[id] = count);
      }, onError: (_) {});
    }
  }

  void _setSort(QueueSort sort) {
    setState(() => _sort = sort);
    _syncWaitingSubs();
    QueueSortPrefs.save(sort);
  }

  void _onControllerChanged() {
    if (_controller.isLoading || _controller.hasError) return;
    final hasOwned = _controller.ownedQueues.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prompts?.onQueues(hasOwned: hasOwned, routeFree: _routeCurrent);
    });
  }

  Future<void> _askForPush() async {
    final l10n = AppLocalizations.of(context);
    await PushService.instance.markPrompted();
    if (!mounted) return;
    final enable = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.pushPromptTitle),
        content: Text(l10n.pushPromptBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.pushPromptNotNow),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.pushPromptEnable),
          ),
        ],
      ),
    );
    if (enable == true) await PushService.instance.enable();
  }

  Future<void> _openLink(Uri uri) async {
    final queueId = queueIdFromLink(uri);
    if (queueId == null) return;
    await _openQueue(queueId);
  }

  Future<void> _openQueue(String queueId) async {
    final access = await _queues.resolveAccess(queueId);
    if (!mounted) return;
    if (access == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkForCustomers)),
      );
      await launchUrl(
        clientUrlForQueue(queueId),
        mode: LaunchMode.externalApplication,
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QueuePanelScreen(
          queueId: queueId,
          queueName: access.queue.name,
          isOwner: access.isOwner,
        ),
      ),
    );
  }

  int _tab = 0;
  final Set<int> _visited = {0};

  void _selectTab(int index) {
    if (index == _tab) return;
    setState(() {
      _tab = index;
      _visited.add(index);
    });
  }

  void _openCreate() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const CreateQueueScreen()));

  void _openJoinOperator() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const JoinOperatorScreen()));

  void _openPanel(String queueId, String name, {required bool isOwner}) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QueuePanelScreen(
            queueId: queueId,
            queueName: name,
            isOwner: isOwner,
          ),
        ),
      );

  void _openGroups() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: const GroupsScreen(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.removeListener(_syncWaitingSubs);
    _searchController.dispose();
    for (final sub in _waitingSubs.values) {
      sub.cancel();
    }
    _linkSub?.cancel();
    _pushSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  final _fabKey = GlobalKey();
  final _accountKey = GlobalKey();
  final _firstQueueKey = GlobalKey();

  Future<void> _runTour() async {
    if (!mounted || _tab != 0) return;
    final hasOwned = _controller.ownedQueues.isNotEmpty;
    final l10n = AppLocalizations.of(context);
    await showOnboardingTour(context, OnboardingTour.home, [
      OnboardingStep(
        key: _fabKey,
        title: l10n.tourHomeFabTitle,
        body: l10n.tourHomeFabBody,
        above: true,
      ),
      if (hasOwned)
        OnboardingStep(
          key: _firstQueueKey,
          title: l10n.tourHomeQueueTitle,
          body: l10n.tourHomeQueueBody,
        ),
      OnboardingStep(
        key: _accountKey,
        title: l10n.tourHomeAccountTitle,
        body: l10n.tourHomeAccountBody,
        above: true,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedCount = _selectedOwned().length;
    return PopScope(
      canPop: !_selecting && _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selecting) {
          if (!_moving) _exitSelection();
          return;
        }
        _selectTab(0);
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: context.qio.ground,
        body: IndexedStack(
          index: _tab,
          children: [
            _queuesTab(l10n),
            if (_visited.contains(1))
              MetricsScreen(queues: widget.queues)
            else
              const SizedBox.shrink(),
            if (_visited.contains(2))
              AccountScreen(auth: widget.auth)
            else
              const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _selecting
            ? GlassSelectionBar(
                count: selectedCount,
                busy: _moving,
                onMove: _moveSelected,
                onExit: _exitSelection,
              )
            : GlassNavBar(
                index: _tab,
                onSelect: _selectTab,
                onCreate: _openCreate,
                createKey: _fabKey,
                tabs: [
                  GlassBarTab(
                    key: const ValueKey('tab-queues'),
                    icon: Icons.view_agenda_outlined,
                    selectedIcon: Icons.view_agenda,
                    label: l10n.tabQueues,
                  ),
                  GlassBarTab(
                    key: const ValueKey('tab-metrics'),
                    icon: Icons.insights_outlined,
                    selectedIcon: Icons.insights,
                    label: l10n.tabMetrics,
                  ),
                  GlassBarTab(
                    key: _accountKey,
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    label: l10n.tabAccount,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _queuesTab(AppLocalizations l10n) {
    return SafeArea(
      bottom: false,
      child: QioResponsiveBody(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final bottom = MediaQuery.paddingOf(context).bottom + 32;
            final header = _TitleRow(
              title: l10n.tabQueues,
              actions: _controller.ownedQueues.isEmpty || _selecting
                  ? const []
                  : [
                      _HeaderAction(
                        key: const ValueKey('home-groups'),
                        icon: Icons.folder_outlined,
                        label: l10n.groups,
                        onPressed: _openGroups,
                      ),
                      _HeaderAction(
                        key: const ValueKey('home-select'),
                        icon: Icons.checklist,
                        label: l10n.selectShort,
                        semanticLabel: l10n.queueSelect,
                        onPressed: _enterSelection,
                      ),
                    ],
            );
            if (_controller.hasError) {
              return Column(
                children: [
                  header,
                  Expanded(child: QioErrorState(onRetry: _controller.retry)),
                ],
              );
            }
            if (_controller.isLoading) {
              return ListView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
                children: [
                  header,
                  const SizedBox(height: 8),
                  const _SkeletonBlock(),
                ],
              );
            }
            return _buildBody(
              header,
              bottom,
              _controller.ownedQueues,
              _controller.operatingQueues,
              _controller.pendingRequests,
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    Widget header,
    double bottom,
    List<Queue> owned,
    List<QueueOperator> operating,
    List<OperatorRequest> requests,
  ) {
    final l10n = AppLocalizations.of(context);
    if (owned.isEmpty && operating.isEmpty && requests.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
        children: [
          header,
          _EmptyQueues(onJoinOperator: _openJoinOperator),
        ],
      );
    }
    final showHeaders = operating.isNotEmpty || requests.isNotEmpty;
    final tools = showQueueTools(owned.length);
    List<Queue> arrange(List<Queue> list) => tools
        ? filterAndSortQueues(
            list,
            query: _query,
            sort: _sort,
            waiting: _waiting,
          )
        : list;
    final sections = buildHomeSections(owned, _controller.groups);
    final grouped = sections.isNotEmpty;
    final fullSections = {for (final s in sections) s.id: s};
    final visibleSections = [
      for (final s in sections)
        if (arrange(s.queues) case final qs when qs.isNotEmpty)
          HomeSection(group: s.group, queues: qs),
    ];
    final visible = grouped
        ? [for (final s in visibleSections) ...s.queues]
        : arrange(owned);
    final scaleMax = [
      for (final q in owned) _waiting[q.id] ?? 0,
      for (final o in operating) _waiting[o.queueId] ?? 0,
    ].fold(0, math.max);
    var firstKeyUsed = false;

    Widget ownerRow(Queue q, {bool visibleNow = true}) {
      final useKey = visibleNow && !firstKeyUsed;
      if (useKey) firstKeyUsed = true;
      final waiting = _waiting[q.id] ?? 0;
      final atRisk = waitGoalAtRisk(
        estimatedWaitMin(waiting, manual: q.avgServiceMin),
        q.goals,
      );
      return KeyedSubtree(
        key: useKey ? _firstQueueKey : null,
        child: QueueRow(
          key: ValueKey(q.id),
          queue: q,
          waiting: waiting,
          scaleMax: scaleMax,
          warning: atRisk ? l10n.goalRiskTitle : null,
          onTap: () => _openPanel(q.id, q.name, isOwner: true),
          selecting: _selecting,
          selected: _selected.contains(q.id),
          onToggleSelect: () => _toggleSelect(q.id),
          onLongPress: _selecting || _moving
              ? null
              : () => _enterSelection(q.id),
          menu: _selecting ? null : _QueueMenu(queue: q, queues: _queues),
        ),
      );
    }

    final searching = tools && foldForSearch(_query).isNotEmpty;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
      children: [
        header,
        if (tools) _buildTools(l10n),
        if (showHeaders && owned.isNotEmpty && !grouped)
          ShellSectionHeader(title: l10n.sectionOwnerTitle),
        if (tools && visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              l10n.noQueuesMatch,
              textAlign: TextAlign.center,
              style: context.qioText.body.copyWith(
                color: context.qio.textSecondary,
              ),
            ),
          ),
        if (grouped)
          for (final s in visibleSections)
            _GroupSection(
              key: ValueKey('group-${s.id}'),
              title: s.group?.name ?? l10n.groupNone,
              color: s.group?.color,
              queueCount: s.queues.length,
              waiting: sumWaiting(s.queues, _waiting),
              expanded: searching || !_collapsed.contains(s.id),
              batchMenu: s.group == null
                  ? null
                  : GroupBatchMenu(
                      groupName: s.group!.name,
                      queues: fullSections[s.id]!.queues,
                      enabled: !_batchBusy.contains(s.id),
                      onSelected: (a) => _groupBatch(fullSections[s.id]!, a),
                      onApplyAlerts: () => _groupAlerts(fullSections[s.id]!),
                    ),
              onToggle: searching ? null : () => _toggleSection(s.id),
              children: [
                for (final q in s.queues)
                  ownerRow(
                    q,
                    visibleNow: searching || !_collapsed.contains(s.id),
                  ),
              ],
            )
        else if (visible.isNotEmpty) ...[
          if (!showHeaders) const SizedBox(height: 8),
          const ColumnCaption(),
          QueueBlock(children: [for (final q in visible) ownerRow(q)]),
        ],
        if (operating.isNotEmpty) ...[
          ShellSectionHeader(title: l10n.sectionOperatorTitle),
          const ColumnCaption(),
          QueueBlock(
            children: [
              for (final op in operating)
                _OperatorRow(
                  key: ValueKey('op-${op.queueId}'),
                  operator: op,
                  waiting: _waiting[op.queueId] ?? 0,
                  scaleMax: scaleMax,
                  queues: _queues,
                  onOpen: (q) => _openPanel(q.id, q.name, isOwner: false),
                ),
            ],
          ),
        ],
        if (requests.isNotEmpty) ...[
          ShellSectionHeader(title: l10n.sectionRequestsTitle),
          QueueBlock(
            children: [
              for (final r in requests)
                _RequestRow(request: r, operators: _operators),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTools(AppLocalizations l10n) {
    String label(QueueSort sort) => switch (sort) {
      QueueSort.name => l10n.sortByName,
      QueueSort.recent => l10n.sortByRecent,
      QueueSort.waiting => l10n.sortByWaiting,
    };
    final p = context.qio;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.line),
    );
    final compact = isLargeText(context);
    final sortButton = PopupMenuButton<QueueSort>(
      key: const ValueKey('home-sort'),
      tooltip: l10n.sortQueues,
      initialValue: _sort,
      onSelected: _setSort,
      itemBuilder: (_) => [
        for (final sort in QueueSort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: sort == _sort,
            child: Text(label(sort)),
          ),
      ],
      child: Semantics(
        button: true,
        label: '${l10n.sortQueues}: ${label(_sort)}',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sort, size: 20, color: p.primaryText),
                ...[
                  const SizedBox(width: 6),
                  Text(
                    label(_sort),
                    style: context.qioText.bodyMedium.copyWith(
                      color: p.primaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Builder(
        builder: (context) {
          final search = TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.searchQueuesHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clear,
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: p.cell,
              border: border,
              enabledBorder: border,
              constraints: const BoxConstraints(minHeight: 48),
            ),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [search, sortButton],
            );
          }
          return Row(
            children: [
              Expanded(child: search),
              const SizedBox(width: 4),
              sortButton,
            ],
          );
        },
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.title, required this.actions});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 0, 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.5),
              style: context.qioText.display.copyWith(
                color: context.qio.textPrimary,
                letterSpacing: -0.6,
                height: 1.1,
              ),
            ),
          ),
          if (actions.isNotEmpty) Wrap(children: actions),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final String? semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onPressed,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: context.qio.primaryText,
        ),
      ),
    );
  }
}

class _EmptyQueues extends StatelessWidget {
  const _EmptyQueues({required this.onJoinOperator});

  final VoidCallback onJoinOperator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(
          color: p.cell,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                '0',
                style: context.qioText.panelNumber.copyWith(
                  fontSize: 72,
                  color: p.unlit,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.emptyQueuesTitle,
              style: context.qioText.heading2.copyWith(color: p.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.emptyQueuesBody,
              style: context.qioText.body.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              key: const ValueKey('empty-join-operator'),
              onPressed: onJoinOperator,
              icon: const Icon(Icons.badge_outlined, size: 20),
              label: Text(l10n.joinAsOperator),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: p.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock();

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: p.line,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return ExcludeSemantics(
      child: QueueBlock(
        children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(140 - i * 12.0, 14),
                        const SizedBox(height: 8),
                        bar(64, 10),
                      ],
                    ),
                  ),
                  bar(28, 28),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupSection extends StatelessWidget {
  const _GroupSection({
    super.key,
    required this.title,
    required this.queueCount,
    required this.waiting,
    required this.expanded,
    required this.onToggle,
    required this.children,
    this.batchMenu,
    this.color,
  });

  final Color? color;
  final String title;
  final int queueCount;
  final int waiting;
  final bool expanded;
  final VoidCallback? onToggle;
  final List<Widget> children;
  final Widget? batchMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    final animate = !MediaQuery.of(context).disableAnimations;
    final duration = animate
        ? const Duration(milliseconds: 200)
        : Duration.zero;
    final queuesText = l10n.groupSectionQueues(queueCount);
    final waitingText = l10n.groupSectionWaiting(waiting);
    final stateText = expanded
        ? l10n.groupSectionExpanded
        : l10n.groupSectionCollapsed;
    final block = QueueBlock(children: children);
    final compact = isLargeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: onToggle != null,
                expanded: expanded,
                label: l10n.groupSectionSemantics(
                  title,
                  queuesText,
                  waitingText,
                  stateText,
                ),
                excludeSemantics: true,
                onTap: onToggle,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onToggle,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 6),
                      child: Row(
                        children: [
                          AnimatedRotation(
                            turns: expanded ? 0 : -0.25,
                            duration: duration,
                            child: Icon(
                              Icons.expand_more,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (color != null) ...[
                            Container(
                              key: const ValueKey('group-color-bar'),
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: ensureContrast(color!, p.ground),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (color == null) const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.qioText.heading3.copyWith(
                                    color: p.textPrimary,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  compact
                                      ? '$queuesText · $waitingText'
                                      : queuesText,
                                  style: context.qioText.caption.copyWith(
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PanelCount(count: waiting, small: true),
                                Text(
                                  l10n.waitingLabel,
                                  style: context.qioText.caption.copyWith(
                                    fontSize: 11,
                                    color: p.textSecondary,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            batchMenu ?? const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 8),
        if (animate)
          AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded ? block : const SizedBox(width: double.infinity),
          )
        else if (expanded)
          block,
      ],
    );
  }
}

enum _RowAction { toggleStatus, qr }

class _QueueMenu extends StatefulWidget {
  const _QueueMenu({required this.queue, required this.queues});

  final Queue queue;
  final QueueService queues;

  @override
  State<_QueueMenu> createState() => _QueueMenuState();
}

class _QueueMenuState extends State<_QueueMenu> {
  bool _busy = false;

  Future<void> _toggleStatus() async {
    if (_busy) return;
    final q = widget.queue;
    final target = q.status == QueueStatus.open
        ? QueueStatus.paused
        : QueueStatus.open;
    StatusChange? change;
    if (target != QueueStatus.open) {
      change = await showStatusMessageDialog(context, target);
      if (change == null || !mounted) return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await widget.queues.updateQueueStatus(
        q.id,
        target,
        message: change?.message,
        resumeAt: change?.resumeAt,
      );
    } on Exception catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(describeActionError(e).message(l10n)),
            backgroundColor: QioColors.error,
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openQr() {
    final q = widget.queue;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrPosterScreen(
          queueName: q.name,
          joinUrl: q.slug == null
              ? widget.queues.queueJoinUrl(q.id)
              : shortUrl(q.slug!),
          queueId: q.id,
          logoUrl: q.logoUrl,
          brandColor: q.brandColor,
          posterTitle: q.posterTitle,
          canEdit: true,
          queues: widget.queues,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = widget.queue;
    final open = q.status == QueueStatus.open;
    return PopupMenuButton<_RowAction>(
      key: ValueKey('queue-menu-${q.id}'),
      tooltip: l10n.queueActionsLabel(q.name),
      enabled: !_busy,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.more_vert, color: context.qio.textSecondary),
      onSelected: (a) => switch (a) {
        _RowAction.toggleStatus => _toggleStatus(),
        _RowAction.qr => _openQr(),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _RowAction.toggleStatus,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              open ? Icons.pause_circle_outline : Icons.play_circle_outline,
            ),
            title: Text(open ? l10n.pause : l10n.reopen),
          ),
        ),
        PopupMenuItem(
          value: _RowAction.qr,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.qr_code_2),
            title: Text(l10n.quickQr),
          ),
        ),
      ],
    );
  }
}

class _OperatorRow extends StatefulWidget {
  const _OperatorRow({
    super.key,
    required this.operator,
    required this.waiting,
    required this.scaleMax,
    required this.queues,
    required this.onOpen,
  });

  final QueueOperator operator;
  final int waiting;
  final int scaleMax;
  final QueueService queues;
  final ValueChanged<Queue> onOpen;

  @override
  State<_OperatorRow> createState() => _OperatorRowState();
}

class _OperatorRowState extends State<_OperatorRow> {
  late final Stream<Queue> _queueStream = widget.queues.watchQueue(
    widget.operator.queueId,
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Queue>(
      stream: _queueStream,
      builder: (context, snap) {
        final queue = snap.data;
        if (queue == null) {
          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.operator.queueName,
                  style: context.qioText.heading3.copyWith(
                    color: context.qio.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }
        return QueueRow(
          queue: queue,
          waiting: widget.waiting,
          scaleMax: widget.scaleMax,
          onTap: () => widget.onOpen(queue),
        );
      },
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.request, required this.operators});

  final OperatorRequest request;
  final OperatorService operators;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    final pending = request.status == OperatorRequestStatus.pending;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OperatorPendingScreen(
            queueId: request.queueId,
            queueName: request.queueName,
          ),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
          child: Row(
            children: [
              Icon(
                pending ? Icons.hourglass_top : Icons.block,
                size: 20,
                color: pending ? p.statusPausedText : p.statusClosedText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.queueName,
                      style: context.qioText.bodyMedium.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      switch (request.status) {
                        OperatorRequestStatus.removed =>
                          l10n.requestRemovedStatus,
                        OperatorRequestStatus.rejected =>
                          l10n.requestRejectedStatus,
                        _ => l10n.awaitingApproval,
                      },
                      style: context.qioText.caption.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (pending)
                const SizedBox(width: 12)
              else
                IconButton(
                  tooltip: l10n.dismiss,
                  icon: Icon(Icons.close, color: p.textSecondary),
                  onPressed: () => operators.cancelMyRequest(request.queueId),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
