import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../models/history_entry.dart';
import '../models/operator.dart';
import '../models/queue_group.dart';
import 'history_screen.dart';
import '../models/queue_feedback.dart';
import '../services/history_export.dart';
import '../services/group_service.dart';
import '../services/history_metrics.dart';
import '../services/metrics_export.dart';
import '../services/metrics_trend.dart';
import '../services/attendant_metrics.dart';
import '../services/operator_service.dart';
import '../services/queue_analytics.dart';
import '../services/queue_service.dart';
import '../theme/qio_colors.dart';
import '../theme/qio_text_styles.dart';
import '../widgets/abandonment_section.dart';
import '../widgets/attendants_section.dart';
import '../widgets/bi_bars.dart';
import '../widgets/demand_charts.dart';
import '../widgets/delta_badge.dart';
import '../widgets/group_compare_card.dart';
import '../widgets/goals_section.dart';
import '../widgets/group_overview_section.dart';
import '../widgets/metrics_scope_picker.dart';
import '../widgets/qio_card.dart';
import '../widgets/qio_empty_state.dart';
import '../widgets/qio_skeleton.dart';
import '../widgets/trend_chart.dart';
import '../widgets/wait_effort_card.dart';
import '../widgets/qio_responsive_body.dart';
import '../widgets/staffing_section.dart';
import '../theme/qio_palette.dart';

@visibleForTesting
int metricsReportBuilds = 0;

class _ReportKey {
  const _ReportKey({
    required this.data,
    required this.groups,
    required this.period,
    required this.custom,
    required this.scope,
    required this.operatorQueueId,
    required this.locale,
    required this.minute,
  });

  final List<QueueHistoryInput> data;
  final List<QueueGroup> groups;
  final HistoryPeriod period;
  final DateRange? custom;
  final MetricsScope scope;
  final String? operatorQueueId;
  final String locale;
  final int minute;

  @override
  bool operator ==(Object other) =>
      other is _ReportKey &&
      identical(other.data, data) &&
      identical(other.groups, groups) &&
      other.period == period &&
      other.custom == custom &&
      other.scope == scope &&
      other.operatorQueueId == operatorQueueId &&
      other.locale == locale &&
      other.minute == minute;

  @override
  int get hashCode =>
      Object.hash(period, custom, scope, operatorQueueId, locale, minute);
}

class MetricsScreen extends StatefulWidget {
  const MetricsScreen({
    super.key,
    this.loader,
    this.clock,
    this.groupsLoader,
    this.rangePicker,
    this.queues,
  });

  @visibleForTesting
  final QueueService? queues;

  @visibleForTesting
  final Future<List<QueueGroup>> Function()? groupsLoader;

  @visibleForTesting
  final Future<List<QueueHistoryInput>> Function()? loader;
  @visibleForTesting
  final DateTime Function()? clock;
  @visibleForTesting
  final Future<DateTimeRange?> Function(
    BuildContext context,
    DateTimeRange? initial,
    DateTime first,
    DateTime last,
  )?
  rangePicker;

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  late Future<List<QueueHistoryInput>> _future = _load();
  HistoryPeriod _period = HistoryPeriod.last7Days;
  DateRange? _custom;
  String? _operatorQueueId;
  List<QueueHistoryInput> _data = const [];
  bool _exporting = false;
  MetricsScope _scope = MetricsScope.all;
  List<QueueGroup> _groups = const [];
  bool _groupsUnavailable = false;
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _setScope(MetricsScope scope) {
    setState(() {
      _scope = scope;
      _operatorQueueId = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  String _baseName(DateTime now) =>
      'metricas-${_period.fileSlug}${_scopeSlug()}-${formatExportDateTime(now).substring(0, 10)}';

  Future<void> _selectPeriod(HistoryPeriod p) async {
    if (p != HistoryPeriod.custom) {
      setState(() => _period = p);
      return;
    }
    final now = (widget.clock ?? DateTime.now)();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _custom == null
        ? null
        : DateTimeRange(
            start: _custom!.start,
            end: DateTime(
              _custom!.end.year,
              _custom!.end.month,
              _custom!.end.day - 1,
            ),
          );
    final picked = await (widget.rangePicker ?? _defaultRangePicker)(
      context,
      initial,
      DateTime(today.year - 5, today.month, today.day),
      today,
    );
    if (picked == null || !mounted) return;
    final range = customRangeFromPicked(picked.start, picked.end);
    final clamped = rangeFor(HistoryPeriod.custom, now, custom: range)!;
    if (clamped != range) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).customRangeLimited(maxCustomDays),
          ),
        ),
      );
    }
    setState(() {
      _custom = clamped;
      _period = HistoryPeriod.custom;
    });
  }

  Future<DateTimeRange?> _defaultRangePicker(
    BuildContext context,
    DateTimeRange? initial,
    DateTime first,
    DateTime last,
  ) => showDateRangePicker(
    context: context,
    firstDate: first,
    lastDate: last,
    initialDateRange: initial,
  );

  String? _scopeName() {
    switch (_scope.kind) {
      case MetricsScopeKind.all:
        return null;
      case MetricsScopeKind.ungrouped:
        return '';
      case MetricsScopeKind.group:
        for (final g in _groups) {
          if (g.id == _scope.id) return g.name;
        }
      case MetricsScopeKind.queue:
        for (final d in _data) {
          if (d.queue.id == _scope.id) return d.queue.name;
        }
    }
    return null;
  }

  String _scopeSlug() {
    final name = _scopeName();
    if (name == null) return '';
    if (_scope.kind == MetricsScopeKind.ungrouped) return '-sem-grupo';
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final kind = _scope.kind == MetricsScopeKind.group ? 'grupo' : 'fila';
    return '-$kind${slug.isEmpty ? '' : '-$slug'}';
  }

  String _scopeLabel(AppLocalizations l10n) {
    final name = _scopeName();
    if (name == null) return l10n.metricsScopeAll;
    switch (_scope.kind) {
      case MetricsScopeKind.ungrouped:
        return l10n.metricsScopeUngrouped;
      case MetricsScopeKind.group:
        return l10n.metricsScopeGroup(name);
      case MetricsScopeKind.queue:
        return l10n.metricsScopeQueue(name);
      case MetricsScopeKind.all:
        return l10n.metricsScopeAll;
    }
  }

  _ReportKey? _reportKey;
  MetricsReport? _reportValue;

  MetricsReport _report(AppLocalizations l10n, List<QueueHistoryInput> data) {
    final now = (widget.clock ?? DateTime.now)();
    final key = _ReportKey(
      data: data,
      groups: _groups,
      period: _period,
      custom: _custom,
      scope: _scope,
      operatorQueueId: _operatorQueueId,
      locale: l10n.localeName,
      minute: now.millisecondsSinceEpoch ~/ 60000,
    );
    final cached = _reportValue;
    if (cached != null && _reportKey == key) return cached;
    metricsReportBuilds++;
    final report = _buildReport(l10n, data, now);
    _reportKey = key;
    _reportValue = report;
    return report;
  }

  MetricsReport _buildReport(
    AppLocalizations l10n,
    List<QueueHistoryInput> data,
    DateTime now,
  ) {
    final scoped = filterByScope(data, _groups, _scope);
    return buildMetricsReport(
      data: scoped,
      scopeLabel: _scopeLabel(l10n),
      period: _period,
      now: now,
      historyLimit: QueueService.historyFetchLimit,
      unknownOperatorName: l10n.formerOperator,
      operatorQueueId: _operatorQueueId,
      customRange: _custom,
      groupRows: _scope.kind == MetricsScopeKind.all && _groups.isNotEmpty
          ? compareGroups(
              data,
              _groups,
              period: _period,
              now: now,
              custom: _custom,
              historyLimit: QueueService.historyFetchLimit,
            )
          : const [],
      queueRows: _scope.kind == MetricsScopeKind.group
          ? compareQueues(
              scoped,
              period: _period,
              now: now,
              custom: _custom,
              historyLimit: QueueService.historyFetchLimit,
            )
          : const [],
    );
  }

  Future<void> _export(
    Future<void> Function(MetricsReport report) action,
  ) async {
    if (_exporting) return;
    final report = _report(AppLocalizations.of(context), _data);
    if (report.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).nothingToExport)),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      await action(report);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).exportMetricsError),
          backgroundColor: QioColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openGroupHistory(List<QueueHistoryInput> scoped) {
    final name = _scopeName();
    if (name == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HistoryScreen.group(
          groupName: name,
          groupQueues: [for (final d in scoped) d.queue],
          queues: widget.queues,
          clock: widget.clock,
        ),
      ),
    );
  }

  Future<void> _exportCsv() => _export((report) async {
    final l10n = AppLocalizations.of(context);
    final bytes = Uint8List.fromList(
      utf8.encode(buildMetricsCsv(l10n, report, generatedAt: DateTime.now())),
    );
    final fileName = '${_baseName(DateTime.now())}.csv';
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'text/csv', name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
  });

  Future<void> _exportPdf() => _export((report) async {
    final bytes = await buildMetricsPdf(
      l10n: AppLocalizations.of(context),
      report: report,
      generatedAt: DateTime.now(),
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${_baseName(DateTime.now())}.pdf',
    );
  });

  Future<List<QueueHistoryInput>> _load() async {
    final result = widget.loader != null
        ? await widget.loader!()
        : await _loadFromServices();
    if (_operatorQueueId != null &&
        !result.any((d) => d.queue.id == _operatorQueueId)) {
      _operatorQueueId = null;
    }
    var groups = const <QueueGroup>[];
    var groupsUnavailable = false;
    try {
      groups = await _loadGroups();
    } on GroupPermissionDeniedException {
      groupsUnavailable = true;
    } on Exception {
      groups = const [];
    }
    _scope = sanitizeScope(_scope, result, groups);
    if (mounted) {
      setState(() {
        _data = result;
        _groups = groups;
        _groupsUnavailable = groupsUnavailable;
      });
    }
    return result;
  }

  Future<List<QueueGroup>> _loadGroups() async {
    if (widget.groupsLoader != null) return widget.groupsLoader!();
    if (widget.loader != null) return const [];
    return GroupService.instance.fetchGroups();
  }

  Future<List<QueueHistoryInput>> _loadFromServices() async {
    final queues = await QueueService.instance.watchOwnerQueues().first;
    return Future.wait([
      for (final q in queues)
        Future.wait([
          QueueService.instance.fetchHistory(q.id),
          QueueService.instance
              .fetchFeedback(q.id)
              .catchError((_) => <QueueFeedback>[]),
          OperatorService.instance
              .fetchOperators(q.id)
              .catchError((_) => <QueueOperator>[]),
        ]).then(
          (r) => QueueHistoryInput(
            q,
            r[0] as List<HistoryEntry>,
            r[1] as List<QueueFeedback>,
            r[2] as List<QueueOperator>,
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.qio.gray100,
      appBar: AppBar(
        backgroundColor: context.qio.surface,
        title: Text(
          l10n.metricsTitle,
          style: context.qioText.heading2.copyWith(
            fontWeight: FontWeight.w700,
            color: context.qio.textPrimary,
          ),
        ),
        actions: [
          if (_data.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: l10n.exportTooltip,
              icon: const Icon(Icons.file_download_outlined),
              enabled: !_exporting,
              onSelected: (v) => v == 'csv' ? _exportCsv() : _exportPdf(),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'csv', child: Text(l10n.exportCsv)),
                PopupMenuItem(value: 'pdf', child: Text(l10n.exportPdf)),
              ],
            ),
        ],
      ),
      body: QioResponsiveBody(
        child: FutureBuilder<List<QueueHistoryInput>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return QioErrorState(
                message: l10n.loadMetricsError,
                onRetry: () => setState(() {
                  _data = const [];
                  _future = _load();
                }),
              );
            }
            if (!snap.hasData) {
              return const QioSkeletonList(count: 3);
            }
            return _buildContent(l10n, snap.data!);
          },
        ),
      ),
    );
  }

  Widget _buildContent(AppLocalizations l10n, List<QueueHistoryInput> data) {
    if (data.isEmpty) {
      return QioEmptyState(icon: Icons.bar_chart, title: l10n.noQueuesYet);
    }
    final scoped = filterByScope(data, _groups, _scope);
    final report = _report(l10n, data);
    final metrics = report.metrics;
    final distribution = report.distribution;
    final peaks = report.peaks;
    final ranking = report.ranking;
    final pct = (metrics.noShowRate * 100).round();
    Widget? badge(MetricKey key) => report.deltas[key] == null
        ? null
        : DeltaBadge(metric: key, delta: report.deltas[key]!);
    return ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final p in HistoryPeriod.values)
              ChoiceChip(
                label: Text(p.label(l10n)),
                selected: _period == p,
                onSelected: (_) => _selectPeriod(p),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _buildScopeSelector(l10n, data),
        if (_groupsUnavailable)
          Text(l10n.groupsUnavailable, style: context.qioText.caption),
        if (_scope.kind == MetricsScopeKind.group && _scopeName() != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('group-history-open'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.history),
              label: Text(l10n.groupHistoryOpen),
              onPressed: () => _openGroupHistory(scoped),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (report.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: QioEmptyState(
              icon: Icons.bar_chart,
              title: l10n.noMetricsData,
              message: l10n.emptyMetricsHint,
              compact: true,
            ),
          )
        else ...[
          QioCard(
            child: Column(
              children: [
                Row(
                  children: [
                    _Stat(
                      label: l10n.metricsTotal,
                      value: '${metrics.total}',
                      footer: badge(MetricKey.total),
                    ),
                    _Stat(
                      label: l10n.noShowPlural,
                      value: '${metrics.noShow} ($pct%)',
                      footer: badge(MetricKey.noShowRate),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _Stat(
                      label: l10n.avgWait,
                      value: _minutes(l10n, metrics.avgWaitMin),
                      footer: badge(MetricKey.avgWait),
                    ),
                    _Stat(
                      label: l10n.avgService,
                      value: _minutes(l10n, metrics.avgServiceMin),
                      footer: badge(MetricKey.avgService),
                    ),
                  ],
                ),
                if (report.deltas.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.deltaVsPrevious,
                      style: context.qioText.caption,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (report.series.isNotEmpty) ...[
            const SizedBox(height: 16),
            QioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.trendTitle, style: context.qioText.heading3),
                  const SizedBox(height: 12),
                  TrendChart(series: report.series),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          WaitEffortCard(
            waitStats: report.waitStats,
            callEffort: report.callEffort,
          ),
          const SizedBox(height: 16),
          QioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.peakHoursTitle, style: context.qioText.heading3),
                const SizedBox(height: 4),
                Text(l10n.peakHoursSubtitle, style: context.qioText.caption),
                const SizedBox(height: 16),
                _HourlyChart(
                  distribution: distribution,
                  summary: peaks.isEmpty
                      ? l10n.noPeakData
                      : l10n.peakHoursTop(
                          peaks
                              .map((h) => '${h.toString().padLeft(2, '0')}h')
                              .join(', '),
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  peaks.isEmpty
                      ? l10n.noPeakData
                      : l10n.peakHoursTop(
                          peaks
                              .map((h) => '${h.toString().padLeft(2, '0')}h')
                              .join(', '),
                        ),
                  style: context.qioText.body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.mostActiveQueues, style: context.qioText.heading3),
          const SizedBox(height: 8),
          for (final r in ranking)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: QioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name, style: context.qioText.bodyMedium),
                    const SizedBox(height: 2),
                    Text(
                      l10n.queueActivityLine(
                        r.metrics.total,
                        (r.metrics.noShowRate * 100).round(),
                      ),
                      style: context.qioText.caption,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (report.groupRows.isNotEmpty) ...[
            GroupOverviewSection(rows: report.groupRows, onSelect: _setScope),
            const SizedBox(height: 16),
          ],
          if (_scope.kind == MetricsScopeKind.group) ...[
            GroupCompareSection(rows: report.queueRows),
            const SizedBox(height: 16),
          ],
          _buildOperatorSection(l10n, scoped, report),
          if (report.abandonment != null && report.abandonment!.hasData) ...[
            const SizedBox(height: 16),
            AbandonmentSection(
              report: report.abandonment!,
              queueName: report.operatorQueueName,
              truncated: report.truncated,
              historyLimit: report.historyLimit,
            ),
          ],
          const SizedBox(height: 16),
          GoalsSection(report: report.goals),
          if (report.staffing != null && report.staffing!.hasData) ...[
            const SizedBox(height: 16),
            StaffingSection(report: report.staffing!),
          ],
          DemandCharts(report: report),
        ],
      ],
    );
  }

  Widget _buildScopeSelector(
    AppLocalizations l10n,
    List<QueueHistoryInput> data,
  ) {
    return MetricsScopePicker(
      scope: _scope,
      groups: _groups,
      queues: [for (final d in data) d.queue],
      onChanged: _setScope,
    );
  }

  Widget _buildOperatorSection(
    AppLocalizations l10n,
    List<QueueHistoryInput> data,
    MetricsReport report,
  ) {
    final attendants = report.attendants;
    final truncated = report.truncated;
    final names = report.operatorNames;
    String nameOf(AttendantRow r) => r.attendantId == null
        ? l10n.ownerAttendant
        : names[r.attendantId] ?? l10n.formerOperator;
    return Column(
      key: const ValueKey('attendants-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.byOperatorTitle, style: context.qioText.heading3),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: l10n.operatorFilterLabel,
          child: DropdownButton<String?>(
            isExpanded: true,
            value: _operatorQueueId,
            onChanged: (v) => setState(() => _operatorQueueId = v),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(l10n.operatorFilterAll),
              ),
              for (final d in data)
                DropdownMenuItem<String?>(
                  value: d.queue.id,
                  child: Text(d.queue.name, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ),
        if (truncated) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.historyTruncatedWarning(QueueService.historyFetchLimit),
              style: context.qioText.caption,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (attendants.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l10n.noOperatorData, style: context.qioText.body),
          )
        else
          AttendantsBody(rows: attendants, nameOf: nameOf),
      ],
    );
  }
}

String _minutes(AppLocalizations l10n, double? v) {
  if (v == null) return '—';
  if (v < 1) return l10n.durationLessThanMinute;
  return l10n.durationMinutes(v.round());
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.footer});

  final String label;
  final String value;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.qioText.label),
          const SizedBox(height: 4),
          Text(value, style: context.qioText.heading2),
          ?footer,
        ],
      ),
    );
  }
}

class _HourlyChart extends StatelessWidget {
  const _HourlyChart({required this.distribution, required this.summary});

  final List<int> distribution;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final max = distribution.fold<int>(0, (m, v) => v > m ? v : m);
    return HourBars(
      fractions: [for (final v in distribution) fractionOf(v, max)],
      semantics: summary,
    );
  }
}
