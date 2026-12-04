const clinicalService = require('../services/clinicalService');
const operationsService = require('../services/operationsService');

const wrap = (fn) => async (req, res, next) => {
  try {
    const data = await fn(req);
    res.json(data);
  } catch (err) {
    next(err);
  }
};

module.exports = {
  // Dashboard
  getDashboard: wrap(() => operationsService.getDashboard()),

  // Patients & Admissions
  getPatients: wrap((req) => clinicalService.getPatients(req.query)),
  getPatientDetails: wrap((req) => clinicalService.getPatientDetails(req.params.id)),
  registerPatient: wrap((req) => clinicalService.registerPatient(req.body, req.user)),
  updatePatient: wrap((req) => clinicalService.updatePatient(req.params.id, req.body, req.user)),
  uploadDocument: wrap((req) => clinicalService.uploadDocument(req.params.id, req.body, req.user)),
  getAdmissions: wrap(() => clinicalService.getAdmissions()),
  admitPatient: wrap((req) => clinicalService.admitPatient(req.body, req.user)),
  dischargePatient: wrap((req) => clinicalService.dischargePatient(req.params.id, req.user)),

  // Doctors & Departments
  getDepartments: wrap(() => clinicalService.getDepartments()),
  getDoctors: wrap((req) => clinicalService.getDoctors(req.query)),
  addDoctor: wrap((req) => clinicalService.addDoctor(req.body, req.user)),
  updateDoctor: wrap((req) => clinicalService.updateDoctor(req.params.id, req.body, req.user)),

  // Appointments
  getAppointments: wrap((req) => clinicalService.getAppointments(req.query)),
  bookAppointment: wrap((req) => clinicalService.bookAppointment(req.body, req.user)),
  updateAppointment: wrap((req) => clinicalService.updateAppointment(req.params.id, req.body, req.user)),

  // Medical Records (EMR)
  getMedicalRecords: wrap((req) => clinicalService.getMedicalRecords(req.query)),
  saveMedicalRecord: wrap((req) => clinicalService.saveMedicalRecord(req.body, req.user)),

  // Laboratory
  getLabTests: wrap((req) => operationsService.getLabTests(req.query)),
  requestLabTest: wrap((req) => operationsService.requestLabTest(req.body, req.user)),
  collectSample: wrap((req) => operationsService.collectSample(req.params.id, req.user)),
  enterLabResult: wrap((req) => operationsService.enterLabResult(req.params.id, req.body, req.user)),

  // Pharmacy
  getPharmacy: wrap((req) => operationsService.getPharmacyOverview(req.query)),
  addMedicine: wrap((req) => operationsService.addMedicine(req.body, req.user)),
  updateMedicine: wrap((req) => operationsService.updateMedicine(req.params.id, req.body, req.user)),
  dispensePrescription: wrap((req) => operationsService.dispensePrescription(req.params.id, req.user)),

  // Billing & Payments
  getBilling: wrap((req) => operationsService.getBillingOverview(req.query)),
  generateInvoice: wrap((req) => operationsService.generateInvoice(req.body, req.user)),
  recordPayment: wrap((req) => operationsService.recordPayment(req.body, req.user)),

  // Staff, Attendance, Leaves & RBAC Roles
  getStaff: wrap((req) => operationsService.getStaffOverview(req.query)),
  addEmployee: wrap((req) => operationsService.addEmployee(req.body, req.user)),
  markAttendance: wrap((req) => operationsService.markAttendance(req.params.id, req.body, req.user)),
  submitLeave: wrap((req) => operationsService.submitLeave(req.body, req.user)),
  decideLeave: wrap((req) => operationsService.decideLeave(req.params.id, req.body.status, req.user)),
  updateRoleMatrix: wrap((req) => operationsService.updateRoleMatrix(req.params.id, req.body.permissions, req.user)),

  // Reports, Audit & Backup
  getReports: wrap(() => operationsService.getReportsOverview()),
  triggerBackup: wrap((req) => operationsService.triggerManualBackup(req.user))
};
