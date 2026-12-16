import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/queue_models.dart';

class MyTicketScreen extends StatefulWidget {
  const MyTicketScreen({
    super.key,
    required this.state,
    required this.onFindDoctor,
    this.refreshSignal,
    this.onActiveTicketsChanged,
  });

  final WaitLessState state;
  final VoidCallback onFindDoctor;
  final ValueNotifier<int>? refreshSignal;
  final ValueChanged<List<PatientTicket>>? onActiveTicketsChanged;

  @override
  State<MyTicketScreen> createState() => _MyTicketScreenState();
}

class _MyTicketScreenState extends State<MyTicketScreen> {
  final _timeFmt = DateFormat('h:mm a');

  List<PatientTicket> _tickets = const [];
  final Set<String> _alertedCalledTokenIds = {};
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

      // Alert with haptic feedback when a token transitions into CALLED
      for (final t in list) {
        if (t.status == 'CALLED' &&
            !_alertedCalledTokenIds.contains(t.tokenId)) {
          _alertedCalledTokenIds.add(t.tokenId);
          HapticFeedback.heavyImpact();
        }
      }

      setState(() {
        _tickets = list;
        _error = null;
      });
      widget.onActiveTicketsChanged?.call(
        list.where((t) => t.isActive).toList(),
      );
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

  Future<void> _checkIn(PatientTicket ticket) async {
    setState(() => _actionBusy = true);
    try {
      await widget.state.appointmentRepository
          .checkInAppointment(ticket.appointmentId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checked in! Ticket ${ticket.tokenNumber} is now live.'),
          backgroundColor: AppColors.success,
        ),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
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
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _QueueTicketCard(
                      ticket: t,
                      timeFmt: _timeFmt,
                      actionBusy: _actionBusy,
                      onCheckIn: () => _checkIn(t),
                      onCancel: () => _cancelTicket(t),
                      onRejoin: () => _rejoinTicket(t),
                    ),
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
                    child: _PastTicketStub(ticket: t),
                  ),
                ),
              ],
            ],
          ],
        ),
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

/// Clean perforated OPD queue ticket with crisp notch shadows (no shadow bleed
/// inside the cutouts) and a minimal verified ticket footer instead of a raw barcode.
class _QueueTicketCard extends StatelessWidget {
  const _QueueTicketCard({
    required this.ticket,
    required this.timeFmt,
    required this.actionBusy,
    required this.onCheckIn,
    required this.onCancel,
    required this.onRejoin,
  });

  final PatientTicket ticket;
  final DateFormat timeFmt;
  final bool actionBusy;
  final VoidCallback onCheckIn;
  final VoidCallback onCancel;
  final VoidCallback onRejoin;

  static const double _cornerRadius = 22;
  static const double _notchRadius = 13;

  @override
  Widget build(BuildContext context) {
    final isGenerated = ticket.status == 'GENERATED';
    final isCalled = ticket.status == 'CALLED';
    final isInService = ticket.status == 'IN_SERVICE';
    final friendlyDate = DateFormatters.friendlyIsoDate(ticket.sessionDate);
    final canCheckInNow =
        isGenerated && DateFormatters.isTodayIso(ticket.sessionDate);

    final (statusColor, statusLabel, statusIcon) = switch (ticket.status) {
      'GENERATED' => (
        AppColors.primaryLight,
        'RESERVED • $friendlyDate',
        Icons.event_available_rounded,
      ),
      'CALLED' => (
        AppColors.accent,
        'YOUR TURN — GO TO ROOM',
        Icons.campaign_rounded,
      ),
      'IN_SERVICE' => (
        AppColors.success,
        'IN CONSULTATION',
        Icons.medical_services_rounded,
      ),
      'SKIPPED' => (
        AppColors.warning,
        'SKIPPED — TAP REJOIN',
        Icons.warning_amber_rounded,
      ),
      _ => (
        AppColors.accent,
        'WAITING IN QUEUE',
        Icons.hourglass_top_rounded,
      ),
    };

    final shortRef = ticket.tokenId.length >= 6
        ? ticket.tokenId.substring(0, 6).toUpperCase()
        : ticket.tokenId.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // TOP STUB (Navy Token Header) — PhysicalShape clips shadow cleanly around notches!
        PhysicalShape(
          clipper: const _TicketTopClipper(
            cornerRadius: _cornerRadius,
            notchRadius: _notchRadius,
          ),
          color: AppColors.primary,
          elevation: 6,
          shadowColor: const Color(0x220E1B33),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_hospital_rounded,
                      size: 16,
                      color: AppColors.accentLight,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ticket.hospitalName ?? 'WaitLess Hospital OPD',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primarySurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      friendlyDate,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primarySurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          statusLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isGenerated ? 'RESERVED TOKEN NO.' : 'QUEUE TICKET NO.',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: AppColors.primarySurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ticket.tokenNumber,
                  style: const TextStyle(
                    fontSize: 54,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.5,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 18),
                if (isGenerated)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.how_to_reg_outlined,
                          size: 16,
                          color: AppColors.accentLight,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            canCheckInNow
                                ? 'Your visit is today — tap Check In below to join the queue'
                                : 'Scheduled for $friendlyDate — check in on your visit day',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _TopStat(
                          label: 'NOW SERVING',
                          value: ticket.nowServing ?? '—',
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.primary,
                        ),
                        _TopStat(
                          label: 'AHEAD OF YOU',
                          value: '${ticket.patientsAhead}',
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.primary,
                        ),
                        _TopStat(
                          label: 'EST. WAIT',
                          value: ticket.estimatedWaitMinutes == 0
                              ? 'Now'
                              : '~${ticket.estimatedWaitMinutes} min',
                          highlight: true,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),

        // PERFORATION TEAR LINE (clean dashed divider between the two notches)
        SizedBox(
          height: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _notchRadius),
            child: CustomPaint(
              painter: _DashedLinePainter(
                color: AppColors.border,
                dashWidth: 7,
                dashSpace: 5,
              ),
            ),
          ),
        ),

        // BOTTOM STUB (Crisp White Paper Details) — PhysicalShape clips cleanly around notches!
        PhysicalShape(
          clipper: const _TicketBottomClipper(
            cornerRadius: _cornerRadius,
            notchRadius: _notchRadius,
          ),
          color: AppColors.surface,
          elevation: 6,
          shadowColor: const Color(0x180E1B33),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _TicketField(
                        label: 'DOCTOR',
                        value: ticket.doctorName,
                        subValue: ticket.specialization,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        ticket.departmentName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentDeep,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _TicketField(
                        label: isGenerated ? 'VISIT DATE' : 'ISSUED AT',
                        value: isGenerated
                            ? friendlyDate
                            : (ticket.issuedAt != null
                                ? timeFmt.format(ticket.issuedAt!)
                                : '—'),
                      ),
                    ),
                    Expanded(
                      child: _TicketField(
                        label: isGenerated ? 'QUEUE STATUS' : 'EXPECTED TURN',
                        value: isGenerated
                            ? 'Not Checked In'
                            : (isCalled || isInService)
                                ? 'Right Now'
                                : (ticket.predictedStart != null
                                    ? timeFmt.format(ticket.predictedStart!)
                                    : '—'),
                        valueColor:
                            isGenerated ? AppColors.primary : AppColors.accent,
                      ),
                    ),
                  ],
                ),
                if (ticket.changeReason.isNotEmpty && !isGenerated) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ticket.changeReason,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                // Clean OPD Ticket Verification Strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'OPD PASS  •  ${ticket.tokenNumber}  •  #$shortRef',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canCheckInNow) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: actionBusy ? null : onCheckIn,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                    label: const Text('Check In Now'),
                  ),
                ],
                if (ticket.canRejoin) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: actionBusy ? null : onRejoin,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Rejoin Queue'),
                  ),
                ],
                if (ticket.canCancel) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: actionBusy ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.errorSurface,
                      foregroundColor: AppColors.onErrorContainer,
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Cancel Ticket'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PastTicketStub extends StatelessWidget {
  const _PastTicketStub({required this.ticket});

  final PatientTicket ticket;

  @override
  Widget build(BuildContext context) {
    final isCompleted = ticket.status == 'COMPLETED';
    final friendlyDate = DateFormatters.friendlyIsoDate(ticket.sessionDate);
    return SoftCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 78,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.primarySurface
                    : AppColors.surfaceVariant,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'TOKEN',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ticket.tokenNumber,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 1,
              child: CustomPaint(
                painter: _VerticalDashedLinePainter(color: AppColors.border),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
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
                            '${ticket.departmentName} • $friendlyDate',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopStat extends StatelessWidget {
  const _TopStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.accentLight : Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.primarySurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketField extends StatelessWidget {
  const _TicketField({
    required this.label,
    required this.value,
    this.subValue,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? subValue;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        if (subValue != null && subValue!.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            subValue!,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _TicketTopClipper extends CustomClipper<Path> {
  const _TicketTopClipper({
    required this.cornerRadius,
    required this.notchRadius,
  });

  final double cornerRadius;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final r = cornerRadius;
    final n = notchRadius;
    return Path()
      ..moveTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..lineTo(size.width - r, 0)
      ..arcToPoint(Offset(size.width, r), radius: Radius.circular(r))
      ..lineTo(size.width, size.height - n)
      ..arcToPoint(
        Offset(size.width - n, size.height),
        radius: Radius.circular(n),
        clockwise: false,
      )
      ..lineTo(n, size.height)
      ..arcToPoint(
        Offset(0, size.height - n),
        radius: Radius.circular(n),
        clockwise: false,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _TicketTopClipper oldClipper) =>
      oldClipper.cornerRadius != cornerRadius ||
      oldClipper.notchRadius != notchRadius;
}

class _TicketBottomClipper extends CustomClipper<Path> {
  const _TicketBottomClipper({
    required this.cornerRadius,
    required this.notchRadius,
  });

  final double cornerRadius;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final r = cornerRadius;
    final n = notchRadius;
    return Path()
      ..moveTo(n, 0)
      ..lineTo(size.width - n, 0)
      ..arcToPoint(
        Offset(size.width, n),
        radius: Radius.circular(n),
        clockwise: false,
      )
      ..lineTo(size.width, size.height - r)
      ..arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
      )
      ..lineTo(r, size.height)
      ..arcToPoint(
        Offset(0, size.height - r),
        radius: Radius.circular(r),
      )
      ..lineTo(0, n)
      ..arcToPoint(
        Offset(n, 0),
        radius: Radius.circular(n),
        clockwise: false,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _TicketBottomClipper oldClipper) =>
      oldClipper.cornerRadius != cornerRadius ||
      oldClipper.notchRadius != notchRadius;
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.color,
    this.dashWidth = 6,
    this.dashSpace = 4,
  });

  final Color color;
  final double dashWidth;
  final double dashSpace;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    double x = 0;
    final y = size.height / 2;
    while (x < size.width) {
      final end = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}

class _VerticalDashedLinePainter extends CustomPainter {
  const _VerticalDashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    double y = 6;
    while (y < size.height - 6) {
      final end = (y + 4).clamp(0.0, size.height - 6);
      canvas.drawLine(Offset(0, y), Offset(0, end), paint);
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalDashedLinePainter oldDelegate) => false;
}
