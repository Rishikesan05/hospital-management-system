const db = require('../config/db');

// ============================================================================
// LABORATORY (PDF Section 3.6)
// ============================================================================
async function listLabTests({ search = '', category = '', status = '' } = {}) {
  const conditions = [];
  const params = [];

  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(l.lab_code ILIKE $${idx} OR p.full_name ILIKE $${idx} OR p.patient_code ILIKE $${idx} OR l.test_name ILIKE $${idx})`
    );
  }
  if (category && category !== 'All') {
    params.push(category);
    conditions.push(`l.category = $${params.length}`);
  }
  if (status && status !== 'All') {
    params.push(status);
    conditions.push(`l.status = $${params.length}`);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT l.*, p.patient_code, p.full_name AS patient_name, d.full_name AS doctor_name
     FROM laboratory_tests l
     JOIN patients p ON p.id = l.patient_id
     JOIN doctors d ON d.id = l.doctor_id
     ${where}
     ORDER BY l.requested_at DESC, l.id DESC`,
    params
  );
  return rows;
}

async function createLabTest(data) {
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 4105 AS seq FROM laboratory_tests`);
  const labCode = `SLT-LAB-${seqRes.rows[0].seq}`;

  const { rows } = await db.query(
    `INSERT INTO laboratory_tests (lab_code, patient_id, doctor_id, emr_id, test_name, category, fee_lkr, status)
     VALUES ($1,$2,$3,$4,$5,$6,$7,'Pending Collection')
     RETURNING *`,
    [labCode, data.patientId, data.doctorId, data.emrId || null, data.testName, data.category || 'Biochemistry', data.feeLkr || 1800.0]
  );
  return rows[0];
}

async function collectLabSample(id) {
  const sampleCode = `SMP-${Math.floor(8830 + Math.random() * 900)}`;
  const { rows } = await db.query(
    `UPDATE laboratory_tests
     SET sample_code = COALESCE(sample_code, $1), status = 'In Analysis', updated_at = NOW()
     WHERE id = $2
     RETURNING *`,
    [sampleCode, id]
  );
  return rows[0] || null;
}

async function recordLabResults(id, { results, verificationNote, employeeId }) {
  const { rows } = await db.query(
    `UPDATE laboratory_tests
     SET results = $1::jsonb,
         verification_note = COALESCE($2, verification_note),
         verified_by = COALESCE($3, verified_by),
         status = 'Completed',
         updated_at = NOW()
     WHERE id = $4
     RETURNING *`,
    [JSON.stringify(results || []), verificationNote || null, employeeId || null, id]
  );
  return rows[0] || null;
}

// ============================================================================
// PHARMACY (PDF Section 3.7)
// ============================================================================
async function listInventory({ search = '' } = {}) {
  const params = [];
  let where = '';
  if (search) {
    params.push(`%${search}%`);
    where = `WHERE med_code ILIKE $1 OR medicine_name ILIKE $1 OR batch_no ILIKE $1`;
  }
  const { rows } = await db.query(
    `SELECT *,
            (stock_qty < min_stock_level) AS is_low_stock,
            (expiry_date <= (CURRENT_DATE + INTERVAL '30 days')) AS is_expiring_soon
     FROM pharmacy
     ${where}
     ORDER BY is_expiring_soon DESC, is_low_stock DESC, medicine_name ASC`,
    params
  );
  return rows;
}

async function addMedicine(data) {
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 108 AS seq FROM pharmacy`);
  const medCode = data.medCode || `MED-${seqRes.rows[0].seq}`;

  const { rows } = await db.query(
    `INSERT INTO pharmacy (med_code, medicine_name, category, batch_no, unit_label, stock_qty, min_stock_level, expiry_date, unit_price_lkr)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
     RETURNING *`,
    [
      medCode,
      data.medicineName,
      data.category || 'General',
      data.batchNo,
      data.unitLabel || 'Tabs',
      Number(data.stockQty) || 0,
      Number(data.minStockLevel) || 100,
      data.expiryDate,
      Number(data.unitPriceLkr) || 0
    ]
  );
  return rows[0];
}

async function updateMedicineStock(id, { stockQty, batchNo, expiryDate }) {
  const { rows } = await db.query(
    `UPDATE pharmacy
     SET stock_qty = COALESCE($1, stock_qty),
         batch_no = COALESCE($2, batch_no),
         expiry_date = COALESCE($3, expiry_date),
         updated_at = NOW()
     WHERE id = $4
     RETURNING *`,
    [stockQty ?? null, batchNo ?? null, expiryDate ?? null, id]
  );
  return rows[0] || null;
}

async function listPrescriptions({ search = '', status = '' } = {}) {
  const conditions = [];
  const params = [];
  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(`(rx.rx_code ILIKE $${idx} OR p.full_name ILIKE $${idx} OR p.patient_code ILIKE $${idx})`);
  }
  if (status && status !== 'All') {
    params.push(status);
    conditions.push(`rx.status = $${params.length}`);
  }
  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT rx.*, p.patient_code, p.full_name AS patient_name, p.allergies,
            d.full_name AS doctor_name, b.invoice_no
     FROM prescriptions rx
     JOIN patients p ON p.id = rx.patient_id
     JOIN doctors d ON d.id = rx.doctor_id
     LEFT JOIN billing b ON b.id = rx.billing_id
     ${where}
     ORDER BY rx.created_at DESC, rx.id DESC`,
    params
  );
  return rows;
}

async function dispensePrescription(rxId, userId) {
  return db.withTransaction(async (client) => {
    const { rows } = await client.query(`SELECT * FROM prescriptions WHERE id = $1`, [rxId]);
    if (!rows[0]) return null;
    const rx = rows[0];

    // Deduct stock for any matching medicine codes
    const items = Array.isArray(rx.items) ? rx.items : [];
    for (const item of items) {
      if (item.med_code && item.qty) {
        await client.query(
          `UPDATE pharmacy SET stock_qty = GREATEST(stock_qty - $1, 0), updated_at = NOW() WHERE med_code = $2`,
          [Number(item.qty), item.med_code]
        );
      }
    }

    const updated = await client.query(
      `UPDATE prescriptions SET status = 'Dispensed', dispensed_by = $1, dispensed_at = NOW() WHERE id = $2 RETURNING *`,
      [userId, rxId]
    );
    if (rx.emr_id) {
      await client.query(`UPDATE medical_records SET status = 'Dispensed', updated_at = NOW() WHERE id = $1`, [rx.emr_id]);
    }
    return updated.rows[0];
  });
}

// ============================================================================
// BILLING & PAYMENTS (PDF Section 3.8)
// ============================================================================
async function listInvoices({ search = '', status = '' } = {}) {
  const conditions = [];
  const params = [];
  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(`(b.invoice_no ILIKE $${idx} OR p.full_name ILIKE $${idx} OR p.patient_code ILIKE $${idx})`);
  }
  if (status && status !== 'All') {
    params.push(status);
    conditions.push(`b.status = $${params.length}`);
  }
  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT b.*, p.patient_code, p.full_name AS patient_name, d.full_name AS doctor_name
     FROM billing b
     JOIN patients p ON p.id = b.patient_id
     LEFT JOIN doctors d ON d.id = b.doctor_id
     ${where}
     ORDER BY b.issued_at DESC, b.id DESC`,
    params
  );
  return rows;
}

async function createInvoice(data) {
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 9043 AS seq FROM billing`);
  const invoiceNo = `INV-2026-${seqRes.rows[0].seq}`;
  const items = Array.isArray(data.lineItems) ? data.lineItems : [];
  const gross = items.reduce((sum, i) => sum + Number(i.amount || 0), 0);
  const discount = Number(data.discountLkr || 0);
  const net = Math.max(gross - discount, 0);
  const summary = data.serviceSummary || [...new Set(items.map((i) => i.category))].join(' · ') || 'Hospital Services';

  const { rows } = await db.query(
    `INSERT INTO billing (invoice_no, patient_id, doctor_id, service_summary, line_items, gross_total_lkr, discount_lkr, net_total_lkr, paid_amount_lkr, status)
     VALUES ($1,$2,$3,$4,$5::jsonb,$6,$7,$8,0,'Pending')
     RETURNING *`,
    [invoiceNo, data.patientId, data.doctorId || null, summary, JSON.stringify(items), gross, discount, net]
  );
  return rows[0];
}

async function listPayments(limit = 20) {
  const { rows } = await db.query(
    `SELECT pay.*, b.invoice_no, p.full_name AS patient_name, p.patient_code
     FROM payments pay
     JOIN billing b ON b.id = pay.billing_id
     JOIN patients p ON p.id = b.patient_id
     ORDER BY pay.paid_at DESC, pay.id DESC
     LIMIT $1`,
    [limit]
  );
  return rows;
}

async function recordPayment({ billingId, amountLkr, paymentMethod, referenceNo, userId }) {
  return db.withTransaction(async (client) => {
    const invRes = await client.query(`SELECT * FROM billing WHERE id = $1`, [billingId]);
    if (!invRes.rows[0]) return null;
    const inv = invRes.rows[0];

    const seqRes = await client.query(`SELECT COALESCE(MAX(id), 0) + 442 AS seq FROM payments`);
    const receiptNo = `RCP-2026-${seqRes.rows[0].seq}`;

    const payRes = await client.query(
      `INSERT INTO payments (receipt_no, billing_id, amount_lkr, payment_method, reference_no, received_by)
       VALUES ($1,$2,$3,$4,$5,$6)
       RETURNING *`,
      [receiptNo, billingId, Number(amountLkr), paymentMethod || 'Cash', referenceNo || null, userId || null]
    );

    const newPaid = Number(inv.paid_amount_lkr) + Number(amountLkr);
    const newStatus = newPaid >= Number(inv.net_total_lkr) ? 'Paid' : 'Partial';

    const updatedInv = await client.query(
      `UPDATE billing SET paid_amount_lkr = $1, status = $2, updated_at = NOW() WHERE id = $3 RETURNING *`,
      [newPaid, newStatus, billingId]
    );

    return { payment: payRes.rows[0], invoice: updatedInv.rows[0] };
  });
}

// ============================================================================
// STAFF, ATTENDANCE & LEAVES (PDF Section 3.9)
// ============================================================================
async function listEmployees({ search = '', departmentId = null } = {}) {
  const conditions = [];
  const params = [];
  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(e.employee_code ILIKE $${idx} OR e.full_name ILIKE $${idx} OR r.name ILIKE $${idx} OR dep.name ILIKE $${idx})`
    );
  }
  if (departmentId) {
    params.push(Number(departmentId));
    conditions.push(`e.department_id = $${params.length}`);
  }
  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT e.*, r.name AS role_name, dep.name AS department_name,
            att.status AS attendance_status, att.clock_in
     FROM employees e
     JOIN roles r ON r.id = e.role_id
     JOIN departments dep ON dep.id = e.department_id
     LEFT JOIN LATERAL (
       SELECT status, clock_in FROM staff_attendance sa
       WHERE sa.employee_id = e.id
       ORDER BY sa.attendance_date DESC LIMIT 1
     ) att ON TRUE
     ${where}
     ORDER BY e.id ASC`,
    params
  );
  return rows;
}

async function createEmployee(data) {
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 133 AS seq FROM employees`);
  const code = data.employeeCode || `SLT-EMP-${seqRes.rows[0].seq}`;

  const { rows } = await db.query(
    `INSERT INTO employees (employee_code, full_name, nic, role_id, department_id, shift, phone, email, qualification, status)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,'Active')
     RETURNING *`,
    [
      code,
      data.fullName,
      data.nic || null,
      data.roleId,
      data.departmentId,
      data.shift || '07:00 - 15:00',
      data.phone || null,
      data.email || null,
      data.qualification || null
    ]
  );
  return rows[0];
}

async function markAttendance(employeeId, { status, clockIn }) {
  const { rows } = await db.query(
    `INSERT INTO staff_attendance (employee_id, attendance_date, clock_in, status)
     VALUES ($1, CURRENT_DATE, $2, $3)
     ON CONFLICT (employee_id, attendance_date)
     DO UPDATE SET clock_in = COALESCE($2, staff_attendance.clock_in), status = $3
     RETURNING *`,
    [employeeId, clockIn || null, status || 'Present']
  );
  return rows[0];
}

async function listLeaveRecords() {
  const { rows } = await db.query(
    `SELECT l.*, e.employee_code, e.full_name, dep.name AS department_name, r.name AS role_name
     FROM leave_records l
     JOIN employees e ON e.id = l.employee_id
     JOIN departments dep ON dep.id = e.department_id
     JOIN roles r ON r.id = e.role_id
     ORDER BY CASE WHEN l.status = 'Pending' THEN 0 ELSE 1 END, l.start_date ASC`
  );
  return rows;
}

async function createLeaveRecord(data) {
  const { rows } = await db.query(
    `INSERT INTO leave_records (employee_id, leave_type, start_date, end_date, days_count, reason, status)
     VALUES ($1,$2,$3,$4,$5,$6,'Pending')
     RETURNING *`,
    [data.employeeId, data.leaveType, data.startDate, data.endDate, Number(data.daysCount) || 1, data.reason || null]
  );
  return rows[0];
}

async function updateLeaveStatus(id, status) {
  const { rows } = await db.query(
    `UPDATE leave_records SET status = $1 WHERE id = $2 RETURNING *`,
    [status, id]
  );
  return rows[0] || null;
}

// ============================================================================
// DASHBOARD & REPORTS AGGREGATIONS (PDF Section 3.10 & Section 7)
// ============================================================================
async function getSummaryMetrics() {
  const [patients, appointments, lab, pharmacy, billing, staff, admissions] = await Promise.all([
    db.query(`SELECT COUNT(*)::int AS total, COUNT(*) FILTER (WHERE patient_status <> 'OPD')::int AS admitted FROM patients`),
    db.query(`SELECT COUNT(*)::int AS total,
                     COUNT(*) FILTER (WHERE status = 'Completed')::int AS completed,
                     COUNT(*) FILTER (WHERE status = 'In Consultation')::int AS in_consultation,
                     COUNT(*) FILTER (WHERE status IN ('Waiting','Checked-In','Booked'))::int AS waiting,
                     COUNT(*) FILTER (WHERE status IN ('Cancelled','Rescheduled'))::int AS cancelled
              FROM appointments`),
    db.query(`SELECT COUNT(*)::int AS total,
                     COUNT(*) FILTER (WHERE status = 'Pending Collection')::int AS pending_collection,
                     COUNT(*) FILTER (WHERE status = 'In Analysis')::int AS in_analysis,
                     COUNT(*) FILTER (WHERE status = 'Completed')::int AS completed
              FROM laboratory_tests`),
    db.query(`SELECT COUNT(*)::int AS total_skus,
                     COUNT(*) FILTER (WHERE stock_qty < min_stock_level)::int AS low_stock,
                     COUNT(*) FILTER (WHERE expiry_date <= (CURRENT_DATE + INTERVAL '30 days'))::int AS expiring_soon
              FROM pharmacy`),
    db.query(`SELECT COUNT(*)::int AS total_invoices,
                     COUNT(*) FILTER (WHERE status = 'Paid')::int AS paid_count,
                     COUNT(*) FILTER (WHERE status = 'Pending')::int AS pending_count,
                     COUNT(*) FILTER (WHERE status = 'Partial')::int AS partial_count,
                     COALESCE(SUM(net_total_lkr), 0)::numeric AS total_billed,
                     COALESCE(SUM(paid_amount_lkr), 0)::numeric AS total_collected
              FROM billing`),
    db.query(`SELECT COUNT(*)::int AS total_staff,
                     COUNT(*) FILTER (WHERE status = 'Active')::int AS active_staff,
                     COUNT(*) FILTER (WHERE status = 'On Leave')::int AS on_leave
              FROM employees`),
    db.query(`SELECT COUNT(*) FILTER (WHERE status <> 'Discharged')::int AS active_admissions,
                     COUNT(*) FILTER (WHERE status = 'Admitted (ICU)')::int AS icu_count,
                     COUNT(*) FILTER (WHERE status = 'Admitted')::int AS ward_count
              FROM admissions`)
  ]);

  return {
    patients: patients.rows[0],
    appointments: appointments.rows[0],
    lab: lab.rows[0],
    pharmacy: pharmacy.rows[0],
    billing: billing.rows[0],
    staff: staff.rows[0],
    admissions: admissions.rows[0]
  };
}

module.exports = {
  listLabTests,
  createLabTest,
  collectLabSample,
  recordLabResults,
  listInventory,
  addMedicine,
  updateMedicineStock,
  listPrescriptions,
  dispensePrescription,
  listInvoices,
  createInvoice,
  listPayments,
  recordPayment,
  listEmployees,
  createEmployee,
  markAttendance,
  listLeaveRecords,
  createLeaveRecord,
  updateLeaveStatus,
  getSummaryMetrics
};
