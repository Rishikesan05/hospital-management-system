const patientRepository = require('../repositories/patientRepository');
const clinicalRepository = require('../repositories/clinicalRepository');
const userRepository = require('../repositories/userRepository');
const { AppError } = require('../middleware/errorHandler');

// Patients & Admissions (PDF Section 3.2 & Section 1.2)
async function getPatients(query) {
  return patientRepository.listPatients(query);
}

async function getPatientDetails(id) {
  const patient = await patientRepository.findPatientById(id);
  if (!patient) throw new AppError(404, 'Patient not found.');
  const { history, documents } = await patientRepository.getPatientHistory(id);
  return { patient, history, documents };
}

async function registerPatient(data, actor) {
  if (!data.fullName || !data.gender || !data.phone) {
    throw new AppError(400, 'Full name, gender, and phone number are required.');
  }
  const created = await patientRepository.createPatient(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Registered new patient',
    recordRef: created.patient_code
  });
  return created;
}

async function updatePatient(id, data, actor) {
  const updated = await patientRepository.updatePatient(id, data);
  if (!updated) throw new AppError(404, 'Patient not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Updated patient information',
    recordRef: updated.patient_code
  });
  return updated;
}

async function uploadDocument(patientId, data, actor) {
  if (!data.fileName) throw new AppError(400, 'Document file name is required.');
  const doc = await patientRepository.addPatientDocument(patientId, data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Uploaded document (${data.fileName})`,
    recordRef: `PATIENT-${patientId}`
  });
  return doc;
}

async function getAdmissions() {
  return patientRepository.listAdmissions();
}

async function admitPatient(data, actor) {
  if (!data.patientId || !data.attendingDoctorId || !data.wardName || !data.bedNo) {
    throw new AppError(400, 'Patient, attending doctor, ward, and bed number are required.');
  }
  const admission = await patientRepository.createAdmission(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Admitted patient to ${data.wardName} ${data.bedNo}`,
    recordRef: admission.admission_code
  });
  return admission;
}

async function dischargePatient(id, actor) {
  const discharged = await patientRepository.dischargeAdmission(id);
  if (!discharged) throw new AppError(404, 'Admission record not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Discharged inpatient',
    recordRef: discharged.admission_code
  });
  return discharged;
}

// Doctors & Departments (PDF Section 3.3)
async function getDepartments() {
  return clinicalRepository.listDepartments();
}

async function getDoctors(query) {
  return clinicalRepository.listDoctors(query);
}

async function addDoctor(data, actor) {
  if (!data.fullName || !data.slmcNo || !data.specialization || !data.departmentId) {
    throw new AppError(400, 'Doctor name, SLMC number, specialization, and department are required.');
  }
  const doctor = await clinicalRepository.createDoctor(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Added doctor profile',
    recordRef: doctor.doctor_code
  });
  return doctor;
}

async function updateDoctor(id, data, actor) {
  const updated = await clinicalRepository.updateDoctor(id, data);
  if (!updated) throw new AppError(404, 'Doctor not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Updated doctor details or schedule',
    recordRef: updated.doctor_code
  });
  return updated;
}

// Appointments (PDF Section 3.4)
async function getAppointments(query) {
  return clinicalRepository.listAppointments(query);
}

async function bookAppointment(data, actor) {
  if (!data.patientId || !data.doctorId || !data.appointmentDate || !data.timeSlot) {
    throw new AppError(400, 'Patient, doctor, date, and time slot are required.');
  }
  const apt = await clinicalRepository.createAppointment(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Booked appointment (${apt.token_no})`,
    recordRef: apt.appointment_code
  });
  return apt;
}

async function updateAppointment(id, data, actor) {
  const updated = await clinicalRepository.updateAppointment(id, data);
  if (!updated) throw new AppError(404, 'Appointment not found.');
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: `Updated appointment status (${updated.status})`,
    recordRef: updated.appointment_code
  });
  return updated;
}

// EMR (PDF Section 3.5)
async function getMedicalRecords(query) {
  return clinicalRepository.listMedicalRecords(query);
}

async function saveMedicalRecord(data, actor) {
  if (!data.patientId || !data.doctorId || !data.diagnosis) {
    throw new AppError(400, 'Patient, attending doctor, and diagnosis are required.');
  }
  const emr = await clinicalRepository.createMedicalRecord(data);
  await userRepository.writeAuditLog({
    userId: actor.id,
    actorName: actor.fullName,
    actorRole: actor.role,
    action: 'Saved diagnosis & prescription',
    recordRef: emr.emr_code
  });
  return emr;
}

module.exports = {
  getPatients,
  getPatientDetails,
  registerPatient,
  updatePatient,
  uploadDocument,
  getAdmissions,
  admitPatient,
  dischargePatient,
  getDepartments,
  getDoctors,
  addDoctor,
  updateDoctor,
  getAppointments,
  bookAppointment,
  updateAppointment,
  getMedicalRecords,
  saveMedicalRecord
};
