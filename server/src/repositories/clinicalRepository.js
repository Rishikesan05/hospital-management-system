const db = require('../config/db');

async function listDepartments() {
  const { rows } = await db.query(`SELECT * FROM departments ORDER BY code ASC`);
  return rows;
}

async function listDoctors({ search = '', departmentId = null } = {}) {
  const conditions = [];
  const params = [];

  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(d.doctor_code ILIKE $${idx} OR d.full_name ILIKE $${idx} OR d.slmc_no ILIKE $${idx} OR d.specialization ILIKE $${idx})`
    );
  }

  if (departmentId) {
    params.push(Number(departmentId));
    conditions.push(`d.department_id = $${params.length}`);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT d.*, dep.name AS department_name, dep.code AS department_code
     FROM doctors d
     JOIN departments dep ON dep.id = d.department_id
     ${where}
     ORDER BY d.id ASC`,
    params
  );
  return rows;
}

async function findDoctorById(id) {
  const { rows } = await db.query(
    `SELECT d.*, dep.name AS department_name
     FROM doctors d
     JOIN departments dep ON dep.id = d.department_id
     WHERE d.id = $1`,
    [id]
  );
  return rows[0] || null;
}

async function createDoctor(data) {
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 109 AS seq FROM doctors`);
  const code = data.doctorCode || `SLT-DOC-${seqRes.rows[0].seq}`;

  const { rows } = await db.query(
    `INSERT INTO doctors
      (doctor_code, full_name, slmc_no, qualification, specialization, department_id, consultation_room, consultation_fee, phone, email, duty_status, schedule)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12::jsonb)
     RETURNING *`,
    [
      code,
      data.fullName,
      data.slmcNo,
      data.qualification || null,
      data.specialization,
      data.departmentId,
      data.consultationRoom || 'Room 01',
      data.consultationFee || 2500.0,
      data.phone || null,
      data.email || null,
      data.dutyStatus || 'On Duty',
      JSON.stringify(data.schedule || [])
    ]
  );
  return rows[0];
}

async function updateDoctor(id, data) {
  const { rows } = await db.query(
    `UPDATE doctors
     SET full_name = COALESCE($1, full_name),
         specialization = COALESCE($2, specialization),
         department_id = COALESCE($3, department_id),
         consultation_room = COALESCE($4, consultation_room),
         consultation_fee = COALESCE($5, consultation_fee),
         phone = COALESCE($6, phone),
         email = COALESCE($7, email),
         duty_status = COALESCE($8, duty_status),
         schedule = COALESCE($9::jsonb, schedule),
         updated_at = NOW()
     WHERE id = $10
     RETURNING *`,
    [
      data.fullName ?? null,
      data.specialization ?? null,
      data.departmentId ?? null,
      data.consultationRoom ?? null,
      data.consultationFee ?? null,
      data.phone ?? null,
      data.email ?? null,
      data.dutyStatus ?? null,
      data.schedule ? JSON.stringify(data.schedule) : null,
      id
    ]
  );
  return rows[0] || null;
}

async function listAppointments({ search = '', doctorId = null, status = '', date = '' } = {}) {
  const conditions = [];
  const params = [];

  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(a.appointment_code ILIKE $${idx} OR a.token_no ILIKE $${idx} OR p.full_name ILIKE $${idx} OR p.patient_code ILIKE $${idx})`
    );
  }
  if (doctorId) {
    params.push(Number(doctorId));
    conditions.push(`a.doctor_id = $${params.length}`);
  }
  if (status && status !== 'All') {
    params.push(status);
    conditions.push(`a.status = $${params.length}`);
  }
  if (date) {
    params.push(date);
    conditions.push(`a.appointment_date = $${params.length}`);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT a.*, p.patient_code, p.full_name AS patient_name, p.age_years, p.gender,
            d.full_name AS doctor_name, d.consultation_room, dep.name AS department_name
     FROM appointments a
     JOIN patients p ON p.id = a.patient_id
     JOIN doctors d ON d.id = a.doctor_id
     JOIN departments dep ON dep.id = a.department_id
     ${where}
     ORDER BY a.appointment_date DESC, a.id ASC`,
    params
  );
  return rows;
}

async function createAppointment(data) {
  const doctor = await findDoctorById(data.doctorId);
  const prefix = (doctor?.department_name || 'G').charAt(0).toUpperCase();
  const countRes = await db.query(
    `SELECT COUNT(*)::int AS cnt FROM appointments WHERE doctor_id = $1 AND appointment_date = $2`,
    [data.doctorId, data.appointmentDate]
  );
  const seqRes = await db.query(`SELECT COALESCE(MAX(id), 0) + 2046 AS seq FROM appointments`);
  const code = `SLT-APT-${seqRes.rows[0].seq}`;
  const tokenNo = `${prefix}-${String(countRes.rows[0].cnt + 1).padStart(2, '0')}`;

  const { rows } = await db.query(
    `INSERT INTO appointments
      (appointment_code, token_no, patient_id, doctor_id, department_id, appointment_date, time_slot, visit_type, status, notes)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
     RETURNING *`,
    [
      code,
      tokenNo,
      data.patientId,
      data.doctorId,
      data.departmentId || doctor.department_id,
      data.appointmentDate,
      data.timeSlot,
      data.visitType || 'OPD Consultation',
      'Waiting',
      data.notes || null
    ]
  );
  return rows[0];
}

async function updateAppointment(id, data) {
  const { rows } = await db.query(
    `UPDATE appointments
     SET appointment_date = COALESCE($1, appointment_date),
         time_slot = COALESCE($2, time_slot),
         status = COALESCE($3, status),
         notes = COALESCE($4, notes),
         updated_at = NOW()
     WHERE id = $5
     RETURNING *`,
    [data.appointmentDate ?? null, data.timeSlot ?? null, data.status ?? null, data.notes ?? null, id]
  );
  return rows[0] || null;
}

async function listMedicalRecords({ search = '', departmentId = null, patientId = null } = {}) {
  const conditions = [];
  const params = [];

  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(m.emr_code ILIKE $${idx} OR p.full_name ILIKE $${idx} OR p.patient_code ILIKE $${idx} OR m.diagnosis ILIKE $${idx})`
    );
  }
  if (departmentId) {
    params.push(Number(departmentId));
    conditions.push(`d.department_id = $${params.length}`);
  }
  if (patientId) {
    params.push(Number(patientId));
    conditions.push(`m.patient_id = $${params.length}`);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT m.*, p.patient_code, p.full_name AS patient_name, p.allergies,
            d.full_name AS doctor_name, dep.name AS department_name
     FROM medical_records m
     JOIN patients p ON p.id = m.patient_id
     JOIN doctors d ON d.id = m.doctor_id
     JOIN departments dep ON dep.id = d.department_id
     ${where}
     ORDER BY m.visit_date DESC, m.id DESC`,
    params
  );
  return rows;
}

async function createMedicalRecord(data) {
  return db.withTransaction(async (client) => {
    const seqRes = await client.query(`SELECT COALESCE(MAX(id), 0) + 8043 AS seq FROM medical_records`);
    const emrCode = `SLT-EMR-${seqRes.rows[0].seq}`;
    const meds = Array.isArray(data.medications) ? data.medications : [];

    const { rows } = await client.query(
      `INSERT INTO medical_records
        (emr_code, patient_id, doctor_id, appointment_id, vitals, icd10_code, diagnosis, clinical_notes, medications, treatment_advice, status)
       VALUES ($1,$2,$3,$4,$5::jsonb,$6,$7,$8,$9::jsonb,$10,$11)
       RETURNING *`,
      [
        emrCode,
        data.patientId,
        data.doctorId,
        data.appointmentId || null,
        JSON.stringify(data.vitals || {}),
        data.icd10Code || null,
        data.diagnosis,
        data.clinicalNotes || null,
        JSON.stringify(meds),
        data.treatmentAdvice || null,
        meds.length > 0 ? 'Active Rx' : 'Completed'
      ]
    );

    // Automatically push prescription into Pharmacy queue when medications are prescribed
    if (meds.length > 0) {
      const rxSeq = await client.query(`SELECT COALESCE(MAX(id), 0) + 5043 AS seq FROM prescriptions`);
      const rxCode = `SLT-RX-${rxSeq.rows[0].seq}`;
      const totalAmt = meds.reduce((acc, item) => acc + Number(item.total || 0), 0);

      await client.query(
        `INSERT INTO prescriptions (rx_code, emr_id, patient_id, doctor_id, items, total_amount_lkr, status)
         VALUES ($1,$2,$3,$4,$5::jsonb,$6,'Ready to Dispense')`,
        [rxCode, rows[0].id, data.patientId, data.doctorId, JSON.stringify(meds), totalAmt]
      );
    }

    return rows[0];
  });
}

module.exports = {
  listDepartments,
  listDoctors,
  findDoctorById,
  createDoctor,
  updateDoctor,
  listAppointments,
  createAppointment,
  updateAppointment,
  listMedicalRecords,
  createMedicalRecord
};
