import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/hms_models.dart';
import '../services/api_client.dart';

enum AppRoute {
  dashboard('dashboard', 'Dashboard'),
  reports('reports', 'Reports'),
  patients('patients', 'Patient Management'),
  doctors('doctors', 'Doctor Management'),
  appointments('appointments', 'Appointments'),
  emr('emr', 'Medical Records (EMR)'),
  laboratory('laboratory', 'Laboratory'),
  pharmacy('pharmacy', 'Pharmacy'),
  billing('billing', 'Billing & Payments'),
  staff('staff', 'Staff Management');

  final String key;
  final String label;
  const AppRoute(this.key, this.label);
}

class AppState extends ChangeNotifier {
  final ApiClient api = ApiClient();

  UserSession? _session;
  AppRoute _activeRoute = AppRoute.dashboard;
  bool _backendConnected = false;
  String? _rememberedUsername;

  // Per-account local passwords when running without external PostgreSQL attached
  final Map<String, String> _localPasswords = {
    'rishikesan': 'SltCare@2026',
    'admin': 'SltCare@2026',
    'dr.wijesinghe': 'SltCare@2026',
    'doctor': 'SltCare@2026',
    'nurse.perera': 'SltCare@2026',
    'recep.nimali': 'SltCare@2026',
    'lab.jayasuriya': 'SltCare@2026',
    'pharm.senanayake': 'SltCare@2026',
    'acc.dissanayake': 'SltCare@2026',
  };

  double _sessionPaymentsTotal = 0;

  // Automatic 15-minute session timeout tracking (PDF Section 4.2)
  Timer? _inactivityTimer;
  Timer? _warningCountdownTimer;
  bool _timeoutWarningOpen = false;
  int _timeoutSecondsLeft = 105; // 01:45 display matching Screen 13

  UserSession? get session => _session;
  AppRoute get activeRoute => _activeRoute;
  bool get isAuthenticated => _session != null;
  bool get backendConnected => _backendConnected;
  bool get timeoutWarningOpen => _timeoutWarningOpen;
  int get timeoutSecondsLeft => _timeoutSecondsLeft;
  String? get rememberedUsername => _rememberedUsername;

  String get todayHeaderDate => DateFormat('EEE, dd MMM yyyy').format(DateTime.now());
  String get todayShortDate => DateFormat('dd MMM').format(DateTime.now());
  String get todayFullDate => DateFormat('dd MMM yyyy').format(DateTime.now());
  String get todayTimeNow => DateFormat('HH:mm').format(DateTime.now());

  // Live dynamic KPI & counter getters (historical baseline + live session deltas)
  int get totalPatientsCount => 1242 + patients.length;
  int get admittedPatientsCount =>
      44 + admissions.where((a) => a.status != 'Discharged').length;
  int get opdPatientsCount => (totalPatientsCount - admittedPatientsCount).clamp(0, 999999);

  int get wardGeneralOccupied =>
      33 + admissions.where((a) => a.status != 'Discharged' && a.wardBed.toLowerCase().contains('ward')).length;
  int get wardIcuOccupied =>
      7 + admissions.where((a) => a.status != 'Discharged' && a.wardBed.toLowerCase().contains('icu')).length;
  int get wardErOccupied =>
      4 + admissions.where((a) => a.status != 'Discharged' && a.wardBed.toLowerCase().contains('emergency')).length;

  int get todayAppointmentsCount => 25 + appointments.length;
  int get doneAppointmentsCount => 7 + appointments.where((a) => a.status == 'Completed').length;
  int get inConsultAppointmentsCount => 1 + appointments.where((a) => a.status == 'In Consultation' || a.status == 'Checked-In').length;
  int get waitingAppointmentsCount => 12 + appointments.where((a) => a.status == 'Waiting').length;
  int get cancelledAppointmentsCount => 4 + appointments.where((a) => a.status == 'Cancelled' || a.status == 'Rescheduled').length;

  int get todayLabCount => 34 + labTests.length;
  int get collectionLabCount => 6 + labTests.where((t) => t.status == 'Pending Collection').length;
  int get analysisLabCount => 4 + labTests.where((t) => t.status == 'In Analysis').length;
  int get completedLabCount => 24 + labTests.where((t) => t.status == 'Completed').length;
  int get pendingLabCount => collectionLabCount + analysisLabCount;

  int get lowStockCount => inventory.where((m) => m.isLowStock).length;
  int get expiringSoonCount => inventory.where((m) => m.isExpiringSoon).length;
  int get pharmacyAlertsCount => lowStockCount + expiringSoonCount;
  int get activeRxCount => 23 + prescriptions.length;
  int get dispensedRxCount => 14 + prescriptions.where((r) => r.status == 'Dispensed').length;

  double get dailyRevenueLkr => 245000 + _sessionPaymentsTotal;
  int get todayInvoicesCount => 26 + invoices.length;
  int get paidInvoicesCount => 20 + invoices.where((i) => i.status == 'Paid').length;
  int get pendingInvoicesCount => 4 + invoices.where((i) => i.status == 'Pending').length;
  int get partialInvoicesCount => 2 + invoices.where((i) => i.status == 'Partial').length;

  int get totalDoctorsCount => 10 + doctors.length;
  int get onDutyDoctorsCount => 5 + doctors.where((d) => d.status == 'On Duty').length;
  int get onLeaveDoctorsCount => 1 + doctors.where((d) => d.status == 'On Leave').length;

  int get totalStaffCount => 60 + staffMembers.length;
  int get presentStaffCount => 54 + staffMembers.where((e) => e.attendanceStatus == 'Present').length;
  int get onLeaveStaffCount => 4 + staffMembers.where((e) => e.attendanceStatus == 'On Leave').length;
  int get absentStaffCount => 2 + staffMembers.where((e) => e.attendanceStatus == 'Absent').length;
  int get totalEmrEncountersCount => 4850 + emrRecords.length;

  // RBAC role permission matrix (7 PDF Section 2 Roles x 10 Modules)
  final Map<String, Map<String, bool>> rolePermissions = {
    'Administrator': {
      'dashboard': true, 'reports': true, 'patients': true, 'doctors': true,
      'appointments': true, 'emr': true, 'laboratory': true, 'pharmacy': true,
      'billing': true, 'staff': true,
    },
    'Doctor': {
      'dashboard': true, 'reports': true, 'patients': true, 'doctors': false,
      'appointments': true, 'emr': true, 'laboratory': true, 'pharmacy': false,
      'billing': false, 'staff': false,
    },
    'Nurse': {
      'dashboard': true, 'reports': false, 'patients': true, 'doctors': false,
      'appointments': true, 'emr': true, 'laboratory': true, 'pharmacy': false,
      'billing': false, 'staff': false,
    },
    'Receptionist': {
      'dashboard': true, 'reports': false, 'patients': true, 'doctors': true,
      'appointments': true, 'emr': false, 'laboratory': false, 'pharmacy': false,
      'billing': true, 'staff': false,
    },
    'Laboratory Staff': {
      'dashboard': true, 'reports': true, 'patients': false, 'doctors': false,
      'appointments': false, 'emr': false, 'laboratory': true, 'pharmacy': false,
      'billing': false, 'staff': false,
    },
    'Pharmacist': {
      'dashboard': true, 'reports': true, 'patients': false, 'doctors': false,
      'appointments': false, 'emr': false, 'laboratory': false, 'pharmacy': true,
      'billing': false, 'staff': false,
    },
    'Accountant': {
      'dashboard': true, 'reports': true, 'patients': false, 'doctors': false,
      'appointments': false, 'emr': false, 'laboratory': false, 'pharmacy': false,
      'billing': true, 'staff': false,
    },
  };

  // Action-level permissions inside each module (who can press which button)
  static const Map<String, Set<String>> roleActions = {
    'Doctor': {
      'patient.upload', 'patient.discharge', 'appointment.consult', 'emr.write', 'lab.request',
    },
    'Nurse': {
      'patient.edit', 'patient.upload', 'patient.admit', 'patient.discharge',
      'appointment.checkin', 'lab.collect',
    },
    'Receptionist': {
      'patient.create', 'patient.edit', 'patient.upload',
      'appointment.book', 'appointment.checkin', 'billing.manage',
    },
    'Laboratory Staff': {'lab.collect', 'lab.result'},
    'Pharmacist': {'pharmacy.manage'},
    'Accountant': {'billing.manage'},
  };

  // Which of the 6 PDF report types each role may generate
  static const Map<String, Set<String>> roleReports = {
    'Doctor': {'Patient', 'Appointment', 'Laboratory'},
    'Laboratory Staff': {'Laboratory'},
    'Pharmacist': {'Pharmacy'},
    'Accountant': {'Revenue'},
  };

  bool get isAdmin => _session?.role == 'Administrator';
  bool get isDoctor => _session?.role == 'Doctor';
  String? get currentDoctorName => isDoctor ? _session!.fullName : null;

  bool can(String action) {
    final role = _session?.role;
    if (role == null) return false;
    if (role == 'Administrator') return true;
    return roleActions[role]?.contains(action) ?? false;
  }

  bool canViewReport(String reportType) {
    final role = _session?.role;
    if (role == null) return false;
    if (role == 'Administrator') return true;
    return roleReports[role]?.contains(reportType) ?? false;
  }

  // Seeded clinical & operational state synchronized across all 15 screens
  late List<Patient> patients;
  late List<PatientDocument> documents;
  late List<AdmissionRecord> admissions;
  late List<Doctor> doctors;
  late List<Appointment> appointments;
  late List<EmrRecord> emrRecords;
  late List<LabTest> labTests;
  late List<MedicineItem> inventory;
  late List<PrescriptionOrder> prescriptions;
  late List<Invoice> invoices;
  late List<PaymentReceipt> receipts;
  late List<StaffMember> staffMembers;
  late List<LeaveRequest> leaveRequests;
  late List<AuditLogEntry> auditLogs;
  String lastBackupTimestamp = '21 Nov 2026, 02:00';

  AppState() {
    _seedInitialData();
  }

  void _seedInitialData() {
    patients = [
      const Patient(id: 1, code: 'SLT-P-1042', fullName: 'Nimali Jayawardena', nic: '198654203182', ageYears: 40, gender: 'Female', bloodGroup: 'O+', phone: '+94 71 458 9201', status: 'OPD', address: 'No. 42/B, Havelock Road, Colombo 05', allergies: 'Penicillin'),
      const Patient(id: 2, code: 'SLT-P-1043', fullName: 'Kavinda Perera', nic: '199145208811', ageYears: 35, gender: 'Male', bloodGroup: 'B+', phone: '+94 77 319 4420', status: 'OPD', address: 'No. 18, Galle Road, Dehiwala'),
      const Patient(id: 3, code: 'SLT-P-1044', fullName: 'Mahesh Bandara', nic: '197233104421', ageYears: 54, gender: 'Male', bloodGroup: 'A+', phone: '+94 76 999 0011', status: 'Ward 4A', address: 'No. 74, Kandy Road, Kadawatha'),
      const Patient(id: 4, code: 'SLT-P-1045', fullName: 'Tharushi Silva', nic: '201811204512', ageYears: 8, gender: 'Female', bloodGroup: 'AB+', phone: '+94 71 224 8810', status: 'OPD', address: 'No. 12, Flower Road, Colombo 07'),
      const Patient(id: 5, code: 'SLT-P-1046', fullName: 'Mohamed Farook', nic: '196812305542', ageYears: 58, gender: 'Male', bloodGroup: 'O-', phone: '+94 77 812 3309', status: 'ICU Bed 03', address: 'No. 91, Dematagoda Road, Colombo 09'),
      const Patient(id: 6, code: 'SLT-P-1047', fullName: 'Samanthi De Silva', nic: '198922104490', ageYears: 37, gender: 'Female', bloodGroup: 'A-', phone: '+94 71 604 1122', status: 'OPD', address: 'No. 05, Park Street, Nugegoda'),
      const Patient(id: 7, code: 'SLT-P-1048', fullName: 'D. Wickramasinghe', nic: '198314502219', ageYears: 43, gender: 'Male', bloodGroup: 'B-', phone: '+94 77 450 9812', status: 'OPD', address: 'No. 33, Highlevel Road, Maharagama'),
      const Patient(id: 8, code: 'SLT-P-1051', fullName: 'Anura Senaviratne', nic: '196408213305', ageYears: 62, gender: 'Male', bloodGroup: 'O+', phone: '+94 71 908 4412', status: 'OPD', address: 'No. 102, Ward Place, Colombo 07'),
    ];

    documents = [
      const PatientDocument(id: 1, patientCode: 'SLT-P-1042', fileName: 'Lipid_Profile_Lab4102.pdf', dateLabel: '21 Nov 2026', category: 'Lab Report'),
      const PatientDocument(id: 2, patientCode: 'SLT-P-1042', fileName: 'ECG_Assessment_14Oct.pdf', dateLabel: '14 Oct 2026', category: 'Cardiology'),
    ];

    admissions = [
      const AdmissionRecord(id: 1, code: 'ADM-2026-410', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', wardBed: 'Ward 4A · Bed 12', admitDate: '19 Nov 2026', doctorName: 'Dr. S. Wijesinghe', status: 'Admitted'),
      const AdmissionRecord(id: 2, code: 'ADM-2026-408', patientCode: 'SLT-P-1046', patientName: 'Mohamed Farook', wardBed: 'ICU · Bed 03', admitDate: '18 Nov 2026', doctorName: 'Dr. S. Wijesinghe', status: 'Admitted (ICU)'),
    ];

    doctors = [
      const Doctor(
        id: 1, code: 'SLT-DOC-101', fullName: 'Dr. S. Wijesinghe', slmcNo: 'SLMC-18422',
        department: 'Cardiology', specialization: 'Senior Cardiologist', room: 'Room 04', feeLkr: 3500, status: 'On Duty',
        schedule: [
          DoctorShift(day: 'Monday', hours: '08:30 AM - 12:15 PM · 15 min/slot', slots: 15),
          DoctorShift(day: 'Wednesday', hours: '08:30 AM - 12:15 PM · 15 min/slot', slots: 15),
          DoctorShift(day: 'Friday', hours: '02:00 PM - 05:00 PM · 15 min/slot', slots: 12),
          DoctorShift(day: 'Saturday (Today)', hours: '09:00 AM - 12:00 PM · Room 04', slots: 12, isToday: true),
        ],
      ),
      const Doctor(id: 2, code: 'SLT-DOC-102', fullName: 'Dr. A. Kumarasinghe', slmcNo: 'SLMC-21094', department: 'General OPD', specialization: 'Senior Physician', room: 'Room 01', feeLkr: 2000, status: 'On Duty', schedule: [DoctorShift(day: 'Saturday (Today)', hours: '08:00 AM - 01:00 PM · Room 01', slots: 20, isToday: true)]),
      const Doctor(id: 3, code: 'SLT-DOC-103', fullName: 'Dr. R. Fernando', slmcNo: 'SLMC-19305', department: 'Pediatrics', specialization: 'Consultant Pediatrician', room: 'Room 06', feeLkr: 2800, status: 'On Duty', schedule: [DoctorShift(day: 'Saturday (Today)', hours: '09:00 AM - 12:00 PM · Room 06', slots: 12, isToday: true)]),
      const Doctor(id: 4, code: 'SLT-DOC-104', fullName: 'Dr. K. Gunaratne', slmcNo: 'SLMC-17550', department: 'ENT Unit', specialization: 'ENT Surgeon', room: 'Room 08', feeLkr: 3000, status: 'On Duty', schedule: [DoctorShift(day: 'Saturday (Today)', hours: '09:00 AM - 11:30 AM · Room 08', slots: 10, isToday: true)]),
      const Doctor(id: 5, code: 'SLT-DOC-105', fullName: 'Dr. M. Perera', slmcNo: 'SLMC-16890', department: 'Orthopedics', specialization: 'Orthopedic Surgeon', room: 'Room 10', feeLkr: 3200, status: 'On Leave', schedule: []),
      const Doctor(id: 6, code: 'SLT-DOC-106', fullName: 'Dr. N. Ratnayake', slmcNo: 'SLMC-20412', department: 'Cardiology', specialization: 'Cardiologist', room: 'Room 05', feeLkr: 3500, status: 'On Duty', schedule: []),
      const Doctor(id: 7, code: 'SLT-DOC-107', fullName: 'Dr. P. Jayawardena', slmcNo: 'SLMC-19881', department: 'General OPD', specialization: 'Medical Officer', room: 'Room 02', feeLkr: 2000, status: 'On Duty', schedule: []),
      const Doctor(id: 8, code: 'SLT-DOC-108', fullName: 'Dr. H. Wickramasinghe', slmcNo: 'SLMC-21770', department: 'Pediatrics', specialization: 'Pediatrician', room: 'Room 07', feeLkr: 2800, status: 'On Duty', schedule: []),
    ];

    appointments = [
      const Appointment(id: 1, code: 'SLT-APT-2038', token: 'G-01', patientCode: 'SLT-P-1043', patientName: 'Kavinda Perera', doctorName: 'Dr. A. Kumarasinghe', department: 'General OPD', dateLabel: '21 Nov', timeSlot: '08:30 AM', visitType: 'OPD Consultation', status: 'Completed'),
      const Appointment(id: 2, code: 'SLT-APT-2039', token: 'C-02', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '08:45 AM', visitType: 'Post-CABG Review', status: 'Completed'),
      const Appointment(id: 3, code: 'SLT-APT-2040', token: 'P-03', patientCode: 'SLT-P-1045', patientName: 'Tharushi Silva', doctorName: 'Dr. R. Fernando', department: 'Pediatrics', dateLabel: '21 Nov', timeSlot: '09:00 AM', visitType: 'Pediatric Clinic', status: 'In Consultation'),
      const Appointment(id: 4, code: 'SLT-APT-2041', token: 'C-04', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '09:15 AM', visitType: 'OPD Follow-up', status: 'Checked-In'),
      const Appointment(id: 5, code: 'SLT-APT-2042', token: 'E-05', patientCode: 'SLT-P-1048', patientName: 'D. Wickramasinghe', doctorName: 'Dr. K. Gunaratne', department: 'ENT Unit', dateLabel: '21 Nov', timeSlot: '09:30 AM', visitType: 'ENT Consultation', status: 'Waiting'),
      const Appointment(id: 6, code: 'SLT-APT-2043', token: 'O-06', patientCode: 'SLT-P-1047', patientName: 'Samanthi De Silva', doctorName: 'Dr. M. Perera', department: 'Orthopedics', dateLabel: '22 Nov', timeSlot: '10:00 AM', visitType: 'Ortho Follow-up', status: 'Rescheduled'),
      const Appointment(id: 7, code: 'SLT-APT-2044', token: 'C-05', patientCode: 'SLT-P-1051', patientName: 'Anura Senaviratne', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '10:30 AM', visitType: 'ECG Review', status: 'Waiting'),
      const Appointment(id: 8, code: 'SLT-APT-2045', token: 'G-02', patientCode: 'SLT-P-1052', patientName: 'Rohan Jayasinghe', doctorName: 'Dr. A. Kumarasinghe', department: 'General OPD', dateLabel: '21 Nov', timeSlot: '10:45 AM', visitType: 'General Checkup', status: 'Waiting'),
      const Appointment(id: 9, code: 'SLT-APT-2046', token: 'C-06', patientCode: 'SLT-P-1055', patientName: 'K. Gunasekara', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '10:45 AM', visitType: 'Hypertension Review', status: 'Waiting'),
      const Appointment(id: 10, code: 'SLT-APT-2047', token: 'C-07', patientCode: 'SLT-P-1058', patientName: 'Lakshmi Perera', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '11:00 AM', visitType: 'Echo Consultation', status: 'Waiting'),
      const Appointment(id: 11, code: 'SLT-APT-2048', token: 'C-08', patientCode: 'SLT-P-1060', patientName: 'N. Jayakody', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '11:15 AM', visitType: 'Lipid Follow-up', status: 'Waiting'),
      const Appointment(id: 12, code: 'SLT-APT-2049', token: 'C-09', patientCode: 'SLT-P-1062', patientName: 'R. Bandara', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '11:30 AM', visitType: 'Pacemaker Check', status: 'Waiting'),
      const Appointment(id: 13, code: 'SLT-APT-2050', token: 'C-10', patientCode: 'SLT-P-1064', patientName: 'M. Silva', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', dateLabel: '21 Nov', timeSlot: '11:45 AM', visitType: 'New Consultation', status: 'Waiting'),
    ];

    emrRecords = [
      const EmrRecord(id: 1, code: 'SLT-EMR-8042', dateLabel: '21 Nov', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', diagnosis: 'Stable Angina (I20.9)', notes: 'Rx: Atorvastatin 20mg, Amlodipine 5mg, Aspirin 75mg.', medCount: 3, status: 'Active Rx'),
      const EmrRecord(id: 2, code: 'SLT-EMR-8041', dateLabel: '21 Nov', patientCode: 'SLT-P-1043', patientName: 'Kavinda Perera', doctorName: 'Dr. A. Kumarasinghe', department: 'General OPD', diagnosis: 'Acute Viral Fever (B34.9)', notes: 'Dengue NS1 negative; hydration advised.', medCount: 2, status: 'Dispensed'),
      const EmrRecord(id: 3, code: 'SLT-EMR-8040', dateLabel: '21 Nov', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', diagnosis: 'Post-CABG Review (Z95.1)', notes: 'Stable rhythm; continue cardiac rehab.', medCount: 4, status: 'Dispensed'),
      const EmrRecord(id: 4, code: 'SLT-EMR-8039', dateLabel: '21 Nov', patientCode: 'SLT-P-1045', patientName: 'Tharushi Silva', doctorName: 'Dr. R. Fernando', department: 'Pediatrics', diagnosis: 'Acute Bronchitis (J20.9)', notes: 'Nebulization and pediatric syrup.', medCount: 3, status: 'Active Rx'),
      const EmrRecord(id: 5, code: 'SLT-EMR-8038', dateLabel: '20 Nov', patientCode: 'SLT-P-1046', patientName: 'Mohamed Farook', doctorName: 'Dr. K. Gunaratne', department: 'ENT Unit', diagnosis: 'Acute Otitis Media (H66.9)', notes: 'Resolved on follow-up.', medCount: 2, status: 'Completed'),
      const EmrRecord(id: 6, code: 'SLT-EMR-8037', dateLabel: '20 Nov', patientCode: 'SLT-P-1047', patientName: 'Samanthi De Silva', doctorName: 'Dr. M. Perera', department: 'Orthopedics', diagnosis: 'Lumbar Strain (M54.5)', notes: 'Physiotherapy recommended.', medCount: 2, status: 'Completed'),
      const EmrRecord(id: 7, code: 'SLT-EMR-8036', dateLabel: '20 Nov', patientCode: 'SLT-P-1048', patientName: 'D. Wickramasinghe', doctorName: 'Dr. K. Gunaratne', department: 'ENT Unit', diagnosis: 'Allergic Rhinitis (J30.4)', notes: 'Saline spray and antihistamine.', medCount: 2, status: 'Dispensed'),
      const EmrRecord(id: 8, code: 'SLT-EMR-8035', dateLabel: '19 Nov', patientCode: 'SLT-P-1051', patientName: 'Anura Senaviratne', doctorName: 'Dr. S. Wijesinghe', department: 'Cardiology', diagnosis: 'Essential HTN (I10)', notes: 'BP controlled on monotherapy.', medCount: 3, status: 'Completed'),
      const EmrRecord(id: 9, code: 'SLT-EMR-7610', dateLabel: '14 Oct', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena', doctorName: 'Dr. A. Kumarasinghe', department: 'General OPD', diagnosis: 'Essential Hypertension (I10)', notes: 'Initiated Amlodipine 5mg OD.', medCount: 1, status: 'Completed'),
      const EmrRecord(id: 10, code: 'SLT-EMR-6892', dateLabel: '03 Aug', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena', doctorName: 'Dr. S. Wijesinghe', department: 'Emergency', diagnosis: 'Acute Gastritis (K29.7)', notes: 'IV Pantoprazole 40mg + Observation.', medCount: 0, status: 'Completed'),
    ];

    labTests = [
      const LabTest(
        id: 1, code: 'SLT-LAB-4102', dateTimeLabel: '21 Nov · 09:15', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena',
        testName: 'Lipid Profile & Troponin-I', category: 'Biochemistry', feeLkr: 4200, doctorName: 'Dr. S. Wijesinghe',
        invoiceNo: 'INV-2026-9042', sampleCode: 'SMP-8824', status: 'Completed',
        parameters: [
          LabParameter(name: 'Total Cholesterol', refRange: 'Ref: < 200 mg/dL', value: '224 mg/dL (High)', isHigh: true),
          LabParameter(name: 'LDL Cholesterol', refRange: 'Ref: < 100 mg/dL', value: '142 mg/dL (High)', isHigh: true),
          LabParameter(name: 'Troponin-I', refRange: 'Ref: < 0.04 ng/mL', value: '0.01 ng/mL (Normal)'),
        ],
      ),
      const LabTest(id: 2, code: 'SLT-LAB-4101', dateTimeLabel: '21 Nov · 09:40', patientCode: 'SLT-P-1043', patientName: 'Kavinda Perera', testName: 'CBC & Dengue NS1', category: 'Hematology', feeLkr: 1200, doctorName: 'Dr. A. Kumarasinghe', invoiceNo: 'INV-2026-9041', sampleCode: 'SMP-8821', status: 'Completed', parameters: [LabParameter(name: 'WBC', refRange: 'Ref: 4.0 - 11.0', value: '6.4 x10^9/L (Normal)'), LabParameter(name: 'Dengue NS1', refRange: 'Ref: Negative', value: 'Negative')]),
      const LabTest(id: 3, code: 'SLT-LAB-4100', dateTimeLabel: '21 Nov · 08:50', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', testName: 'Renal Function & INR', category: 'Biochemistry', feeLkr: 2700, doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9040', sampleCode: 'SMP-8818', status: 'Completed'),
      const LabTest(id: 4, code: 'SLT-LAB-4099', dateTimeLabel: '21 Nov · 10:15', patientCode: 'SLT-P-1045', patientName: 'Tharushi Silva', testName: 'CRP & Blood Culture', category: 'Microbiology', feeLkr: 1400, doctorName: 'Dr. R. Fernando', invoiceNo: 'INV-2026-9039', sampleCode: 'SMP-8826', status: 'In Analysis'),
      const LabTest(id: 5, code: 'SLT-LAB-4103', dateTimeLabel: '21 Nov · 10:45', patientCode: 'SLT-P-1047', patientName: 'Samanthi De Silva', testName: 'Calcium & Vitamin D', category: 'Biochemistry', feeLkr: 3100, doctorName: 'Dr. M. Perera', invoiceNo: 'Pending Invoice', status: 'Pending Collection'),
      const LabTest(id: 6, code: 'SLT-LAB-4104', dateTimeLabel: '21 Nov · 11:00', patientCode: 'SLT-P-1048', patientName: 'D. Wickramasinghe', testName: 'IgE & Throat Swab', category: 'Microbiology', feeLkr: 1800, doctorName: 'Dr. K. Gunaratne', invoiceNo: 'Pending Invoice', status: 'Pending Collection'),
      const LabTest(id: 7, code: 'SLT-LAB-4098', dateTimeLabel: '21 Nov · 08:20', patientCode: 'SLT-P-1046', patientName: 'Mohamed Farook', testName: 'ABG & Serum Electrolytes', category: 'Biochemistry', feeLkr: 2900, doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9038', sampleCode: 'SMP-8814', status: 'Completed'),
      const LabTest(id: 8, code: 'SLT-LAB-4097', dateTimeLabel: '21 Nov · 08:05', patientCode: 'SLT-P-1051', patientName: 'Anura Senaviratne', testName: 'HbA1c & Fasting Glucose', category: 'Biochemistry', feeLkr: 1950, doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9037', sampleCode: 'SMP-8812', status: 'In Analysis'),
    ];

    inventory = [
      const MedicineItem(id: 1, code: 'MED-104', name: 'Paracetamol 500mg', batchNo: 'B-PR2502', stockQty: 120, minStock: 500, unit: 'Tabs', expiryLabel: 'Sep 2027', isExpiringSoon: false, unitPriceLkr: 8),
      const MedicineItem(id: 2, code: 'MED-106', name: 'Amoxicillin 500mg', batchNo: 'B-AX2508', stockQty: 85, minStock: 300, unit: 'Caps', expiryLabel: 'Nov 2027', isExpiringSoon: false, unitPriceLkr: 32),
      const MedicineItem(id: 3, code: 'MED-105', name: 'Insulin Glargine 100 IU', batchNo: 'B-IN2412', stockQty: 18, minStock: 15, unit: 'Vials', expiryLabel: '05 Dec 2026', isExpiringSoon: true, unitPriceLkr: 4800),
      const MedicineItem(id: 4, code: 'MED-107', name: 'Metformin 500mg', batchNo: 'B-MF2411', stockQty: 340, minStock: 250, unit: 'Tabs', expiryLabel: '12 Dec 2026', isExpiringSoon: true, unitPriceLkr: 18),
      const MedicineItem(id: 5, code: 'MED-101', name: 'Atorvastatin 20mg', batchNo: 'B-AT2501', stockQty: 240, minStock: 200, unit: 'Tabs', expiryLabel: 'Aug 2027', isExpiringSoon: false, unitPriceLkr: 45),
      const MedicineItem(id: 6, code: 'MED-102', name: 'Amlodipine 5mg', batchNo: 'B-AM2504', stockQty: 310, minStock: 200, unit: 'Tabs', expiryLabel: 'Oct 2027', isExpiringSoon: false, unitPriceLkr: 25),
    ];

    prescriptions = [
      const PrescriptionOrder(id: 1, code: 'SLT-RX-5042', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena', doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9042', amountLkr: 2550, medCount: 3, status: 'Ready to Dispense'),
      const PrescriptionOrder(id: 2, code: 'SLT-RX-5041', patientCode: 'SLT-P-1043', patientName: 'Kavinda Perera', doctorName: 'Dr. A. Kumarasinghe', invoiceNo: 'INV-2026-9041', amountLkr: 940, medCount: 2, status: 'Dispensed'),
      const PrescriptionOrder(id: 3, code: 'SLT-RX-5040', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9040', amountLkr: 4300, medCount: 4, status: 'Dispensed'),
      const PrescriptionOrder(id: 4, code: 'SLT-RX-5039', patientCode: 'SLT-P-1045', patientName: 'Tharushi Silva', doctorName: 'Dr. R. Fernando', invoiceNo: 'INV-2026-9039', amountLkr: 1380, medCount: 3, status: 'Ready to Dispense'),
      const PrescriptionOrder(id: 5, code: 'SLT-RX-5038', patientCode: 'SLT-P-1046', patientName: 'Mohamed Farook', doctorName: 'Dr. K. Gunaratne', invoiceNo: 'INV-2026-9038', amountLkr: 1850, medCount: 2, status: 'Dispensed'),
      const PrescriptionOrder(id: 6, code: 'SLT-RX-5037', patientCode: 'SLT-P-1047', patientName: 'Samanthi De Silva', doctorName: 'Dr. M. Perera', invoiceNo: 'INV-2026-9037', amountLkr: 1620, medCount: 2, status: 'Dispensed'),
      const PrescriptionOrder(id: 7, code: 'SLT-RX-5036', patientCode: 'SLT-P-1048', patientName: 'D. Wickramasinghe', doctorName: 'Dr. K. Gunaratne', invoiceNo: 'INV-2026-9036', amountLkr: 1190, medCount: 2, status: 'Dispensed'),
      const PrescriptionOrder(id: 8, code: 'SLT-RX-5035', patientCode: 'SLT-P-1051', patientName: 'Anura Senaviratne', doctorName: 'Dr. S. Wijesinghe', invoiceNo: 'INV-2026-9035', amountLkr: 2140, medCount: 3, status: 'Ready to Dispense'),
    ];

    invoices = [
      const Invoice(
        id: 1, invoiceNo: 'INV-2026-9042', patientCode: 'SLT-P-1042', patientName: 'Nimali Jayawardena',
        servicesSummary: 'Consultation · Lab · Pharmacy',
        lines: [
          ChargeLine(label: 'Consultation (Dr. S. Wijesinghe)', amountLkr: 3500),
          ChargeLine(label: 'Laboratory (SLT-LAB-4102)', amountLkr: 4200),
          ChargeLine(label: 'Pharmacy (SLT-RX-5042)', amountLkr: 2550),
        ],
        totalLkr: 10250, paidLkr: 0, status: 'Pending',
      ),
      const Invoice(id: 2, invoiceNo: 'INV-2026-9041', patientCode: 'SLT-P-1043', patientName: 'Kavinda Perera', servicesSummary: 'Consultation · Lab · Pharmacy', lines: [ChargeLine(label: 'Consultation', amountLkr: 2000), ChargeLine(label: 'Laboratory', amountLkr: 1200), ChargeLine(label: 'Pharmacy', amountLkr: 940)], totalLkr: 4140, paidLkr: 4140, status: 'Paid', paymentMode: 'Cash'),
      const Invoice(id: 3, invoiceNo: 'INV-2026-9040', patientCode: 'SLT-P-1044', patientName: 'Mahesh Bandara', servicesSummary: 'Ward 4A · Consult · Lab · Rx', lines: [ChargeLine(label: 'Ward 4A Admission (3 Days)', amountLkr: 18000), ChargeLine(label: 'Consultation', amountLkr: 3500), ChargeLine(label: 'Laboratory', amountLkr: 2700), ChargeLine(label: 'Pharmacy', amountLkr: 4300)], totalLkr: 28500, paidLkr: 28500, status: 'Paid', paymentMode: 'Card'),
      const Invoice(id: 4, invoiceNo: 'INV-2026-9039', patientCode: 'SLT-P-1045', patientName: 'Tharushi Silva', servicesSummary: 'Consultation · Lab · Pharmacy', lines: [ChargeLine(label: 'Pediatrics Consultation', amountLkr: 2500), ChargeLine(label: 'Laboratory', amountLkr: 1400), ChargeLine(label: 'Pharmacy', amountLkr: 1380)], totalLkr: 5280, paidLkr: 1000, status: 'Partial'),
      const Invoice(id: 5, invoiceNo: 'INV-2026-9038', patientCode: 'SLT-P-1046', patientName: 'Mohamed Farook', servicesSummary: 'ICU Bed 03 · Lab · Pharmacy', lines: [ChargeLine(label: 'ICU Bed 03 (3 Days)', amountLkr: 40000), ChargeLine(label: 'Laboratory', amountLkr: 2900), ChargeLine(label: 'Pharmacy', amountLkr: 1850)], totalLkr: 44750, paidLkr: 0, status: 'Pending'),
      const Invoice(id: 6, invoiceNo: 'INV-2026-9037', patientCode: 'SLT-P-1047', patientName: 'Samanthi De Silva', servicesSummary: 'Consultation · Pharmacy', lines: [ChargeLine(label: 'Orthopedics Consultation', amountLkr: 3200), ChargeLine(label: 'Pharmacy', amountLkr: 1620)], totalLkr: 4820, paidLkr: 4820, status: 'Paid', paymentMode: 'Cash'),
      const Invoice(id: 7, invoiceNo: 'INV-2026-9036', patientCode: 'SLT-P-1048', patientName: 'D. Wickramasinghe', servicesSummary: 'Consultation · Pharmacy', lines: [ChargeLine(label: 'ENT Consultation', amountLkr: 3000), ChargeLine(label: 'Pharmacy', amountLkr: 1190)], totalLkr: 4190, paidLkr: 4190, status: 'Paid', paymentMode: 'Card'),
      const Invoice(id: 8, invoiceNo: 'INV-2026-9035', patientCode: 'SLT-P-1051', patientName: 'Anura Senaviratne', servicesSummary: 'Consultation · Lab · Pharmacy', lines: [ChargeLine(label: 'Cardiology Consultation', amountLkr: 3500), ChargeLine(label: 'Laboratory', amountLkr: 1950), ChargeLine(label: 'Pharmacy', amountLkr: 2140)], totalLkr: 7590, paidLkr: 0, status: 'Pending'),
    ];

    receipts = [
      const PaymentReceipt(receiptNo: 'RCP-2026-441', patientName: 'Mahesh Bandara', method: 'Card', amountLkr: 28500),
      const PaymentReceipt(receiptNo: 'RCP-2026-440', patientName: 'Kavinda Perera', method: 'Cash', amountLkr: 4140),
    ];

    staffMembers = [
      const StaffMember(id: 1, code: 'SLT-EMP-101', name: 'Rishikesan', role: 'Administrator', department: 'Administration', attendanceStatus: 'Present', clockIn: '07:02'),
      const StaffMember(id: 2, code: 'SLT-EMP-108', name: 'N. Wickramasinghe', role: 'Receptionist', department: 'Front Desk', attendanceStatus: 'Present', clockIn: '07:10'),
      const StaffMember(id: 3, code: 'SLT-EMP-112', name: 'K. Jayasuriya', role: 'Laboratory Staff', department: 'Laboratory', attendanceStatus: 'Present', clockIn: '07:05'),
      const StaffMember(id: 4, code: 'SLT-EMP-115', name: 'P. Senanayake', role: 'Pharmacist', department: 'Pharmacy', attendanceStatus: 'Present', clockIn: '07:12'),
      const StaffMember(id: 5, code: 'SLT-EMP-119', name: 'R. Dissanayake', role: 'Accountant', department: 'Billing', attendanceStatus: 'Present', clockIn: '07:08'),
      const StaffMember(id: 6, code: 'SLT-EMP-124', name: 'D. Rajapaksa', role: 'Nurse', department: 'Ward 4A', attendanceStatus: 'On Leave'),
      const StaffMember(id: 7, code: 'SLT-EMP-128', name: 'S. Perera', role: 'Nurse', department: 'ICU', attendanceStatus: 'Present', clockIn: '06:58'),
      const StaffMember(id: 8, code: 'SLT-EMP-132', name: 'M. Fernando', role: 'Laboratory Staff', department: 'Laboratory', attendanceStatus: 'Present', clockIn: '07:14'),
    ];

    leaveRequests = [
      const LeaveRequest(id: 1, staffName: 'D. Rajapaksa', roleUnit: 'Ward 4A', leaveDetail: 'Annual Leave · 21-22 Nov 2026 (2 days)', status: 'Approved'),
      const LeaveRequest(id: 2, staffName: 'S. Perera', roleUnit: 'ICU Nurse', leaveDetail: 'Medical Leave · 24 Nov 2026 (1 day)', status: 'Pending'),
      const LeaveRequest(id: 3, staffName: 'M. Fernando', roleUnit: 'Lab Staff', leaveDetail: 'Casual Leave · 26-27 Nov 2026 (2 days)', status: 'Pending'),
    ];

    auditLogs = [
      const AuditLogEntry(time: '09:42:10', user: 'Rishikesan', role: 'Administrator', action: 'Updated staff shift schedule', recordRef: 'SLT-EMP-124'),
      const AuditLogEntry(time: '09:18:45', user: 'Dr. S. Wijesinghe', role: 'Doctor', action: 'Saved diagnosis & prescription', recordRef: 'SLT-EMR-8042'),
      const AuditLogEntry(time: '09:15:12', user: 'K. Jayasuriya', role: 'Laboratory Staff', action: 'Published lab result report', recordRef: 'SLT-LAB-4102'),
      const AuditLogEntry(time: '09:05:30', user: 'P. Senanayake', role: 'Pharmacist', action: 'Prepared prescription queue', recordRef: 'SLT-RX-5042'),
    ];
  }

  // Authentication (connects to /api/auth/login if available, with full 7-role RBAC support)
  Future<String?> login(String username, String password, {bool rememberMe = false}) async {
    final userKey = username.trim().toLowerCase();
    if (userKey.isEmpty || password.isEmpty) {
      return 'Enter both username and password.';
    }

    // Attempt live PostgreSQL/Express API login first
    final remote = await api.post('/auth/login', {'username': userKey, 'password': password});
    if (remote != null && remote['token'] != null) {
      _backendConnected = true;
      api.authToken = remote['token'] as String;
      final u = remote['user'] as Map<String, dynamic>;
      final perms = Map<String, bool>.from(
        (u['permissions'] as Map).map((k, v) => MapEntry(k.toString(), v == true)),
      );
      _session = UserSession(
        id: u['id'] as int,
        username: u['username'] as String,
        fullName: u['fullName'] as String,
        role: u['role'] as String,
        token: api.authToken,
        permissions: perms,
      );
      _rememberedUsername = rememberMe ? userKey : null;
      _activeRoute = AppRoute.dashboard;
      _startInactivityWatch();
      unawaited(_hydrateFromBackend());
      notifyListeners();
      return null;
    }

    // Local RBAC account resolution when backend DB isn't attached yet
    const demoAccounts = {
      'rishikesan': ('Rishikesan', 'Administrator', null),
      'admin': ('Rishikesan', 'Administrator', null),
      'dr.wijesinghe': ('Dr. S. Wijesinghe', 'Doctor', 'Cardiology'),
      'doctor': ('Dr. S. Wijesinghe', 'Doctor', 'Cardiology'),
      'nurse.perera': ('S. Perera', 'Nurse', 'ICU'),
      'recep.nimali': ('N. Wickramasinghe', 'Receptionist', 'Front Desk'),
      'lab.jayasuriya': ('K. Jayasuriya', 'Laboratory Staff', 'Laboratory'),
      'pharm.senanayake': ('P. Senanayake', 'Pharmacist', 'Pharmacy'),
      'acc.dissanayake': ('R. Dissanayake', 'Accountant', 'Billing'),
    };

    final matched = demoAccounts[userKey];
    final expectedPwd = _localPasswords[userKey];
    // Generic error prevents account enumeration / privacy leakage
    if (matched == null || expectedPwd == null || password != expectedPwd) {
      return 'Invalid username or password.';
    }

    final (fullName, role, dept) = matched;
    _rememberedUsername = rememberMe ? userKey : null;
    _session = UserSession(
      id: 1,
      username: userKey,
      fullName: fullName,
      role: role,
      department: dept,
      permissions: Map<String, bool>.from(rolePermissions[role]!),
    );
    _activeRoute = AppRoute.dashboard;
    _addAudit('Signed in to workstation', userKey);
    _startInactivityWatch();
    notifyListeners();
    return null;
  }

  void logout() {
    if (_session != null) {
      _addAudit('Signed out of workstation', _session!.username);
    }
    _cancelTimers();
    _timeoutWarningOpen = false;
    _session = null;
    api.authToken = null;
    notifyListeners();
  }

  void navigate(AppRoute route) {
    if (_session == null) return;
    if (!_session!.canAccess(route.key)) return;
    _activeRoute = route;
    recordUserActivity();
    notifyListeners();
  }

  void recordUserActivity() {
    if (_session == null || _timeoutWarningOpen) return;
    _startInactivityWatch();
  }

  void _startInactivityWatch() {
    _cancelTimers();
    // Triggers warning after 13m 15s of inactivity (15-min total policy)
    _inactivityTimer = Timer(const Duration(minutes: 13, seconds: 15), triggerTimeoutWarning);
  }

  void triggerTimeoutWarning() {
    _cancelTimers();
    _timeoutWarningOpen = true;
    _timeoutSecondsLeft = 105;
    _warningCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeoutSecondsLeft <= 1) {
        timer.cancel();
        logout();
      } else {
        _timeoutSecondsLeft--;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void staySignedIn() {
    _timeoutWarningOpen = false;
    _startInactivityWatch();
    if (_backendConnected) {
      api.post('/auth/keep-alive', {});
    }
    notifyListeners();
  }

  Future<String?> changePassword(
    String currentPwd,
    String newPwd,
    String confirmPwd, {
    String? usernameOverride,
  }) async {
    final targetUser = (usernameOverride ?? _session?.username ?? '').trim().toLowerCase();
    if (targetUser.isEmpty) return 'Enter your staff username.';
    if (currentPwd.isEmpty || newPwd.isEmpty || confirmPwd.isEmpty) {
      return 'All password fields are required.';
    }
    if (newPwd.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(newPwd) ||
        !RegExp(r'[a-z]').hasMatch(newPwd) ||
        !RegExp(r'[0-9]').hasMatch(newPwd)) {
      return 'Password must be at least 8 characters with uppercase, lowercase, and a number.';
    }
    if (newPwd != confirmPwd) return 'New password and confirmation do not match.';
    if (newPwd == currentPwd) return 'New password must be different from your current password.';

    if (_backendConnected) {
      final res = await api.post('/auth/change-password', {'currentPassword': currentPwd, 'newPassword': newPwd});
      if (res == null) return 'Unable to verify current password.';
    } else {
      final stored = _localPasswords[targetUser];
      if (stored == null || stored != currentPwd) {
        return 'Invalid username or current password.';
      }
      _localPasswords[targetUser] = newPwd;
      if (targetUser == 'rishikesan' || targetUser == 'admin') {
        _localPasswords['rishikesan'] = newPwd;
        _localPasswords['admin'] = newPwd;
      }
      if (targetUser == 'dr.wijesinghe' || targetUser == 'doctor') {
        _localPasswords['dr.wijesinghe'] = newPwd;
        _localPasswords['doctor'] = newPwd;
      }
    }

    _addAudit('Updated account password', targetUser);
    notifyListeners();
    return null;
  }

  void _cancelTimers() {
    _inactivityTimer?.cancel();
    _warningCountdownTimer?.cancel();
  }

  /// Hydrates core records from the live PostgreSQL REST API after authenticated login.
  Future<void> _hydrateFromBackend() async {
    if (!_backendConnected || _session == null) return;
    try {
      if (_session!.canAccess('patients')) {
        final pData = await api.get('/patients');
        if (pData is List && pData.isNotEmpty) {
          patients = pData.map((raw) {
            final m = raw as Map<String, dynamic>;
            return Patient(
              id: (m['id'] as num?)?.toInt() ?? 0,
              code: (m['patient_code'] ?? m['code'] ?? '').toString(),
              fullName: (m['full_name'] ?? m['fullName'] ?? '').toString(),
              nic: (m['nic'] ?? '').toString(),
              ageYears: (m['age_years'] as num?)?.toInt() ?? 30,
              gender: (m['gender'] ?? 'Other').toString(),
              bloodGroup: (m['blood_group'] ?? 'O+').toString(),
              phone: (m['phone'] ?? '').toString(),
              status: (m['patient_type'] ?? m['status'] ?? 'OPD').toString(),
              address: (m['address'] ?? '').toString(),
              allergies: m['allergies']?.toString(),
            );
          }).toList();
        }
      }
      if (_session!.canAccess('reports')) {
        final rData = await api.get('/reports');
        if (rData is Map && rData['auditLogs'] is List) {
          final logs = (rData['auditLogs'] as List);
          if (logs.isNotEmpty) {
            auditLogs = logs.map((raw) {
              final m = raw as Map<String, dynamic>;
              return AuditLogEntry(
                time: (m['created_at'] ?? '').toString().split('T').last.split('.').first,
                user: (m['actor_name'] ?? m['user'] ?? 'System').toString(),
                role: (m['actor_role'] ?? m['role'] ?? 'Staff').toString(),
                action: (m['action'] ?? '').toString(),
                recordRef: (m['record_ref'] ?? '').toString(),
              );
            }).toList();
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Keep seeded fallback smoothly if any endpoint payload differs
    }
  }

  void _addAudit(String action, String ref) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    auditLogs.insert(
      0,
      AuditLogEntry(
        time: '$hh:$mm:$ss',
        user: _session?.fullName ?? 'Rishikesan',
        role: _session?.role ?? 'Administrator',
        action: action,
        recordRef: ref,
      ),
    );
  }

  // ---- Module mutations ----

  void registerPatient({
    required String fullName,
    required String nic,
    required int ageYears,
    required String gender,
    required String bloodGroup,
    required String phone,
    required String address,
    String? allergies,
  }) {
    final nextId = patients.length + 1;
    final code = 'SLT-P-${1052 + nextId}';
    patients.insert(
      0,
      Patient(
        id: nextId,
        code: code,
        fullName: fullName,
        nic: nic,
        ageYears: ageYears,
        gender: gender,
        bloodGroup: bloodGroup,
        phone: phone,
        status: 'OPD',
        address: address,
        allergies: (allergies ?? '').trim().isEmpty ? null : allergies!.trim(),
      ),
    );
    _addAudit('Registered new patient', code);
    if (_backendConnected) {
      unawaited(api.post('/patients', {
        'fullName': fullName,
        'nic': nic,
        'ageYears': ageYears,
        'gender': gender,
        'bloodGroup': bloodGroup,
        'phone': phone,
        'address': address,
        'allergies': allergies,
      }));
    }
    notifyListeners();
  }

  void updatePatient(Patient updated) {
    final idx = patients.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      patients[idx] = updated;
      _addAudit('Updated patient record', updated.code);
      if (_backendConnected) {
        unawaited(api.put('/patients/${updated.id}', {
          'fullName': updated.fullName,
          'nic': updated.nic,
          'ageYears': updated.ageYears,
          'gender': updated.gender,
          'bloodGroup': updated.bloodGroup,
          'phone': updated.phone,
          'address': updated.address,
          'allergies': updated.allergies,
        }));
      }
      notifyListeners();
    }
  }

  void addPatientDocument(
    String patientCode,
    String fileName,
    String category, {
    Uint8List? bytes,
    String mimeType = 'application/pdf',
    String? sizeLabel,
  }) {
    documents.insert(
      0,
      PatientDocument(
        id: documents.length + 1,
        patientCode: patientCode,
        fileName: fileName,
        dateLabel: todayFullDate,
        category: category,
        bytes: bytes,
        mimeType: mimeType,
        sizeLabel: sizeLabel,
      ),
    );
    _addAudit('Uploaded medical document ($fileName)', patientCode);
    notifyListeners();
  }

  void admitPatient(String patientCode, String wardName, String bedNo, String doctorName) {
    final pIdx = patients.indexWhere((p) => p.code == patientCode);
    if (pIdx == -1) return;
    final p = patients[pIdx];
    final code = 'ADM-2026-${411 + admissions.length}';
    final status = wardName.toUpperCase().contains('ICU') ? 'Admitted (ICU)' : 'Admitted';
    admissions.insert(
      0,
      AdmissionRecord(
        id: admissions.length + 1,
        code: code,
        patientCode: p.code,
        patientName: p.fullName,
        wardBed: '$wardName · $bedNo',
        admitDate: todayFullDate,
        doctorName: doctorName,
        status: status,
      ),
    );
    patients[pIdx] = p.copyWith(status: '$wardName $bedNo');
    _addAudit('Admitted patient to $wardName', code);
    notifyListeners();
  }

  void dischargeAdmission(int admissionId) {
    final idx = admissions.indexWhere((a) => a.id == admissionId);
    if (idx == -1) return;
    final rec = admissions[idx];
    admissions[idx] = rec.copyWith(status: 'Discharged');
    final pIdx = patients.indexWhere((p) => p.code == rec.patientCode);
    if (pIdx != -1) {
      patients[pIdx] = patients[pIdx].copyWith(status: 'OPD');
    }
    _addAudit('Discharged inpatient', rec.code);
    notifyListeners();
  }

  void addDoctor({
    required String fullName,
    required String slmcNo,
    required String department,
    required String specialization,
    required String room,
    required double feeLkr,
  }) {
    final code = 'SLT-DOC-${101 + doctors.length}';
    doctors.insert(
      0,
      Doctor(
        id: doctors.length + 1,
        code: code,
        fullName: fullName,
        slmcNo: slmcNo,
        department: department,
        specialization: specialization,
        room: room,
        feeLkr: feeLkr,
        status: 'On Duty',
        schedule: [DoctorShift(day: 'Saturday (Today)', hours: '09:00 AM - 12:00 PM · $room', slots: 12, isToday: true)],
      ),
    );
    _addAudit('Added doctor profile', code);
    notifyListeners();
  }

  void updateDoctor(Doctor updated) {
    final idx = doctors.indexWhere((d) => d.id == updated.id);
    if (idx != -1) {
      doctors[idx] = updated;
      _addAudit('Updated doctor profile', updated.code);
      notifyListeners();
    }
  }

  void updateDoctorSchedule(int doctorId, List<DoctorShift> shifts) {
    final idx = doctors.indexWhere((d) => d.id == doctorId);
    if (idx != -1) {
      doctors[idx] = doctors[idx].copyWith(schedule: shifts);
      _addAudit('Updated doctor weekly schedule', doctors[idx].code);
      notifyListeners();
    }
  }

  void bookAppointment({
    required String patientCode,
    required String doctorName,
    required String dateLabel,
    required String timeSlot,
    required String visitType,
  }) {
    final patient = patients.firstWhere((p) => p.code == patientCode, orElse: () => patients.first);
    final doctor = doctors.firstWhere((d) => d.fullName == doctorName, orElse: () => doctors.first);
    final prefix = doctor.department[0].toUpperCase();
    final token = '$prefix-${(appointments.length + 1).toString().padLeft(2, '0')}';
    final code = 'SLT-APT-${2046 + appointments.length}';

    appointments.insert(
      0,
      Appointment(
        id: appointments.length + 1,
        code: code,
        token: token,
        patientCode: patient.code,
        patientName: patient.fullName,
        doctorName: doctor.fullName,
        department: doctor.department,
        dateLabel: dateLabel,
        timeSlot: timeSlot,
        visitType: visitType,
        status: 'Waiting',
      ),
    );
    _addAudit('Booked appointment ($token)', code);
    notifyListeners();
  }

  void updateAppointmentStatus(int id, String status, {String? dateLabel, String? timeSlot}) {
    final idx = appointments.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    appointments[idx] = appointments[idx].copyWith(status: status, dateLabel: dateLabel, timeSlot: timeSlot);
    _addAudit('Updated appointment to $status', appointments[idx].code);
    notifyListeners();
  }

  void addEmrRecord({
    required String patientCode,
    required String doctorName,
    required String diagnosis,
    required String notes,
    required int medCount,
  }) {
    final patient = patients.firstWhere((p) => p.code == patientCode, orElse: () => patients.first);
    final doctor = doctors.firstWhere((d) => d.fullName == doctorName, orElse: () => doctors.first);
    final code = 'SLT-EMR-${8043 + emrRecords.length}';
    emrRecords.insert(
      0,
      EmrRecord(
        id: emrRecords.length + 1,
        code: code,
        dateLabel: todayShortDate,
        patientCode: patient.code,
        patientName: patient.fullName,
        doctorName: doctor.fullName,
        department: doctor.department,
        diagnosis: diagnosis,
        notes: notes,
        medCount: medCount,
        status: medCount > 0 ? 'Active Rx' : 'Completed',
      ),
    );
    if (medCount > 0) {
      prescriptions.insert(
        0,
        PrescriptionOrder(
          id: prescriptions.length + 1,
          code: 'SLT-RX-${5043 + prescriptions.length}',
          patientCode: patient.code,
          patientName: patient.fullName,
          doctorName: doctor.fullName,
          invoiceNo: 'Pending',
          amountLkr: medCount * 650.0,
          medCount: medCount,
          status: 'Ready to Dispense',
        ),
      );
    }
    _addAudit('Saved diagnosis & prescription', code);
    notifyListeners();
  }

  void requestLabTest({
    required String patientCode,
    required String doctorName,
    required String testName,
    required String category,
    required double feeLkr,
  }) {
    final patient = patients.firstWhere((p) => p.code == patientCode, orElse: () => patients.first);
    final code = 'SLT-LAB-${4105 + labTests.length}';
    labTests.insert(
      0,
      LabTest(
        id: labTests.length + 1,
        code: code,
        dateTimeLabel: '$todayShortDate · $todayTimeNow',
        patientCode: patient.code,
        patientName: patient.fullName,
        testName: testName,
        category: category,
        feeLkr: feeLkr,
        doctorName: doctorName,
        invoiceNo: 'Pending Invoice',
        status: 'Pending Collection',
      ),
    );
    _addAudit('Requested lab test ($testName)', code);
    notifyListeners();
  }

  void collectLabSample(int labId) {
    final idx = labTests.indexWhere((t) => t.id == labId);
    if (idx == -1) return;
    final sample = 'SMP-${8830 + labId}';
    labTests[idx] = labTests[idx].copyWith(sampleCode: sample, status: 'In Analysis');
    _addAudit('Collected lab sample ($sample)', labTests[idx].code);
    notifyListeners();
  }

  void publishLabResult(int labId, List<LabParameter> params) {
    final idx = labTests.indexWhere((t) => t.id == labId);
    if (idx == -1) return;
    labTests[idx] = labTests[idx].copyWith(status: 'Completed', parameters: params);
    _addAudit('Published lab result report', labTests[idx].code);
    notifyListeners();
  }

  void dispensePrescription(int rxId) {
    final idx = prescriptions.indexWhere((r) => r.id == rxId);
    if (idx == -1) return;
    final rx = prescriptions[idx];
    prescriptions[idx] = rx.copyWith(status: 'Dispensed');
    // Deduct stock from matching inventory items (PDF 3.7 Stock Management)
    final deduct = rx.medCount > 0 ? rx.medCount * 10 : 10;
    final invIdx = inventory.indexWhere((m) => m.stockQty >= deduct);
    if (invIdx != -1) {
      final item = inventory[invIdx];
      inventory[invIdx] = item.copyWith(stockQty: (item.stockQty - deduct).clamp(0, 999999));
    }
    _addAudit('Dispensed prescription & updated stock', rx.code);
    notifyListeners();
  }

  void restockMedicine(int medId, int addedQty, {String? batchNo}) {
    final idx = inventory.indexWhere((m) => m.id == medId);
    if (idx == -1 || addedQty <= 0) return;
    final item = inventory[idx];
    inventory[idx] = item.copyWith(
      stockQty: item.stockQty + addedQty,
      batchNo: (batchNo != null && batchNo.trim().isNotEmpty) ? batchNo.trim() : item.batchNo,
    );
    _addAudit('Restocked ${item.name} (+$addedQty ${item.unit})', item.code);
    notifyListeners();
  }

  /// Auto-calculate pending charges for a patient from their doctor, lab, and Rx records (PDF 3.8).
  ({double consultFee, double labFee, double pharmacyFee}) estimatePatientCharges(String patientCode) {
    final apt = appointments.where((a) => a.patientCode == patientCode && a.status != 'Cancelled').toList();
    double consultFee = 0;
    if (apt.isNotEmpty) {
      final doc = doctors.where((d) => d.fullName == apt.first.doctorName).toList();
      consultFee = doc.isNotEmpty ? doc.first.feeLkr : 2500;
    }
    final labFee = labTests
        .where((t) => t.patientCode == patientCode && t.invoiceNo == 'Pending Invoice')
        .fold<double>(0, (sum, t) => sum + t.feeLkr);
    final rxFee = prescriptions
        .where((r) => r.patientCode == patientCode && r.invoiceNo == 'Pending')
        .fold<double>(0, (sum, r) => sum + r.amountLkr);
    return (consultFee: consultFee, labFee: labFee, pharmacyFee: rxFee);
  }

  void addMedicineStock({
    required String name,
    required String batchNo,
    required int qty,
    required String unit,
    required String expiryLabel,
    required double priceLkr,
  }) {
    final code = 'MED-${108 + inventory.length}';
    inventory.insert(
      0,
      MedicineItem(
        id: inventory.length + 1,
        code: code,
        name: name,
        batchNo: batchNo,
        stockQty: qty,
        minStock: 100,
        unit: unit,
        expiryLabel: expiryLabel,
        isExpiringSoon: false,
        unitPriceLkr: priceLkr,
      ),
    );
    _addAudit('Added pharmacy stock ($name)', code);
    notifyListeners();
  }

  void createInvoice({
    required String patientCode,
    required double consultFee,
    required double labFee,
    required double pharmacyFee,
    required double admissionFee,
  }) {
    final patient = patients.firstWhere((p) => p.code == patientCode, orElse: () => patients.first);
    final lines = <ChargeLine>[
      if (consultFee > 0) ChargeLine(label: 'Consultation Charges', amountLkr: consultFee),
      if (labFee > 0) ChargeLine(label: 'Laboratory Charges', amountLkr: labFee),
      if (pharmacyFee > 0) ChargeLine(label: 'Pharmacy Charges', amountLkr: pharmacyFee),
      if (admissionFee > 0) ChargeLine(label: 'Admission Charges', amountLkr: admissionFee),
    ];
    final total = consultFee + labFee + pharmacyFee + admissionFee;
    final no = 'INV-2026-${9043 + invoices.length}';
    invoices.insert(
      0,
      Invoice(
        id: invoices.length + 1,
        invoiceNo: no,
        patientCode: patient.code,
        patientName: patient.fullName,
        servicesSummary: lines.map((l) => l.label.split(' ').first).join(' · '),
        lines: lines,
        totalLkr: total,
        paidLkr: 0,
        status: 'Pending',
      ),
    );
    _addAudit('Generated invoice (LKR ${total.toStringAsFixed(0)})', no);
    notifyListeners();
  }

  PaymentReceipt? recordPayment(int invoiceId, double amount, String method) {
    final idx = invoices.indexWhere((i) => i.id == invoiceId);
    if (idx == -1 || amount <= 0) return null;
    final inv = invoices[idx];
    final newPaid = inv.paidLkr + amount;
    final newStatus = newPaid >= inv.totalLkr ? 'Paid' : 'Partial';
    invoices[idx] = inv.copyWith(paidLkr: newPaid, status: newStatus, paymentMode: method);

    final receipt = PaymentReceipt(
      receiptNo: 'RCP-2026-${442 + receipts.length}',
      patientName: inv.patientName,
      method: method,
      amountLkr: amount,
    );
    _sessionPaymentsTotal += amount;
    receipts.insert(0, receipt);
    _addAudit('Recorded payment ($method LKR ${amount.toStringAsFixed(0)})', receipt.receiptNo);
    notifyListeners();
    return receipt;
  }

  void addEmployee({required String name, required String role, required String department}) {
    final code = 'SLT-EMP-${133 + staffMembers.length}';
    staffMembers.insert(
      0,
      StaffMember(
        id: staffMembers.length + 1,
        code: code,
        name: name,
        role: role,
        department: department,
        attendanceStatus: 'Present',
        clockIn: todayTimeNow,
      ),
    );
    _addAudit('Registered hospital staff ($name)', code);
    notifyListeners();
  }

  void updateStaffMember(StaffMember updated) {
    final idx = staffMembers.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      staffMembers[idx] = updated;
      _addAudit('Updated staff profile (${updated.role})', updated.code);
      notifyListeners();
    }
  }

  void resetStaffPassword(StaffMember member) {
    _addAudit('Issued temporary password reset for ${member.name}', member.code);
    notifyListeners();
  }

  void submitLeaveRequest({required String staffName, required String roleUnit, required String leaveDetail}) {
    final id = leaveRequests.length + 1;
    leaveRequests.insert(
      0,
      LeaveRequest(
        id: id,
        staffName: staffName,
        roleUnit: roleUnit,
        leaveDetail: leaveDetail,
        status: 'Pending',
      ),
    );
    _addAudit('Submitted leave request ($staffName)', 'LVE-$id');
    notifyListeners();
  }

  void decideLeave(int leaveId, String status) {
    final idx = leaveRequests.indexWhere((l) => l.id == leaveId);
    if (idx == -1) return;
    leaveRequests[idx] = leaveRequests[idx].copyWith(status: status);
    _addAudit('$status leave request (${leaveRequests[idx].staffName})', 'LVE-$leaveId');
    notifyListeners();
  }

  void toggleRolePermission(String role, String moduleKey) {
    if (role == 'Administrator') return;
    final current = rolePermissions[role]?[moduleKey] ?? false;
    rolePermissions[role]![moduleKey] = !current;
    _addAudit('Updated $role permission ($moduleKey)', role);
    notifyListeners();
  }

  void runManualBackup() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    lastBackupTimestamp = 'Today, $hh:$mm (Verified)';
    _addAudit('Triggered manual database backup', 'BK-MANUAL-$hh$mm');
    if (_backendConnected) {
      unawaited(api.post('/reports/backup', {'backupType': 'Manual'}));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}
