const db = require('../config/db');

async function listPatients({ search = '', category = '' } = {}) {
  const conditions = [];
  const params = [];

  if (search) {
    params.push(`%${search}%`);
    const idx = params.length;
    conditions.push(
      `(patient_code ILIKE $${idx} OR full_name ILIKE $${idx} OR nic ILIKE $${idx} OR phone ILIKE $${idx})`
    );
  }

  if (category && category !== 'All') {
    if (category === 'OPD') {
      conditions.push(`patient_status = 'OPD'`);
    } else if (category === 'Admitted') {
      conditions.push(`patient_status <> 'OPD'`);
    } else {
      params.push(category);
      conditions.push(`patient_status = $${params.length}`);
    }
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const { rows } = await db.query(
    `SELECT * FROM patients ${where} ORDER BY id ASC`,
    params
  );
  return rows;
}

async function findPatientById(id) {
  const { rows } = await db.query(`SELECT * FROM patients WHERE id = $1`, [id]);
  return rows[0] || null;
}

async function nextPatientCode() {
  const { rows } = await db.query(`SELECT COALESCE(MAX(id), 1052) + 1042 AS seq FROM patients`);
  return `SLT-P-${rows[0].seq}`;
}

async function createPatient(data) {
  const code = data.patientCode || (await nextPatientCode());
  const { rows } = await db.query(
    `INSERT INTO patients
      (patient_code, full_name, nic, date_of_birth, age_years, gender, blood_group, phone, emergency_contact, patient_status, address, allergies)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)
     RETURNING *`,
    [
      code,
      data.fullName,
      data.nic || null,
      data.dateOfBirth || null,
      data.ageYears || null,
      data.gender,
      data.bloodGroup || null,
      data.phone,
      data.emergencyContact || null,
      data.patientStatus || 'OPD',
      data.address || null,
      data.allergies || null
    ]
  );
  return rows[0];
}

async function updatePatient(id, data) {
  const { rows } = await db.query(
    `UPDATE patients
     SET full_name = COALESCE($1, full_name),
         nic = COALESCE($2, nic),
         age_years = COALESCE($3, age_years),
         gender = COALESCE($4, gender),
         blood_group = COALESCE($5, blood_group),
         phone = COALESCE($6, phone),
         emergency_contact = COALESCE($7, emergency_contact),
         patient_status = COALESCE($8, patient_status),
         address = COALESCE($9, address),
         allergies = $10,
         updated_at = NOW()
     WHERE id = $11
     RETURNING *`,
    [
      data.fullName ?? null,
      data.nic ?? null,
      data.ageYears ?? null,
      data.gender ?? null,
      data.bloodGroup ?? null,
      data.phone ?? null,
      data.emergencyContact ?? null,
      data.patientStatus ?? null,
      data.address ?? null,
      data.allergies !== undefined ? data.allergies : null,
      id
    ]
  );
  return rows[0] || null;
}

async function getPatientHistory(patientId) {
  const [emrRes, docRes] = await Promise.all([
    db.query(
      `SELECT m.id, m.emr_code, m.visit_date, m.diagnosis, m.clinical_notes, m.medications, m.status,
              d.full_name AS doctor_name, dep.name AS department_name
       FROM medical_records m
       JOIN doctors d ON d.id = m.doctor_id
       JOIN departments dep ON dep.id = d.department_id
       WHERE m.patient_id = $1
       ORDER BY m.visit_date DESC, m.id DESC`,
      [patientId]
    ),
    db.query(
      `SELECT id, file_name, doc_category, file_url, uploaded_at
       FROM patient_documents
       WHERE patient_id = $1
       ORDER BY uploaded_at DESC, id DESC`,
      [patientId]
    )
  ]);

  return { history: emrRes.rows, documents: docRes.rows };
}

async function addPatientDocument(patientId, { fileName, docCategory, fileUrl }) {
  const { rows } = await db.query(
    `INSERT INTO patient_documents (patient_id, file_name, doc_category, file_url)
     VALUES ($1, $2, $3, $4)
     RETURNING *`,
    [patientId, fileName, docCategory || 'Lab Report', fileUrl || null]
  );
  return rows[0];
}

async function listAdmissions() {
  const { rows } = await db.query(
    `SELECT a.*, p.patient_code, p.full_name AS patient_name, d.full_name AS doctor_name
     FROM admissions a
     JOIN patients p ON p.id = a.patient_id
     JOIN doctors d ON d.id = a.attending_doctor
     ORDER BY a.admit_date DESC, a.id DESC`
  );
  return rows;
}

async function createAdmission(data) {
  return db.withTransaction(async (client) => {
    const seqRes = await client.query(`SELECT COALESCE(MAX(id), 0) + 411 AS seq FROM admissions`);
    const code = `ADM-2026-${seqRes.rows[0].seq}`;
    const status = data.wardName.toUpperCase().includes('ICU') ? 'Admitted (ICU)' : 'Admitted';
    const patientStatus = `${data.wardName} ${data.bedNo}`.trim();

    const { rows } = await client.query(
      `INSERT INTO admissions (admission_code, patient_id, attending_doctor, ward_name, bed_no, daily_rate_lkr, status, notes)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8)
       RETURNING *`,
      [
        code,
        data.patientId,
        data.attendingDoctorId,
        data.wardName,
        data.bedNo,
        data.dailyRateLkr || 6500.0,
        status,
        data.notes || null
      ]
    );

    await client.query(
      `UPDATE patients SET patient_status = $1, updated_at = NOW() WHERE id = $2`,
      [patientStatus, data.patientId]
    );

    return rows[0];
  });
}

async function dischargeAdmission(admissionId) {
  return db.withTransaction(async (client) => {
    const { rows } = await client.query(
      `UPDATE admissions
       SET status = 'Discharged', discharge_date = CURRENT_DATE, updated_at = NOW()
       WHERE id = $1
       RETURNING *`,
      [admissionId]
    );
    if (!rows[0]) return null;

    await client.query(
      `UPDATE patients SET patient_status = 'OPD', updated_at = NOW() WHERE id = $1`,
      [rows[0].patient_id]
    );

    return rows[0];
  });
}

module.exports = {
  listPatients,
  findPatientById,
  createPatient,
  updatePatient,
  getPatientHistory,
  addPatientDocument,
  listAdmissions,
  createAdmission,
  dischargeAdmission
};
