import 'package:flutter/material.dart';

import '../../core/widgets/under_development_screen.dart';
import '../../features/home/presentation/screens/patient_home_screen.dart';
import '../../features/profile/presentation/screens/patient_account_screen.dart';
import '../state/waitless_state.dart';

class PatientShell extends StatefulWidget {
  const PatientShell({super.key, required this.state});

  final WaitLessState state;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      PatientHomeScreen(state: widget.state),
      const UnderDevelopmentScreen(
        title: 'My Ticket',
        badgeLabel: 'UNDER DEVELOPMENT',
        icon: Icons.confirmation_number_outlined,
        heading: 'My Queue Ticket',
        message:
            'Your active queue ticket, live position, and waiting time will appear here once queue booking is ready.',
      ),
      PatientAccountScreen(state: widget.state),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital_rounded),
            label: 'Doctors',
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
