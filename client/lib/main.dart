import 'package:flutter/material.dart';
import 'screens/appointments_screen.dart';
import 'screens/billing_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/doctors_screen.dart';
import 'screens/emr_screen.dart';
import 'screens/laboratory_screen.dart';
import 'screens/login_screen.dart';
import 'screens/patients_screen.dart';
import 'screens/pharmacy_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/staff_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const SltCareApp());
}

class SltCareApp extends StatefulWidget {
  const SltCareApp({super.key});

  @override
  State<SltCareApp> createState() => _SltCareAppState();
}

class _SltCareAppState extends State<SltCareApp> {
  final AppState _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  Widget _resolveActiveScreen() {
    if (!_state.isAuthenticated) {
      return LoginScreen(state: _state);
    }

    switch (_state.activeRoute) {
      case AppRoute.dashboard:
        return DashboardScreen(state: _state);
      case AppRoute.patients:
        return PatientsScreen(state: _state);
      case AppRoute.doctors:
        return DoctorsScreen(state: _state);
      case AppRoute.appointments:
        return AppointmentsScreen(state: _state);
      case AppRoute.emr:
        return EmrScreen(state: _state);
      case AppRoute.laboratory:
        return LaboratoryScreen(state: _state);
      case AppRoute.pharmacy:
        return PharmacyScreen(state: _state);
      case AppRoute.billing:
        return BillingScreen(state: _state);
      case AppRoute.staff:
        return StaffScreen(state: _state);
      case AppRoute.reports:
        return ReportsScreen(state: _state);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'SLTCARE - Hospital Management System',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),
          home: _resolveActiveScreen(),
        );
      },
    );
  }
}
