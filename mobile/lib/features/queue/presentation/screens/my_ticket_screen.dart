import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/queue_models.dart';

class MyTicketScreen extends StatefulWidget {
  const MyTicketScreen({
    super.key,
    required this.state,
    required this.onFindDoctor,
    this.refreshSignal,
  });

  final WaitLessState state;
  final VoidCallback onFindDoctor;
  final ValueNotifier<int>? refreshSignal;

  @override
  State<MyTicketScreen> createState() => _MyTicketScreenState();
}

class _MyTicketScreenState extends State<MyTicketScreen> {
  final _timeFmt = DateFormat('h:mm a');

  List<PatientTicket> _tickets = const [];
  bool _loading = true;
  bool _actionBusy = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadTickets();
    widget.refreshSignal?.addListener(_onExternalRefresh);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadTickets(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    widget.refreshSignal?.removeListener(_onExternalRefresh);
    super.dispose();
  }

  void _onExternalRefresh() {
    _loadTickets(silent: false);
  }

  Future<void> _loadTickets({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await widget.state.queueRepository.getMyTickets(
        includeHistory: true,
      );
      if (!mounted) return;
      setState(() {
        _tickets = list;
        _error = null;
      });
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

  Future<void> _cancelTicket(PatientTicket ticket) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Ticket?'),
        content: Text(
          'Cancel your ticket ${ticket.tokenNumber} with ${ticket.doctorName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Ticket'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _actionBusy = true);
    try {
      await widget.state.queueRepository.cancelTicket(ticket.tokenId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ticket ${ticket.tokenNumber} cancelled')),
      );
      await _loadTickets();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _rejoinTicket(PatientTicket ticket) async {
    setState(() => _actionBusy = true);
    try {
      await widget.state.queueRepository.rejoinTicket(ticket.tokenId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ticket ${ticket.tokenNumber} rejoined queue')),
      );
      await _loadTickets();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTickets = _tickets.where((t) => t.isActive).toList();
    final pastTickets = _tickets.where((t) => !t.isActive).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Ticket'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _loadTickets(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadTickets(),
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
            else if (activeTickets.isEmpty && pastTickets.isEmpty)
              _buildNoTicketsCard()
            else ...[
              if (activeTickets.isEmpty) ...[
                _buildNoTicketsCard(),
                const SizedBox(height: 20),
              ] else ...[
                ...activeTickets.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildActiveTicketCard(t),
                  ),
                ),
              ],
              if (pastTickets.isNotEmpty) ...[
                const Text(
                  'Past Tickets',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...pastTickets.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildPastTicketCard(t),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTicketCard(PatientTicket ticket) {
    final (bannerBg, bannerFg, bannerIcon, statusText) = switch (ticket.status) {
      'CALLED' => (
        AppColors.accent,
        Colors.white,
        Icons.campaign_rounded,
        'It\'s Your Turn! Go to Doctor\'s Room',
      ),
      'IN_SERVICE' => (
        AppColors.success,
        Colors.white,
        Icons.medical_services_rounded,
        'In Consultation with Doctor',
      ),
      'SKIPPED' => (
        AppColors.warning,
        Colors.white,
        Icons.warning_amber_rounded,
        'You Were Skipped — Tap Rejoin Below',
      ),
      _ => (
        AppColors.primaryLight,
        AppColors.primarySurface,
        Icons.hourglass_top_rounded,
        'Waiting in Queue',
      ),
    };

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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bannerBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(bannerIcon, size: 18, color: bannerFg),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: bannerFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YOUR TICKET NUMBER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.primarySurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ticket.tokenNumber,
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1.0,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              if (ticket.predictedStart != null &&
                  ticket.status == 'WAITING') ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'EXPECTED TURN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: AppColors.primarySurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _timeFmt.format(ticket.predictedStart!),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentLight,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _StatCell(
                  label: 'Now Serving',
                  value: ticket.nowServing ?? '—',
                ),
                _StatCell(
                  label: 'Ahead of You',
                  value: '${ticket.patientsAhead}',
                ),
                _StatCell(
                  label: 'Est. Wait',
                  value: ticket.estimatedWaitMinutes == 0
                      ? 'Now'
                      : '~${ticket.estimatedWaitMinutes} min',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            ticket.doctorName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${ticket.departmentName} • ${ticket.specialization}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.primarySurface,
            ),
          ),
          if (ticket.changeReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              ticket.changeReason,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.primarySurface,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (ticket.canRejoin) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _actionBusy ? null : () => _rejoinTicket(ticket),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Rejoin Queue'),
            ),
          ],
          if (ticket.canCancel) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _actionBusy ? null : () => _cancelTicket(ticket),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.errorSurface,
              ),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text('Cancel Ticket'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPastTicketCard(PatientTicket ticket) {
    final isCompleted = ticket.status == 'COMPLETED';
    return SoftCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              ticket.tokenNumber,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.doctorName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${ticket.departmentName} • ${ticket.sessionDate}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.successSurface
                  : AppColors.errorSurface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isCompleted ? 'Done' : 'Cancelled',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isCompleted
                    ? AppColors.success
                    : AppColors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoTicketsCard() {
    return SoftCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              size: 32,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Active Ticket',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose a doctor from the Doctors tab to get your queue ticket and see your waiting time.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: widget.onFindDoctor,
            icon: const Icon(Icons.search_rounded),
            label: const Text('Find a Doctor'),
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
            'Could not load your ticket',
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
            onPressed: () => _loadTickets(),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.primarySurface,
            ),
          ),
        ],
      ),
    );
  }
}
