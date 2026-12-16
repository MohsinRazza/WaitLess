import 'package:flutter/material.dart';

import '../../features/booking/data/models/appointment_models.dart';
import '../../features/booking/presentation/screens/my_appointments_screen.dart';
import '../../features/home/presentation/screens/patient_home_screen.dart';
import '../../features/profile/presentation/screens/patient_account_screen.dart';
import '../../features/queue/data/models/queue_models.dart';
import '../../features/queue/presentation/screens/my_ticket_screen.dart';
import '../state/waitless_state.dart';
import '../theme/app_colors.dart';

class PatientShell extends StatefulWidget {
  const PatientShell({super.key, required this.state});

  final WaitLessState state;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int _index = 0;
  final _ticketRefreshSignal = ValueNotifier<int>(0);
  final _bookingsRefreshSignal = ValueNotifier<int>(0);
  List<PatientTicket> _activeTickets = const [];

  @override
  void dispose() {
    _ticketRefreshSignal.dispose();
    _bookingsRefreshSignal.dispose();
    super.dispose();
  }

  void _openMyTicketAndRefresh() {
    setState(() => _index = 2);
    _ticketRefreshSignal.value++;
  }

  void _onAppointmentBooked(AppointmentItem booked) {
    _bookingsRefreshSignal.value++;
    _ticketRefreshSignal.value++;
    if (booked.status == 'WAITING') {
      _openMyTicketAndRefresh();
    } else {
      setState(() => _index = 1);
    }
  }

  PatientTicket? get _primaryActiveTicket {
    if (_activeTickets.isEmpty) return null;
    for (final t in _activeTickets) {
      if (t.status == 'CALLED' || t.status == 'IN_SERVICE') return t;
    }
    for (final t in _activeTickets) {
      if (t.status == 'WAITING' || t.status == 'SKIPPED') return t;
    }
    return _activeTickets.first;
  }

  @override
  Widget build(BuildContext context) {
    final primaryTicket = _primaryActiveTicket;
    final hasActiveTicket = primaryTicket != null;
    final isCalled = primaryTicket?.status == 'CALLED';

    final pages = [
      PatientHomeScreen(
        state: widget.state,
        activeTicket: primaryTicket,
        onOpenMyTicket: _openMyTicketAndRefresh,
        onTicketIssued: _openMyTicketAndRefresh,
        onAppointmentBooked: _onAppointmentBooked,
      ),
      MyAppointmentsScreen(
        state: widget.state,
        refreshSignal: _bookingsRefreshSignal,
        onFindDoctor: () => setState(() => _index = 0),
        onCheckedIn: _openMyTicketAndRefresh,
      ),
      MyTicketScreen(
        state: widget.state,
        refreshSignal: _ticketRefreshSignal,
        onFindDoctor: () => setState(() => _index = 0),
        onActiveTicketsChanged: (list) {
          if (mounted) setState(() => _activeTickets = list);
        },
      ),
      PatientAccountScreen(state: widget.state),
    ];

    Widget ticketIcon(IconData icon) {
      if (!hasActiveTicket) return Icon(icon);
      return Badge(
        backgroundColor: isCalled ? AppColors.accent : AppColors.primary,
        smallSize: 9,
        child: Icon(icon),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 1) _bookingsRefreshSignal.value++;
          if (i == 2) _ticketRefreshSignal.value++;
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital_rounded),
            label: 'Doctors',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: ticketIcon(Icons.confirmation_number_outlined),
            selectedIcon: ticketIcon(Icons.confirmation_number_rounded),
            label: 'My Ticket',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
