const express = require('express');
const ctrl = require('../controllers/hmsController');
const { authenticate } = require('../middleware/auth');
const { authorize } = require('../middleware/rbac');

const router = express.Router();

router.use(authenticate);

// Shared lookups
router.get('/departments', ctrl.getDepartments);

// Dashboard
router.get('/dashboard', authorize('dashboard'), ctrl.getDashboard);

// Patients & Admissions (Section 3.2 & 1.2)
router.get('/patients', authorize('patients'), ctrl.getPatients);
router.get('/patients/:id', authorize('patients'), ctrl.getPatientDetails);
router.post('/patients', authorize('patients'), ctrl.registerPatient);
router.put('/patients/:id', authorize('patients'), ctrl.updatePatient);
router.post('/patients/:id/documents', authorize('patients'), ctrl.uploadDocument);
router.get('/admissions', authorize('patients'), ctrl.getAdmissions);
router.post('/admissions', authorize('patients'), ctrl.admitPatient);
router.post('/admissions/:id/discharge', authorize('patients'), ctrl.dischargePatient);

// Doctors (Section 3.3)
router.get('/doctors', ctrl.getDoctors);
router.post('/doctors', authorize('doctors'), ctrl.addDoctor);
router.put('/doctors/:id', authorize('doctors'), ctrl.updateDoctor);

// Appointments (Section 3.4)
router.get('/appointments', authorize('appointments'), ctrl.getAppointments);
router.post('/appointments', authorize('appointments'), ctrl.bookAppointment);
router.patch('/appointments/:id', authorize('appointments'), ctrl.updateAppointment);

// Medical Records / EMR (Section 3.5)
router.get('/emr', authorize('emr'), ctrl.getMedicalRecords);
router.post('/emr', authorize('emr'), ctrl.saveMedicalRecord);

// Laboratory (Section 3.6)
router.get('/laboratory', authorize('laboratory'), ctrl.getLabTests);
router.post('/laboratory', authorize('laboratory'), ctrl.requestLabTest);
router.post('/laboratory/:id/collect', authorize('laboratory'), ctrl.collectSample);
router.post('/laboratory/:id/results', authorize('laboratory'), ctrl.enterLabResult);

// Pharmacy (Section 3.7)
router.get('/pharmacy', authorize('pharmacy'), ctrl.getPharmacy);
router.post('/pharmacy/inventory', authorize('pharmacy'), ctrl.addMedicine);
router.patch('/pharmacy/inventory/:id', authorize('pharmacy'), ctrl.updateMedicine);
router.post('/pharmacy/prescriptions/:id/dispense', authorize('pharmacy'), ctrl.dispensePrescription);

// Billing & Payments (Section 3.8)
router.get('/billing', authorize('billing'), ctrl.getBilling);
router.post('/billing/invoices', authorize('billing'), ctrl.generateInvoice);
router.post('/billing/payments', authorize('billing'), ctrl.recordPayment);

// Staff, Attendance, Leaves & RBAC Roles (Section 3.9 & 3.1)
router.get('/staff', authorize('staff'), ctrl.getStaff);
router.post('/staff', authorize('staff'), ctrl.addEmployee);
router.post('/staff/:id/attendance', authorize('staff'), ctrl.markAttendance);
router.post('/staff/leaves', authorize('staff'), ctrl.submitLeave);
router.patch('/staff/leaves/:id', authorize('staff'), ctrl.decideLeave);
router.put('/roles/:id/permissions', authorize('staff'), ctrl.updateRoleMatrix);

// Reports, Audit & Backup (Section 3.10 & Section 10)
router.get('/reports', authorize('reports'), ctrl.getReports);
router.post('/reports/backup', authorize('reports'), ctrl.triggerBackup);

module.exports = router;
