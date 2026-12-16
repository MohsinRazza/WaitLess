import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/queue_models.dart';

class DoctorQueueScreen extends StatefulWidget {
  const DoctorQueueScreen({
    super.key,
    required this.state,
    this.onWaitingCountChanged,
  });

  final WaitLessState state;
  final ValueChanged<int>? onWaitingCountChanged;

  @override
  State<DoctorQueueScreen> createState() => _DoctorQueueScreenState();
}

class _DoctorQueueScreenState extends State<DoctorQueueScreen> {
  final _timeFmt = DateFormat('h:mm a');

  DoctorQueueBoard? _board;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _pollTimer;
  Timer? _elapsedTicker;

  @override
  void initState() {
    super.initState();
    _loadBoard();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadBoard(silent: true),
    );
    _elapsedTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _board?.currentToken?.status == 'IN_SERVICE') {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _elapsedTicker?.cancel();
    super.dispose();
  }

  String _formatElapsed(DateTime? startedAt) {
    if (startedAt == null) return '00:00';
    final diff = DateTime.now().difference(startedAt);
    final totalSecs = diff.isNegative ? 0 : diff.inSeconds;
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _loadBoard({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final board = await widget.state.queueRepository.getDoctorTodayQueue();
      if (!mounted) return;
      setState(() {
        _board = board;
        _error = null;
      });
      widget.onWaitingCountChanged?.call(board.waitingCount);
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted && !silent) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _runAction(
    Future<DoctorQueueBoard> Function() action, {
    String? successMessage,
  }) async {
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() => _board = updated);
      widget.onWaitingCountChanged?.call(updated.waitingCount);
      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = _board;
    final docName = board?.doctorName ?? widget.state.user?.name ?? 'Doctor';
    final deptName =
        board?.departmentName ?? widget.state.user?.departmentName ?? 'OPD';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Today\'s Queue'),
            Text(
              '$docName • $deptName',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _loadBoard(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadBoard(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildErrorCard()
            else if (board != null) ...[
              _buildAvailabilityAndStats(board),
              const SizedBox(height: 16),
              _buildCurrentPatientCard(board),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Waiting Patients',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${board.waitingCount} waiting',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (board.waitingTokens.isEmpty)
                SoftCard(
                  borderRadius: 18,
                  padding: const EdgeInsets.all(20),
                  child: const Text(
                    'No patients waiting in the queue right now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...board.waitingTokens.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildWaitingRow(item),
                  ),
                ),
              if (board.skippedTokens.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Skipped / Absent',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...board.skippedTokens.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildSkippedRow(item),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvailabilityAndStats(DoctorQueueBoard board) {
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                board.available
                    ? Icons.check_circle_rounded
                    : Icons.pause_circle_filled_rounded,
                color:
                    board.available ? AppColors.success : AppColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      board.available ? 'Accepting Patients' : 'Not Available',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      board.available
                          ? 'Patients can get queue tickets'
                          : 'Hidden from new ticket bookings',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: board.available,
                onChanged: _busy
                    ? null
                    : (val) => _runAction(
                          () => widget.state.queueRepository
                              .updateDoctorAvailability(val),
                        ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              _MetricTile(
                label: 'Waiting',
                value: '${board.waitingCount}',
                color: AppColors.accent,
              ),
              _MetricTile(
                label: 'Completed',
                value: '${board.completedCount}',
                color: AppColors.success,
              ),
              _MetricTile(
                label: 'Total Today',
                value: '${board.totalToday}',
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPatientCard(DoctorQueueBoard board) {
    final current = board.currentToken;

    if (current == null) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppColors.heroShadow,
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'CURRENT PATIENT',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: AppColors.primarySurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              board.waitingTokens.isEmpty
                  ? 'Queue is Empty'
                  : 'Ready for Next Patient',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              board.waitingTokens.isEmpty
                  ? 'New patient tickets will appear here automatically.'
                  : 'Next up: ${board.waitingTokens.first.tokenNumber} — ${board.waitingTokens.first.patientName}',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.primarySurface,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: (_busy || board.waitingTokens.isEmpty)
                  ? null
                  : () => _runAction(
                        () => widget.state.queueRepository.callNextPatient(),
                        successMessage: 'Next patient called',
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Call Next Patient'),
            ),
          ],
        ),
      );
    }

    final isInService = current.status == 'IN_SERVICE';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.heroShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isInService ? AppColors.success : AppColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isInService
                      ? 'IN CONSULTATION • ${_formatElapsed(current.startedAt)}'
                      : 'CALLED',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                current.tokenNumber,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            current.patientName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (current.patientPhone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              current.patientPhone,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.primarySurface,
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (!isInService) ...[
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _runAction(
                        () => widget.state.queueRepository
                            .startConsultation(current.tokenId),
                        successMessage:
                            'Started consultation for ${current.tokenNumber}',
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start Consultation'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _runAction(
                        () => widget.state.queueRepository
                            .skipPatient(current.tokenId),
                        successMessage: '${current.tokenNumber} marked absent',
                      ),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.primaryLight,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.person_off_outlined, size: 18),
              label: const Text('Mark Absent'),
            ),
          ] else ...[
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _runAction(
                        () => widget.state.queueRepository
                            .completeConsultation(current.tokenId),
                        successMessage: 'Completed ${current.tokenNumber}',
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Complete Consultation'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWaitingRow(DoctorQueueItem item) {
    return SoftCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: item.priority
                  ? AppColors.errorSurface
                  : AppColors.primarySurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              item.tokenNumber,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: item.priority
                    ? AppColors.onErrorContainer
                    : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.issuedAt != null
                      ? '${item.patientPhone} • Joined ${_timeFmt.format(item.issuedAt!)}'
                      : item.patientPhone,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            item.estimatedWaitMinutes == 0
                ? 'Next'
                : '~${item.estimatedWaitMinutes}m',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkippedRow(DoctorQueueItem item) {
    return SoftCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.warningSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              item.tokenNumber,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.warning,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  item.patientPhone,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _runAction(
                      () => widget.state.queueRepository
                          .rejoinPatientAsDoctor(item.tokenId),
                      successMessage: '${item.tokenNumber} rejoined queue',
                    ),
            child: const Text('Rejoin'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 36, color: AppColors.error),
          const SizedBox(height: 10),
          const Text(
            'Could not load queue',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => _loadBoard(),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
