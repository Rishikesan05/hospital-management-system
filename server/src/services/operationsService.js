const operationsRepository = require('../repositories/operationsRepository');
const clinicalRepository = require('../repositories/clinicalRepository');
const userRepository = require('../repositories/userRepository');
const { AppError } = require('../middleware/errorHandler');

// Dashboard (PDF Section 7)
async function getDashboard() {
  const [metrics, appointments, labTests, inventory] = await Promise.all([
    operationsRepository.getSummaryMetrics(),
    clinicalRepository.listAppointments({}),
    operationsRepository.listLabTests({}),
    operationsRepository.listInventory({})
  ]);

  const pendingLabs = labTests.filter((t) => t.status !== 'Completed').slice(0, 4);
  const pharmacyAlerts = inventory.filter((m) => m.is_low_stock || m.is_expiring_soon).slice(0, 4);

  return {
    metrics,
    todayAppointments: appointments.slice(0, 8),
    pendingLabs,
    pharmacyAlerts
  };
}

// Laboratory (PDF Section 3.6)
async function getLabTests(query) {
  return operationsRepository.listLabTests(query);
}

async function requestLabTest(data, actor) {
  if (!data.patientId || !data.doctorId || !data.testName) {
    throw new AppError(400, 'Patient, ordering doctor, and test name are required.');
  }
  const test = await operationsRepository.createLabTest(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Created lab request (${data.testName})`,
    recordRef: test.lab_code
  });
  return test;
}

async function collectSample(id, actor) {
  const updated = await operationsRepository.collectLabSample(id);
  if (!updated) throw new AppError(404, 'Lab test request not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Collected sample (${updated.sample_code})`,
    recordRef: updated.lab_code
  });
  return updated;
}

async function enterLabResult(id, data, actor) {
  const updated = await operationsRepository.recordLabResults(id, {
    results: data.results,
    verificationNote: data.verificationNote,
    employeeId: actor.employeeId
  });
  if (!updated) throw new AppError(404, 'Lab test request not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Published lab result report',
    recordRef: updated.lab_code
  });
  return updated;
}

// Pharmacy (PDF Section 3.7)
async function getPharmacyOverview(query) {
  const [prescriptions, inventory] = await Promise.all([
    operationsRepository.listPrescriptions(query),
    operationsRepository.listInventory({ search: query.search })
  ]);
  return { prescriptions, inventory };
}

async function addMedicine(data, actor) {
  if (!data.medicineName || !data.batchNo || !data.expiryDate) {
    throw new AppError(400, 'Medicine name, batch number, and expiry date are required.');
  }
  const item = await operationsRepository.addMedicine(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Added medicine stock (${item.medicine_name})`,
    recordRef: item.med_code
  });
  return item;
}

async function updateMedicine(id, data, actor) {
  const updated = await operationsRepository.updateMedicineStock(id, data);
  if (!updated) throw new AppError(404, 'Medicine record not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Updated medicine stock (${updated.stock_qty} ${updated.unit_label})`,
    recordRef: updated.med_code
  });
  return updated;
}

async function dispensePrescription(rxId, actor) {
  const dispensed = await operationsRepository.dispensePrescription(rxId, actor.id);
  if (!dispensed) throw new AppError(404, 'Prescription not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Dispensed patient prescription',
    recordRef: dispensed.rx_code
  });
  return dispensed;
}

// Billing & Payments (PDF Section 3.8)
async function getBillingOverview(query) {
  const [invoices, payments] = await Promise.all([
    operationsRepository.listInvoices(query),
    operationsRepository.listPayments(10)
  ]);
  return { invoices, payments };
}

async function generateInvoice(data, actor) {
  if (!data.patientId || !Array.isArray(data.lineItems) || data.lineItems.length === 0) {
    throw new AppError(400, 'Patient and at least one billable charge item are required.');
  }
  const invoice = await operationsRepository.createInvoice(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Generated invoice (LKR ${invoice.net_total_lkr})`,
    recordRef: invoice.invoice_no
  });
  return invoice;
}

async function recordPayment(data, actor) {
  if (!data.billingId || !data.amountLkr || Number(data.amountLkr) <= 0) {
    throw new AppError(400, 'Invoice ID and positive payment amount are required.');
  }
  const result = await operationsRepository.recordPayment({
    billingId: data.billingId,
    amountLkr: data.amountLkr,
    paymentMethod: data.paymentMethod,
    referenceNo: data.referenceNo,
    userId: actor.id
  });
  if (!result) throw new AppError(404, 'Invoice not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Recorded payment (${data.paymentMethod || 'Cash'} LKR ${data.amountLkr})`,
    recordRef: result.payment.receipt_no
  });
  return result;
}

// Staff, Attendance, Leaves & RBAC Roles (PDF Section 3.9 & 3.1)
async function getStaffOverview(query) {
  const [employees, leaves, roles] = await Promise.all([
    operationsRepository.listEmployees(query),
    operationsRepository.listLeaveRecords(),
    userRepository.listRoles()
  ]);
  return { employees, leaves, roles };
}

async function addEmployee(data, actor) {
  if (!data.fullName || !data.roleId || !data.departmentId) {
    throw new AppError(400, 'Employee name, role, and department are required.');
  }
  const emp = await operationsRepository.createEmployee(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Registered staff member (${emp.full_name})`,
    recordRef: emp.employee_code
  });
  return emp;
}

async function markAttendance(employeeId, data, actor) {
  const rec = await operationsRepository.markAttendance(employeeId, data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Marked attendance (${rec.status})`,
    recordRef: `EMP-${employeeId}`
  });
  return rec;
}

async function submitLeave(data, actor) {
  if (!data.employeeId || !data.leaveType || !data.startDate || !data.endDate) {
    throw new AppError(400, 'Employee, leave type, start date, and end date are required.');
  }
  const leave = await operationsRepository.createLeaveRecord(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Logged ${data.leaveType} leave request`,
    recordRef: `LVE-${leave.id}`
  });
  return leave;
}

async function decideLeave(id, status, actor) {
  if (!['Approved', 'Declined'].includes(status)) {
    throw new AppError(400, 'Status must be Approved or Declined.');
  }
  const updated = await operationsRepository.updateLeaveStatus(id, status);
  if (!updated) throw new AppError(404, 'Leave record not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `${status} staff leave request`,
    recordRef: `LVE-${id}`
  });
  return updated;
}

async function updateRoleMatrix(roleId, permissions, actor) {
  const updated = await userRepository.updateRolePermissions(roleId, permissions);
  if (!updated) throw new AppError(404, 'Role not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Updated role permissions (${updated.name})`,
    recordRef: `ROLE-${roleId}`
  });
  return updated;
}

// Reports, Audit Logs & Backups (PDF Section 3.10 & Section 10)
async function getReportsOverview() {
  const [metrics, auditLogs, backups] = await Promise.all([
    operationsRepository.getSummaryMetrics(),
    userRepository.listAuditLogs(25),
    userRepository.listBackupLogs(10)
  ]);

  const summaries = [
    {
      category: 'patient',
      title: 'Patient Registration Report',
      metric: `${metrics.patients.total} total · ${metrics.patients.admitted} admitted`
    },
    {
      category: 'appointment',
      title: 'Appointment Summary',
      metric: `${metrics.appointments.total} scheduled · ${metrics.appointments.completed} completed`
    },
    {
      category: 'revenue',
      title: 'Revenue & Billing Report',
      metric: `LKR ${Number(metrics.billing.total_collected).toLocaleString()} collected (${metrics.billing.paid_count} paid)`
    },
    {
      category: 'laboratory',
      title: 'Laboratory Test Volume',
      metric: `${metrics.lab.total} requests · ${metrics.lab.completed} completed`
    },
    {
      category: 'pharmacy',
      title: 'Pharmacy Dispensing & Stock',
      metric: `${metrics.pharmacy.total_skus} SKUs · ${Number(metrics.pharmacy.low_stock) + Number(metrics.pharmacy.expiring_soon)} stock/expiry alerts`
    },
    {
      category: 'staff',
      title: 'Staff Attendance Summary',
      metric: `${metrics.staff.total_staff} active staff · ${metrics.staff.on_leave} on leave`
    }
  ];

  return { metrics, summaries, auditLogs, backups };
}

async function triggerManualBackup(actor) {
  const now = new Date();
  const stamp = now.toISOString().replace(/[-:T.Z]/g, '').slice(0, 12);
  const snapshotRef = `BK-MANUAL-${stamp}`;
  const backup = await userRepository.createBackupLog('Manual', snapshotRef);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Triggered manual database backup',
    recordRef: snapshotRef
  });
  return backup;
}

module.exports = {
  getDashboard,
  getLabTests,
  requestLabTest,
  collectSample,
  enterLabResult,
  getPharmacyOverview,
  addMedicine,
  updateMedicine,
  dispensePrescription,
  getBillingOverview,
  generateInvoice,
  recordPayment,
  getStaffOverview,
  addEmployee,
  markAttendance,
  submitLeave,
  decideLeave,
  updateRoleMatrix,
  getReportsOverview,
  triggerManualBackup
};
