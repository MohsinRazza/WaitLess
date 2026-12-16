import 'package:flutter/material.dart';

import '../../features/booking/data/models/appointment_models.dart';
import '../../features/booking/presentation/screens/my_appointments_screen.dart';
import '../../features/home/presentation/screens/patient_home_screen.dart';
import '../../features/profile/presentation/screens/patient_account_screen.dart';
import '../../features/queue/presentation/screens/my_ticket_screen.dart';
import '../state/waitless_state.dart';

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
    if (booked.status == 'WAITING') {
      // Same-day booking auto-checked-in -> show live ticket right away
      _openMyTicketAndRefresh();
    } else {
      setState(() => _index = 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      PatientHomeScreen(
        state: widget.state,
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
      ),
      PatientAccountScreen(state: widget.state),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 1) _bookingsRefreshSignal.value++;
          if (i == 2) _ticketRefreshSignal.value++;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital_rounded),
            label: 'Doctors',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'My Ticket',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
