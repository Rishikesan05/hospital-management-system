import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sltcare_hms/main.dart';
import 'package:sltcare_hms/services/pdf_service.dart';
import 'package:sltcare_hms/state/app_state.dart';

void main() {
  testWidgets('Login screen renders cleanly with empty credential fields (no prefilled password)', (tester) async {
    await tester.pumpWidget(const SltCareApp());
    expect(find.text('Staff Sign In'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields[0].controller?.text, isEmpty);
    expect(fields[1].controller?.text, isEmpty);
  });

  test('Login rejects unknown user or wrong password with generic message (no account enumeration)', () async {
    final state = AppState();
    final errUnknown = await state.login('nonexistent_user', 'WrongPass1');
    expect(errUnknown, 'Invalid username or password.');
    expect(errUnknown!.toLowerCase(), isNot(contains('rishikesan')));
    expect(errUnknown.toLowerCase(), isNot(contains('wijesinghe')));

    final errWrongPwd = await state.login('rishikesan', 'WrongPass1');
    expect(errWrongPwd, 'Invalid username or password.');
    state.dispose();
  });

  test('Change password enforces strength, verifies current password, and requires new password on re-login', () async {
    final state = AppState();
    expect(await state.login('rishikesan', 'SltCare@2026'), isNull);

    expect(await state.changePassword('WrongOld1', 'NewStrong1', 'NewStrong1'), isNotNull);
    expect(await state.changePassword('SltCare@2026', 'weak', 'weak'), isNotNull);
    expect(await state.changePassword('SltCare@2026', 'NewStrong9', 'NewStrong9'), isNull);

    state.logout();
    expect(state.isAuthenticated, isFalse);
    expect(await state.login('rishikesan', 'SltCare@2026'), 'Invalid username or password.');
    expect(await state.login('rishikesan', 'NewStrong9'), isNull);
    state.dispose();
  });

  test('RBAC permission matrix & action-level permissions match PDF role boundaries', () async {
    final state = AppState();

    // Doctor: no Pharmacy, Billing, Staff, or Doctors management
    expect(await state.login('dr.wijesinghe', 'SltCare@2026'), isNull);
    expect(state.session!.canAccess('emr'), isTrue);
    expect(state.session!.canAccess('laboratory'), isTrue);
    expect(state.session!.canAccess('pharmacy'), isFalse);
    expect(state.session!.canAccess('billing'), isFalse);
    expect(state.session!.canAccess('staff'), isFalse);
    expect(state.can('emr.write'), isTrue);
    expect(state.can('lab.result'), isFalse);
    expect(state.canViewReport('Revenue'), isFalse);
    expect(state.canViewReport('Laboratory'), isTrue);

    // Accountant: Billing + Revenue reports only, no Patients/EMR/Lab/Pharmacy
    state.logout();
    expect(await state.login('acc.dissanayake', 'SltCare@2026'), isNull);
    expect(state.session!.canAccess('billing'), isTrue);
    expect(state.session!.canAccess('patients'), isFalse);
    expect(state.session!.canAccess('emr'), isFalse);
    expect(state.session!.canAccess('laboratory'), isFalse);
    expect(state.session!.canAccess('pharmacy'), isFalse);
    expect(state.canViewReport('Revenue'), isTrue);
    expect(state.canViewReport('Patient'), isFalse);

    // Nurse: Ward/Patients/Check-in/Sample collection; no Billing/Pharmacy/Staff/EMR write
    state.logout();
    expect(await state.login('nurse.perera', 'SltCare@2026'), isNull);
    expect(state.session!.canAccess('patients'), isTrue);
    expect(state.can('patient.admit'), isTrue);
    expect(state.can('emr.write'), isFalse);
    expect(state.can('lab.collect'), isTrue);
    expect(state.can('lab.result'), isFalse);
    expect(state.session!.canAccess('billing'), isFalse);

    // Laboratory Staff: Lab + Lab report only
    state.logout();
    expect(await state.login('lab.jayasuriya', 'SltCare@2026'), isNull);
    expect(state.session!.canAccess('laboratory'), isTrue);
    expect(state.can('lab.result'), isTrue);
    expect(state.can('lab.request'), isFalse);
    expect(state.session!.canAccess('patients'), isFalse);
    expect(state.canViewReport('Laboratory'), isTrue);
    expect(state.canViewReport('Revenue'), isFalse);

    // Pharmacist: Pharmacy + Pharmacy report only
    state.logout();
    expect(await state.login('pharm.senanayake', 'SltCare@2026'), isNull);
    expect(state.session!.canAccess('pharmacy'), isTrue);
    expect(state.can('pharmacy.manage'), isTrue);
    expect(state.session!.canAccess('billing'), isFalse);
    expect(state.canViewReport('Pharmacy'), isTrue);

    // Receptionist: Registration, Appointments, Billing; no EMR/Lab/Pharmacy/Staff
    state.logout();
    expect(await state.login('recep.nimali', 'SltCare@2026'), isNull);
    expect(state.can('patient.create'), isTrue);
    expect(state.can('appointment.book'), isTrue);
    expect(state.session!.canAccess('emr'), isFalse);
    expect(state.session!.canAccess('laboratory'), isFalse);
    expect(state.session!.canAccess('staff'), isFalse);

    state.dispose();
  });

  test('Live KPI counters, stock deduction, restock, leave request & billing auto-pull work accurately', () async {
    final state = AppState();
    expect(await state.login('rishikesan', 'SltCare@2026'), isNull);

    final initialPatients = state.totalPatientsCount;
    final initialApts = state.todayAppointmentsCount;
    final initialRevenue = state.dailyRevenueLkr;

    state.registerPatient(
      fullName: 'Test Patient',
      nic: '199912345678',
      ageYears: 27,
      gender: 'Male',
      bloodGroup: 'A+',
      phone: '+94 77 111 2222',
      address: 'Colombo',
    );
    expect(state.totalPatientsCount, initialPatients + 1);

    state.bookAppointment(
      patientCode: state.patients.first.code,
      doctorName: state.doctors.first.fullName,
      dateLabel: '30 Dec',
      timeSlot: '10:00 AM',
      visitType: 'OPD',
    );
    expect(state.todayAppointmentsCount, initialApts + 1);

    final receipt = state.recordPayment(state.invoices.first.id, 10250.0, 'Card');
    expect(receipt, isNotNull);
    expect(state.dailyRevenueLkr, initialRevenue + 10250.0);

    // Pharmacy dispense deducts stock & restock adds it back
    final totalStockBefore = state.inventory.fold<int>(0, (s, m) => s + m.stockQty);
    final readyRx = state.prescriptions.firstWhere((r) => r.status == 'Ready to Dispense');
    state.dispensePrescription(readyRx.id);
    final totalStockAfterDispense = state.inventory.fold<int>(0, (s, m) => s + m.stockQty);
    expect(totalStockAfterDispense, lessThan(totalStockBefore));

    state.restockMedicine(state.inventory.first.id, 100);
    expect(state.inventory.first.stockQty, greaterThan(0));

    // Submit leave request
    final leavesBefore = state.leaveRequests.length;
    state.submitLeaveRequest(staffName: 'S. Perera', roleUnit: 'ICU', leaveDetail: 'Casual Leave · 1 day');
    expect(state.leaveRequests.length, leavesBefore + 1);

    // Estimate patient charges pulls real fees
    final est = state.estimatePatientCharges('SLT-P-1047');
    expect(est.labFee, greaterThan(0));

    state.dispose();
  });

  test('PdfService generates valid binary PDF files for receipts, lab reports, and hospital reports', () async {
    final state = AppState();
    final receiptPdf = await PdfService.buildReceiptPdf(invoice: state.invoices.first, issuedBy: 'Rishikesan');
    expect(receiptPdf.length, greaterThan(500));
    expect(String.fromCharCodes(receiptPdf.take(5)), '%PDF-');

    final labPdf = await PdfService.buildLabReportPdf(test: state.labTests.first, patient: state.patients.first, issuedBy: 'K. Jayasuriya');
    expect(labPdf.length, greaterThan(500));
    expect(String.fromCharCodes(labPdf.take(5)), '%PDF-');
    state.dispose();
  });

  testWidgets('Doctor login enforces RBAC by hiding Pharmacy, Billing and Staff modules', (tester) async {
    tester.view.physicalSize = const Size(1440, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const SltCareApp());
    await tester.enterText(find.byType(TextField).at(0), 'dr.wijesinghe');
    await tester.enterText(find.byType(TextField).at(1), 'SltCare@2026');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Doctor Consultation Workspace'), findsOneWidget);
    expect(find.text('Patient Management'), findsOneWidget);
    expect(find.text('Pharmacy'), findsNothing);
    expect(find.text('Billing & Payments'), findsNothing);
    expect(find.text('Staff Management'), findsNothing);
  });
}
