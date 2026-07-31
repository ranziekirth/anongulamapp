import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/bug_report_store.dart';
import '../../theme/app_theme.dart';

/// Menu → Bug Reports for an admin account: everything users have reported,
/// newest first.
///
/// Opening this screen is what counts as reading, so the badge on the Menu row
/// clears here. Each card can be marked resolved, which is the only editing an
/// admin can do — the report itself stays as the user wrote it.
class AdminBugReportsScreen extends StatefulWidget {
  const AdminBugReportsScreen({super.key});

  @override
  State<AdminBugReportsScreen> createState() => _AdminBugReportsScreenState();
}

class _AdminBugReportsScreenState extends State<AdminBugReportsScreen> {
  List<BugReport> _reports = const [];
  bool _loading = true;
  String? _error;

  /// null = show everything, otherwise one of the status constants.
  String? _filter;

  @override
  void initState() {
    super.initState();
    _load();
    BugReportStore.markAllRead();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await BugReportStore.fetchAll();
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load bug reports. Check your connection, and make '
            'sure the bug_reports table exists in Supabase.';
        _loading = false;
      });
    }
  }

  List<BugReport> get _visible => _filter == null
      ? _reports
      : [for (final r in _reports) if (r.status == _filter) r];

  int get _openCount =>
      _reports.where((r) => r.status == BugReportStore.statusNew).length;

  Future<void> _toggleStatus(BugReport report) async {
    final next = report.isResolved
        ? BugReportStore.statusNew
        : BugReportStore.statusResolved;

    try {
      final updated = await BugReportStore.setStatus(report.id, next);
      if (!mounted) return;
      setState(() {
        _reports = [
          for (final r in _reports) r.id == updated.id ? updated : r,
        ];
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(error is BugReportException
              ? error.message
              : 'Could not update this report.'),
        ));
    }
  }

  Future<void> _copy(BugReport report) async {
    await Clipboard.setData(ClipboardData(text: report.asText));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Report copied.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: const Text('Bug Reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _buildMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Something went wrong',
        body: _error!,
        action: OutlinedButton(onPressed: _load, child: const Text('Try again')),
      );
    }
    if (_reports.isEmpty) {
      return RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: _load,
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.18),
            _buildMessage(
              icon: Icons.bug_report_outlined,
              title: 'No bugs reported',
              body: 'When someone reports a problem from Help & FAQ, it shows '
                  'up here.',
            ),
          ],
        ),
      );
    }

    final visible = _visible;

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 16, bottom: 30),
        itemCount: visible.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _SummaryCard(total: _reports.length, open: _openCount);
          }
          if (index == 1) return _buildFilters();
          return _ReportCard(
            report: visible[index - 2],
            onToggleStatus: () => _toggleStatus(visible[index - 2]),
            onCopy: () => _copy(visible[index - 2]),
          );
        },
      ),
    );
  }

  Widget _buildFilters() {
    Widget chip(String label, String? value) {
      final selected = _filter == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(() => _filter = value),
          labelStyle: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textMedium,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Row(
        children: [
          chip('All', null),
          chip('Open', BugReportStore.statusNew),
          chip('Resolved', BugReportStore.statusResolved),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String body,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.textLight,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 18), action],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary — how many reports there are, and how many still need looking at.
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final int total;
  final int open;

  const _SummaryCard({required this.total, required this.open});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _stat('$open', 'still open'),
          const SizedBox(width: 20),
          Container(width: 1, height: 46, color: Colors.white24),
          const SizedBox(width: 20),
          _stat('$total', total == 1 ? 'report total' : 'reports total'),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// One report.
// ─────────────────────────────────────────────────────────────────────────────
class _ReportCard extends StatelessWidget {
  final BugReport report;
  final VoidCallback onToggleStatus;
  final VoidCallback onCopy;

  const _ReportCard({
    required this.report,
    required this.onToggleStatus,
    required this.onCopy,
  });

  static const Color _openColor = Color(0xFFE53935);
  static const Color _resolvedColor = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    final statusColor = report.isResolved ? _resolvedColor : _openColor;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  report.initial,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (report.userEmail != null &&
                        report.userEmail != report.displayName) ...[
                      const SizedBox(height: 2),
                      Text(
                        report.userEmail!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                report.relativeTime,
                style: const TextStyle(fontSize: 11, color: AppTheme.textLight),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _pill(report.category, AppTheme.primary),
              _pill(report.isResolved ? 'Resolved' : 'Open', statusColor),
              _pill(report.device, AppTheme.textLight),
              _pill(report.appVersion, AppTheme.textLight),
            ],
          ),
          const SizedBox(height: 12),
          _block(report.description),
          if (report.steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Steps to reproduce',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textLight,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 6),
            _block(report.steps),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '#${report.shortId}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textLight),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onCopy,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textLight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 34),
                ),
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: const Text('Copy', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 4),
              OutlinedButton(
                onPressed: onToggleStatus,
                style: OutlinedButton.styleFrom(
                  foregroundColor: statusColor,
                  side: BorderSide(color: statusColor, width: 1.4),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  report.isResolved ? 'Reopen' : 'Mark resolved',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _block(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryPale,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          height: 1.5,
          color: AppTheme.textMedium,
        ),
      ),
    );
  }
}
