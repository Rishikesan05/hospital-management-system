-- SLT Care - Hospital Management System
-- Seed Data matching the finalized 15-screen design suite
-- Default demo password for all seeded accounts: SltCare@2026 (hashed via pgcrypto bcrypt)

-- 1. Roles (7 PDF Section 2 User Roles + exact 10-module RBAC matrix)
INSERT INTO roles (name, description, permissions) VALUES
('Administrator',    'Full hospital administration, configuration, and audit access',
 '{"dashboard":true,"reports":true,"patients":true,"doctors":true,"appointments":true,"emr":true,"laboratory":true,"pharmacy":true,"billing":true,"staff":true}'::jsonb),
('Doctor',           'Clinical consultations, EMR diagnosis, prescriptions, and diagnostics',
 '{"dashboard":true,"reports":true,"patients":true,"doctors":false,"appointments":true,"emr":true,"laboratory":true,"pharmacy":true,"billing":false,"staff":false}'::jsonb),
('Nurse',            'Patient care, admissions, ward monitoring, and clinical records',
 '{"dashboard":true,"reports":false,"patients":true,"doctors":false,"appointments":true,"emr":true,"laboratory":true,"pharmacy":false,"billing":false,"staff":false}'::jsonb),
('Receptionist',     'Patient registration, doctor schedules, and appointment queue management',
 '{"dashboard":true,"reports":false,"patients":true,"doctors":true,"appointments":true,"emr":false,"laboratory":false,"pharmacy":false,"billing":true,"staff":false}'::jsonb),
('Laboratory Staff', 'Diagnostic test queue, sample collection, result entry, and reports',
 '{"dashboard":true,"reports":true,"patients":false,"doctors":false,"appointments":false,"emr":false,"laboratory":true,"pharmacy":false,"billing":false,"staff":false}'::jsonb),
('Pharmacist',       'Medicine inventory, prescription dispensing, stock, and expiry monitoring',
 '{"dashboard":true,"reports":true,"patients":false,"doctors":false,"appointments":false,"emr":false,"laboratory":false,"pharmacy":true,"billing":false,"staff":false}'::jsonb),
('Accountant',       'Hospital invoicing, payment collection, receipts, and financial reports',
 '{"dashboard":true,"reports":true,"patients":true,"doctors":false,"appointments":false,"emr":false,"laboratory":false,"pharmacy":false,"billing":true,"staff":false}'::jsonb)
ON CONFLICT (name) DO NOTHING;

-- 2. Departments
INSERT INTO departments (code, name, category, location) VALUES
('DEPT-01', 'General OPD',    'Clinical',       'Ground Floor - Wing A'),
('DEPT-02', 'Cardiology',     'Clinical',       'Ground Floor - Wing B'),
('DEPT-03', 'Pediatrics',     'Clinical',       'First Floor - Wing A'),
('DEPT-04', 'ENT Unit',       'Clinical',       'First Floor - Wing B'),
('DEPT-05', 'Orthopedics',    'Clinical',       'Second Floor - Wing A'),
('DEPT-06', 'Administration', 'Administration', 'Admin Block'),
('DEPT-07', 'Front Desk',     'Operations',     'Main Lobby'),
('DEPT-08', 'Laboratory',     'Diagnostics',    'Diagnostics Wing'),
('DEPT-09', 'Pharmacy',       'Operations',     'Ground Floor - East'),
('DEPT-10', 'Billing',        'Operations',     'Main Lobby - Counter 02'),
('DEPT-11', 'Ward 4A',        'Clinical',       'Fourth Floor - Wing A'),
('DEPT-12', 'ICU',            'Clinical',       'Third Floor - Critical Care')
ON CONFLICT (code) DO NOTHING;

-- 3. Employees
INSERT INTO employees (employee_code, full_name, nic, role_id, department_id, shift, phone, email, qualification, status) VALUES
('SLT-EMP-101', 'Rishikesan',        '200314205840', (SELECT id FROM roles WHERE name='Administrator'),    (SELECT id FROM departments WHERE code='DEPT-06'), '07:00 - 15:00', '+94 77 100 2001', 'rishikesan@sltcare.lk',        'B.Sc. Software Engineering', 'Active'),
('SLT-EMP-108', 'N. Wickramasinghe', '199064812045', (SELECT id FROM roles WHERE name='Receptionist'),     (SELECT id FROM departments WHERE code='DEPT-07'), '07:00 - 15:00', '+94 71 892 3401', 'n.wickramasinghe@sltcare.lk',  'Diploma in Hospital Admin',  'Active'),
('SLT-EMP-112', 'K. Jayasuriya',     '198831409210', (SELECT id FROM roles WHERE name='Laboratory Staff'), (SELECT id FROM departments WHERE code='DEPT-08'), '07:00 - 15:00', '+94 77 451 2201', 'k.jayasuriya@sltcare.lk',      'B.Sc. Medical Lab Science',  'Active'),
('SLT-EMP-115', 'P. Senanayake',     '199251803314', (SELECT id FROM roles WHERE name='Pharmacist'),       (SELECT id FROM departments WHERE code='DEPT-09'), '07:00 - 15:00', '+94 71 612 9084', 'p.senanayake@sltcare.lk',      'B.Pharm (SLMC Registered)',  'Active'),
('SLT-EMP-119', 'R. Dissanayake',    '199174201198', (SELECT id FROM roles WHERE name='Accountant'),       (SELECT id FROM departments WHERE code='DEPT-10'), '07:00 - 15:00', '+94 76 309 4411', 'r.dissanayake@sltcare.lk',     'B.B.A. Finance & Accounts',  'Active'),
('SLT-EMP-124', 'D. Rajapaksa',      '199682104432', (SELECT id FROM roles WHERE name='Nurse'),            (SELECT id FROM departments WHERE code='DEPT-11'), '07:00 - 15:00', '+94 71 540 3190', 'd.rajapaksa@sltcare.lk',       'B.Sc. Nursing (SLNC)',       'On Leave'),
('SLT-EMP-128', 'S. Perera',         '199351408821', (SELECT id FROM roles WHERE name='Nurse'),            (SELECT id FROM departments WHERE code='DEPT-12'), '07:00 - 15:00', '+94 77 884 1290', 's.perera@sltcare.lk',          'B.Sc. Critical Care Nursing','Active'),
('SLT-EMP-132', 'M. Fernando',       '199472206610', (SELECT id FROM roles WHERE name='Laboratory Staff'), (SELECT id FROM departments WHERE code='DEPT-08'), '07:00 - 15:00', '+94 75 901 4455', 'm.fernando@sltcare.lk',        'Diploma in MLT',             'Active')
ON CONFLICT (employee_code) DO NOTHING;

-- 4. Users (Demo password for all seeded users: SltCare@2026)
INSERT INTO users (username, password_hash, full_name, role_id, employee_id) VALUES
('rishikesan',     crypt('SltCare@2026', gen_salt('bf', 10)), 'Rishikesan',        (SELECT id FROM roles WHERE name='Administrator'),    (SELECT id FROM employees WHERE employee_code='SLT-EMP-101')),
('dr.wijesinghe',  crypt('SltCare@2026', gen_salt('bf', 10)), 'Dr. S. Wijesinghe', (SELECT id FROM roles WHERE name='Doctor'),           NULL),
('nurse.perera',   crypt('SltCare@2026', gen_salt('bf', 10)), 'S. Perera',         (SELECT id FROM roles WHERE name='Nurse'),            (SELECT id FROM employees WHERE employee_code='SLT-EMP-128')),
('recep.nimali',   crypt('SltCare@2026', gen_salt('bf', 10)), 'N. Wickramasinghe', (SELECT id FROM roles WHERE name='Receptionist'),     (SELECT id FROM employees WHERE employee_code='SLT-EMP-108')),
('lab.jayasuriya', crypt('SltCare@2026', gen_salt('bf', 10)), 'K. Jayasuriya',     (SELECT id FROM roles WHERE name='Laboratory Staff'), (SELECT id FROM employees WHERE employee_code='SLT-EMP-112')),
('pharm.senanayake',crypt('SltCare@2026',gen_salt('bf', 10)), 'P. Senanayake',     (SELECT id FROM roles WHERE name='Pharmacist'),       (SELECT id FROM employees WHERE employee_code='SLT-EMP-115')),
('acc.dissanayake',crypt('SltCare@2026', gen_salt('bf', 10)), 'R. Dissanayake',    (SELECT id FROM roles WHERE name='Accountant'),       (SELECT id FROM employees WHERE employee_code='SLT-EMP-119'))
ON CONFLICT (username) DO NOTHING;

-- 5. Doctors (8 seeded specialists matching Screen 4)
INSERT INTO doctors (doctor_code, user_id, full_name, slmc_no, qualification, specialization, department_id, consultation_room, consultation_fee, phone, email, duty_status, schedule) VALUES
('SLT-DOC-101', (SELECT id FROM users WHERE username='dr.wijesinghe'), 'Dr. S. Wijesinghe',     'SLMC-18422', 'MBBS, MD (Colombo), MRCP', 'Senior Cardiologist',    (SELECT id FROM departments WHERE code='DEPT-02'), 'Room 04', 3500.00, '+94 77 234 5678', 's.wijesinghe@sltcare.lk',     'On Duty',
 '[{"day":"Monday","hours":"08:30 AM - 12:15 PM","slotMins":15,"slots":15},{"day":"Wednesday","hours":"08:30 AM - 12:15 PM","slotMins":15,"slots":15},{"day":"Friday","hours":"02:00 PM - 05:00 PM","slotMins":15,"slots":12},{"day":"Saturday","hours":"09:00 AM - 12:00 PM","slotMins":15,"slots":12}]'::jsonb),
('SLT-DOC-102', NULL, 'Dr. A. Kumarasinghe',  'SLMC-21094', 'MBBS, DFM',                'Senior Physician',       (SELECT id FROM departments WHERE code='DEPT-01'), 'Room 01', 2000.00, '+94 77 312 8890', 'a.kumarasinghe@sltcare.lk',   'On Duty',
 '[{"day":"Monday","hours":"08:00 AM - 01:00 PM","slotMins":15,"slots":20},{"day":"Saturday","hours":"08:00 AM - 01:00 PM","slotMins":15,"slots":20}]'::jsonb),
('SLT-DOC-103', NULL, 'Dr. R. Fernando',      'SLMC-19305', 'MBBS, MD (Paediatrics)',   'Consultant Pediatrician',(SELECT id FROM departments WHERE code='DEPT-03'), 'Room 06', 2800.00, '+94 71 445 7821', 'r.fernando@sltcare.lk',       'On Duty',
 '[{"day":"Tuesday","hours":"09:00 AM - 12:00 PM","slotMins":15,"slots":12},{"day":"Saturday","hours":"09:00 AM - 12:00 PM","slotMins":15,"slots":12}]'::jsonb),
('SLT-DOC-104', NULL, 'Dr. K. Gunaratne',     'SLMC-17550', 'MBBS, MS (ENT)',           'ENT Surgeon',            (SELECT id FROM departments WHERE code='DEPT-04'), 'Room 08', 3000.00, '+94 77 908 1122', 'k.gunaratne@sltcare.lk',      'On Duty',
 '[{"day":"Thursday","hours":"09:00 AM - 11:30 AM","slotMins":15,"slots":10},{"day":"Saturday","hours":"09:00 AM - 11:30 AM","slotMins":15,"slots":10}]'::jsonb),
('SLT-DOC-105', NULL, 'Dr. M. Perera',        'SLMC-16890', 'MBBS, MS (Ortho)',         'Orthopedic Surgeon',     (SELECT id FROM departments WHERE code='DEPT-05'), 'Room 10', 3200.00, '+94 76 551 0099', 'm.perera@sltcare.lk',         'On Leave',
 '[{"day":"Sunday","hours":"09:30 AM - 12:30 PM","slotMins":15,"slots":12}]'::jsonb),
('SLT-DOC-106', NULL, 'Dr. N. Ratnayake',     'SLMC-20412', 'MBBS, MD (Cardiology)',    'Cardiologist',           (SELECT id FROM departments WHERE code='DEPT-02'), 'Room 05', 3500.00, '+94 71 220 9981', 'n.ratnayake@sltcare.lk',      'On Duty',  '[]'::jsonb),
('SLT-DOC-107', NULL, 'Dr. P. Jayawardena',   'SLMC-19881', 'MBBS',                     'Medical Officer',        (SELECT id FROM departments WHERE code='DEPT-01'), 'Room 02', 2000.00, '+94 77 664 3300', 'p.jayawardena@sltcare.lk',    'On Duty',  '[]'::jsonb),
('SLT-DOC-108', NULL, 'Dr. H. Wickramasinghe','SLMC-21770', 'MBBS, DCH',                'Pediatrician',           (SELECT id FROM departments WHERE code='DEPT-03'), 'Room 07', 2800.00, '+94 71 781 2244', 'h.wickramasinghe@sltcare.lk', 'On Duty',  '[]'::jsonb)
ON CONFLICT (doctor_code) DO NOTHING;

-- 6. Patients (8 core patients + Rohan Jayasinghe matching Screens 2-9)
INSERT INTO patients (patient_code, full_name, nic, date_of_birth, age_years, gender, blood_group, phone, emergency_contact, patient_status, address, allergies) VALUES
('SLT-P-1042', 'Nimali Jayawardena', '198654203182', '1986-05-14', 40, 'Female', 'O+',  '+94 71 458 9201', '+94 77 812 3300 (Spouse)', 'OPD',        'No. 42/B, Havelock Road, Colombo 05',    'Penicillin'),
('SLT-P-1043', 'Kavinda Perera',     '199145208811', '1991-03-22', 35, 'Male',   'B+',  '+94 77 319 4420', '+94 71 200 1122',          'OPD',        'No. 18, Galle Road, Dehiwala',           NULL),
('SLT-P-1044', 'Mahesh Bandara',     '197233104421', '1972-08-10', 54, 'Male',   'A+',  '+94 76 999 0011', '+94 77 540 9988',          'Ward 4A',    'No. 74, Kandy Road, Kadawatha',          NULL),
('SLT-P-1045', 'Tharushi Silva',     '201811204512', '2018-04-12',  8, 'Female', 'AB+', '+94 71 224 8810', '+94 71 224 8811 (Mother)', 'OPD',        'No. 12, Flower Road, Colombo 07',        NULL),
('SLT-P-1046', 'Mohamed Farook',     '196812305542', '1968-12-30', 58, 'Male',   'O-',  '+94 77 812 3309', '+94 77 812 3310',          'ICU Bed 03', 'No. 91, Dematagoda Road, Colombo 09',    NULL),
('SLT-P-1047', 'Samanthi De Silva',  '198922104490', '1989-07-08', 37, 'Female', 'A-',  '+94 71 604 1122', '+94 77 604 1123',          'OPD',        'No. 05, Park Street, Nugegoda',          NULL),
('SLT-P-1048', 'D. Wickramasinghe',  '198314502219', '1983-01-25', 43, 'Male',   'B-',  '+94 77 450 9812', '+94 71 450 9813',          'OPD',        'No. 33, Highlevel Road, Maharagama',     NULL),
('SLT-P-1051', 'Anura Senaviratne',  '196408213305', '1964-08-21', 62, 'Male',   'O+',  '+94 71 908 4412', '+94 77 908 4413',          'OPD',        'No. 102, Ward Place, Colombo 07',        NULL),
('SLT-P-1052', 'Rohan Jayasinghe',   '198011402198', '1980-11-14', 46, 'Male',   'A+',  '+94 77 219 6640', '+94 71 219 6641',          'OPD',        'No. 27, Duplication Road, Colombo 04',   NULL)
ON CONFLICT (patient_code) DO NOTHING;

-- 7. Appointments (8 rows matching Screens 2 & 5)
INSERT INTO appointments (appointment_code, token_no, patient_id, doctor_id, department_id, appointment_date, time_slot, visit_type, status, notes) VALUES
('SLT-APT-2038', 'G-01', (SELECT id FROM patients WHERE patient_code='SLT-P-1043'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), (SELECT id FROM departments WHERE code='DEPT-01'), '2026-11-21', '08:30 AM', 'OPD Consultation', 'Completed',       'Viral fever evaluation'),
('SLT-APT-2039', 'C-02', (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM departments WHERE code='DEPT-02'), '2026-11-21', '08:45 AM', 'Post-CABG Review', 'Completed',       'Routine cardiac ward review'),
('SLT-APT-2040', 'P-03', (SELECT id FROM patients WHERE patient_code='SLT-P-1045'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-103'), (SELECT id FROM departments WHERE code='DEPT-03'), '2026-11-21', '09:00 AM', 'Pediatric Clinic', 'In Consultation', 'Persistent cough and mild fever'),
('SLT-APT-2041', 'C-04', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM departments WHERE code='DEPT-02'), '2026-11-21', '09:15 AM', 'OPD Follow-up',    'Checked-In',      'Chest discomfort and ECG follow-up'),
('SLT-APT-2042', 'E-05', (SELECT id FROM patients WHERE patient_code='SLT-P-1048'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), (SELECT id FROM departments WHERE code='DEPT-04'), '2026-11-21', '09:30 AM', 'ENT Consultation', 'Waiting',         'Allergic rhinitis evaluation'),
('SLT-APT-2043', 'O-06', (SELECT id FROM patients WHERE patient_code='SLT-P-1047'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-105'), (SELECT id FROM departments WHERE code='DEPT-05'), '2026-11-22', '10:00 AM', 'Ortho Follow-up',  'Rescheduled',     'Lumbar strain review'),
('SLT-APT-2044', 'C-05', (SELECT id FROM patients WHERE patient_code='SLT-P-1051'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM departments WHERE code='DEPT-02'), '2026-11-21', '10:30 AM', 'ECG Review',       'Waiting',         'Essential hypertension review'),
('SLT-APT-2045', 'G-02', (SELECT id FROM patients WHERE patient_code='SLT-P-1052'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), (SELECT id FROM departments WHERE code='DEPT-01'), '2026-11-21', '10:45 AM', 'General Checkup',  'Waiting',         'Annual wellness check')
ON CONFLICT (appointment_code) DO NOTHING;

-- 8. Admissions (Synced with Screen 3 Admissions tab)
INSERT INTO admissions (admission_code, patient_id, attending_doctor, ward_name, bed_no, admit_date, daily_rate_lkr, status, notes) VALUES
('ADM-2026-410', (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), 'Ward 4A', 'Bed 12', '2026-11-19', 6000.00, 'Admitted',       'Post-CABG telemetry monitoring'),
('ADM-2026-408', (SELECT id FROM patients WHERE patient_code='SLT-P-1046'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), 'ICU',     'Bed 03', '2026-11-18', 13500.00,'Admitted (ICU)', 'Cardiac ICU observation')
ON CONFLICT (admission_code) DO NOTHING;

-- 9. Medical Records (EMR - 8 rows matching Screen 6)
INSERT INTO medical_records (emr_code, patient_id, doctor_id, appointment_id, visit_date, vitals, icd10_code, diagnosis, clinical_notes, medications, treatment_advice, status) VALUES
('SLT-EMR-8042', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM appointments WHERE appointment_code='SLT-APT-2041'), '2026-11-21',
 '{"bp":"128/82","pulse":"74 bpm","temp":"36.8 C","spo2":"99%","weight":"64 kg"}'::jsonb, 'I20.9', 'Stable Angina (I20.9)',
 'Exertional chest tightness for 3 days; resting 12-lead ECG reviewed.',
 '[{"name":"Atorvastatin 20mg","dosage":"0-0-1","days":30,"qty":30},{"name":"Amlodipine 5mg","dosage":"1-0-0","days":30,"qty":30},{"name":"Aspirin 75mg","dosage":"0-1-0","days":30,"qty":30}]'::jsonb,
 'Low-sodium cardiac diet; follow-up in 14 days.', 'Active Rx'),
('SLT-EMR-8041', (SELECT id FROM patients WHERE patient_code='SLT-P-1043'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), (SELECT id FROM appointments WHERE appointment_code='SLT-APT-2038'), '2026-11-21',
 '{"bp":"118/76","pulse":"82 bpm","temp":"38.1 C","spo2":"99%"}'::jsonb, 'B34.9', 'Acute Viral Fever (B34.9)',
 '2-day fever, body aches; dengue NS1 negative.',
 '[{"name":"Paracetamol 500mg","dosage":"1-1-1","days":5,"qty":15},{"name":"Oral Rehydration Salts","dosage":"1-0-1","days":3,"qty":6}]'::jsonb,
 'Hydration and rest; review if fever persists.', 'Dispensed'),
('SLT-EMR-8040', (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM appointments WHERE appointment_code='SLT-APT-2039'), '2026-11-21',
 '{"bp":"122/78","pulse":"70 bpm","temp":"36.6 C","spo2":"98%"}'::jsonb, 'Z95.1', 'Post-CABG Review (Z95.1)',
 'Surgical wound healing well; stable cardiac rhythm.',
 '[{"name":"Atorvastatin 20mg","dosage":"0-0-1","days":30,"qty":30},{"name":"Aspirin 75mg","dosage":"0-1-0","days":30,"qty":30}]'::jsonb,
 'Continue ward physiotherapy and cardiac rehabilitation.', 'Dispensed'),
('SLT-EMR-8039', (SELECT id FROM patients WHERE patient_code='SLT-P-1045'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-103'), (SELECT id FROM appointments WHERE appointment_code='SLT-APT-2040'), '2026-11-21',
 '{"temp":"37.6 C","spo2":"98%","weight":"26 kg"}'::jsonb, 'J20.9', 'Acute Bronchitis (J20.9)',
 'Productive cough; mild wheeze on auscultation.',
 '[{"name":"Salbutamol Syrup","dosage":"1-1-1","days":5,"qty":1},{"name":"Paracetamol Syrup","dosage":"SOS","days":5,"qty":1}]'::jsonb,
 'Warm fluids and steam inhalation.', 'Active Rx'),
('SLT-EMR-8038', (SELECT id FROM patients WHERE patient_code='SLT-P-1046'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), NULL, '2026-11-20',
 '{"bp":"130/84","pulse":"78 bpm"}'::jsonb, 'H66.9', 'Acute Otitis Media (H66.9)',
 'Earache resolved on follow-up.', '[]'::jsonb, 'Complete course of ear drops.', 'Completed'),
('SLT-EMR-8037', (SELECT id FROM patients WHERE patient_code='SLT-P-1047'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-105'), NULL, '2026-11-20',
 '{"bp":"120/80"}'::jsonb, 'M54.5', 'Lumbar Strain (M54.5)',
 'Lower back paraspinal tenderness.', '[]'::jsonb, 'Physiotherapy and ergonomic posture.', 'Completed'),
('SLT-EMR-8036', (SELECT id FROM patients WHERE patient_code='SLT-P-1048'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), NULL, '2026-11-20',
 '{"bp":"124/80"}'::jsonb, 'J30.4', 'Allergic Rhinitis (J30.4)',
 'Seasonal nasal congestion.', '[]'::jsonb, 'Avoid dust triggers; nasal saline.', 'Dispensed'),
('SLT-EMR-8035', (SELECT id FROM patients WHERE patient_code='SLT-P-1051'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), NULL, '2026-11-19',
 '{"bp":"136/86","pulse":"72 bpm"}'::jsonb, 'I10', 'Essential HTN (I10)',
 'Routine blood pressure check.', '[]'::jsonb, 'Continue antihypertensive regimen.', 'Completed'),
('SLT-EMR-7610', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), NULL, '2026-10-14',
 '{"bp":"144/92","pulse":"76 bpm"}'::jsonb, 'I10', 'Essential Hypertension (I10)',
 'Initiated Amlodipine 5mg OD.', '[{"name":"Amlodipine 5mg","dosage":"1-0-0","days":30,"qty":30}]'::jsonb,
 'Home BP log twice weekly.', 'Completed'),
('SLT-EMR-6892', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), NULL, '2026-08-03',
 '{"bp":"132/84","pulse":"96 bpm"}'::jsonb, 'K29.7', 'Acute Gastritis (K29.7)',
 'IV Pantoprazole 40mg + 6-hour observation.', '[]'::jsonb, 'Avoid NSAIDs and spicy food.', 'Completed')
ON CONFLICT (emr_code) DO NOTHING;

-- 10. Laboratory Tests (8 rows matching Screen 7)
INSERT INTO laboratory_tests (lab_code, patient_id, doctor_id, emr_id, test_name, category, fee_lkr, sample_code, status, results, verification_note, verified_by) VALUES
('SLT-LAB-4102', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8042'),
 'Lipid Profile & Troponin-I', 'Biochemistry', 4200.00, 'SMP-8824', 'Completed',
 '[{"parameter":"Total Cholesterol","value":"224 mg/dL","ref":"< 200 mg/dL","flag":"High"},{"parameter":"LDL Cholesterol","value":"142 mg/dL","ref":"< 100 mg/dL","flag":"High"},{"parameter":"Troponin-I","value":"0.01 ng/mL","ref":"< 0.04 ng/mL","flag":"Normal"}]'::jsonb,
 'Troponin-I normal. Mildly elevated LDL cholesterol noted.', (SELECT id FROM employees WHERE employee_code='SLT-EMP-112')),
('SLT-LAB-4101', (SELECT id FROM patients WHERE patient_code='SLT-P-1043'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8041'),
 'CBC & Dengue NS1', 'Hematology', 1200.00, 'SMP-8821', 'Completed',
 '[{"parameter":"WBC","value":"6.4 x10^9/L","ref":"4.0 - 11.0","flag":"Normal"},{"parameter":"Dengue NS1","value":"Negative","ref":"Negative","flag":"Normal"}]'::jsonb,
 'Normal counts; Dengue NS1 antigen negative.', (SELECT id FROM employees WHERE employee_code='SLT-EMP-112')),
('SLT-LAB-4100', (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8040'),
 'Renal Function & INR', 'Biochemistry', 2700.00, 'SMP-8818', 'Completed',
 '[{"parameter":"Serum Creatinine","value":"0.95 mg/dL","ref":"0.7 - 1.3","flag":"Normal"},{"parameter":"INR","value":"2.1","ref":"2.0 - 3.0","flag":"Normal"}]'::jsonb,
 'Within therapeutic target.', (SELECT id FROM employees WHERE employee_code='SLT-EMP-112')),
('SLT-LAB-4099', (SELECT id FROM patients WHERE patient_code='SLT-P-1045'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-103'), (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8039'),
 'CRP & Blood Culture', 'Microbiology', 1400.00, 'SMP-8826', 'In Analysis', '[]'::jsonb, NULL, NULL),
('SLT-LAB-4103', (SELECT id FROM patients WHERE patient_code='SLT-P-1047'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-105'), NULL,
 'Calcium & Vitamin D', 'Biochemistry', 3100.00, NULL, 'Pending Collection', '[]'::jsonb, NULL, NULL),
('SLT-LAB-4104', (SELECT id FROM patients WHERE patient_code='SLT-P-1048'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), NULL,
 'IgE & Throat Swab', 'Microbiology', 1800.00, NULL, 'Pending Collection', '[]'::jsonb, NULL, NULL),
('SLT-LAB-4098', (SELECT id FROM patients WHERE patient_code='SLT-P-1046'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), NULL,
 'ABG & Serum Electrolytes', 'Biochemistry', 2900.00, 'SMP-8814', 'Completed',
 '[{"parameter":"Serum Potassium","value":"4.1 mmol/L","ref":"3.5 - 5.1","flag":"Normal"}]'::jsonb, 'Electrolytes balanced.', (SELECT id FROM employees WHERE employee_code='SLT-EMP-112')),
('SLT-LAB-4097', (SELECT id FROM patients WHERE patient_code='SLT-P-1051'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), NULL,
 'HbA1c & Fasting Glucose', 'Biochemistry', 1950.00, 'SMP-8812', 'In Analysis', '[]'::jsonb, NULL, NULL)
ON CONFLICT (lab_code) DO NOTHING;

-- 11. Pharmacy Inventory (Matching Screens 2, 8 & 15)
INSERT INTO pharmacy (med_code, medicine_name, category, batch_no, unit_label, stock_qty, min_stock_level, expiry_date, unit_price_lkr) VALUES
('MED-101', 'Atorvastatin 20mg',       'Cardiac',          'B-AT2501', 'Tabs',  240, 200, '2027-08-31',   45.00),
('MED-102', 'Amlodipine 5mg',          'Antihypertensive', 'B-AM2504', 'Tabs',  310, 200, '2027-10-31',   25.00),
('MED-103', 'Aspirin 75mg',            'Cardiac',          'B-AS2503', 'Tabs',  450, 200, '2028-05-31',   15.00),
('MED-104', 'Paracetamol 500mg',       'Analgesic',        'B-PR2502', 'Tabs',  120, 500, '2027-09-30',    8.00),
('MED-105', 'Insulin Glargine 100 IU', 'Antidiabetic',     'B-IN2412', 'Vials',  18,  15, '2026-12-05', 4800.00),
('MED-106', 'Amoxicillin 500mg',       'Antibiotic',       'B-AX2508', 'Caps',   85, 300, '2027-11-30',   32.00),
('MED-107', 'Metformin 500mg',         'Antidiabetic',     'B-MF2411', 'Tabs',  340, 250, '2026-12-12',   18.00)
ON CONFLICT (med_code) DO NOTHING;

-- 12. Billing (8 Invoices matching Screen 9, Nimali = LKR 10,250.00)
INSERT INTO billing (invoice_no, patient_id, doctor_id, service_summary, line_items, gross_total_lkr, discount_lkr, net_total_lkr, paid_amount_lkr, status) VALUES
('INV-2026-9042', (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'),
 'Consultation · Lab · Pharmacy',
 '[{"category":"Consultation","description":"Consultation (Dr. S. Wijesinghe)","amount":3500},{"category":"Laboratory","description":"Laboratory (SLT-LAB-4102)","amount":4200},{"category":"Pharmacy","description":"Pharmacy (SLT-RX-5042)","amount":2550}]'::jsonb,
 10250.00, 0.00, 10250.00, 0.00, 'Pending'),
('INV-2026-9041', (SELECT id FROM patients WHERE patient_code='SLT-P-1043'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'),
 'Consultation · Lab · Pharmacy',
 '[{"category":"Consultation","description":"General OPD (Dr. A. Kumarasinghe)","amount":2000},{"category":"Laboratory","description":"CBC & Dengue NS1 (SLT-LAB-4101)","amount":1200},{"category":"Pharmacy","description":"Pharmacy (SLT-RX-5041)","amount":940}]'::jsonb,
 4140.00, 0.00, 4140.00, 4140.00, 'Paid'),
('INV-2026-9040', (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'),
 'Ward 4A · Consult · Lab · Rx',
 '[{"category":"Admission","description":"Ward 4A Stay (3 Days)","amount":18000},{"category":"Consultation","description":"Cardiology Consult","amount":3500},{"category":"Laboratory","description":"Renal Function & INR","amount":2700},{"category":"Pharmacy","description":"Cardiac Meds (SLT-RX-5040)","amount":4300}]'::jsonb,
 28500.00, 0.00, 28500.00, 28500.00, 'Paid'),
('INV-2026-9039', (SELECT id FROM patients WHERE patient_code='SLT-P-1045'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-103'),
 'Consultation · Lab · Pharmacy',
 '[{"category":"Consultation","description":"Pediatrics Consult","amount":2500},{"category":"Laboratory","description":"CRP & Blood Culture","amount":1400},{"category":"Pharmacy","description":"Pediatric Rx (SLT-RX-5039)","amount":1380}]'::jsonb,
 5280.00, 0.00, 5280.00, 1000.00, 'Partial'),
('INV-2026-9038', (SELECT id FROM patients WHERE patient_code='SLT-P-1046'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'),
 'ICU Bed 03 · Lab · Pharmacy',
 '[{"category":"Admission","description":"ICU Bed 03 (3 Days)","amount":40000},{"category":"Laboratory","description":"ABG & Serum Electrolytes","amount":2900},{"category":"Pharmacy","description":"ICU Meds (SLT-RX-5038)","amount":1850}]'::jsonb,
 44750.00, 0.00, 44750.00, 0.00, 'Pending'),
('INV-2026-9037', (SELECT id FROM patients WHERE patient_code='SLT-P-1047'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-105'),
 'Consultation · Pharmacy',
 '[{"category":"Consultation","description":"Orthopedics Consult","amount":3200},{"category":"Pharmacy","description":"Pharmacy (SLT-RX-5037)","amount":1620}]'::jsonb,
 4820.00, 0.00, 4820.00, 4820.00, 'Paid'),
('INV-2026-9036', (SELECT id FROM patients WHERE patient_code='SLT-P-1048'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'),
 'Consultation · Pharmacy',
 '[{"category":"Consultation","description":"ENT Consult","amount":3000},{"category":"Pharmacy","description":"Pharmacy (SLT-RX-5036)","amount":1190}]'::jsonb,
 4190.00, 0.00, 4190.00, 4190.00, 'Paid'),
('INV-2026-9035', (SELECT id FROM patients WHERE patient_code='SLT-P-1051'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'),
 'Consultation · Lab · Pharmacy',
 '[{"category":"Consultation","description":"Cardiology Consult","amount":3500},{"category":"Laboratory","description":"HbA1c & Fasting Glucose","amount":1950},{"category":"Pharmacy","description":"Pharmacy (SLT-RX-5035)","amount":2140}]'::jsonb,
 7590.00, 0.00, 7590.00, 0.00, 'Pending')
ON CONFLICT (invoice_no) DO NOTHING;

-- 13. Payments (Receipts matching Screen 9)
INSERT INTO payments (receipt_no, billing_id, amount_lkr, payment_method, reference_no, received_by) VALUES
('RCP-2026-441', (SELECT id FROM billing WHERE invoice_no='INV-2026-9040'), 28500.00, 'Card', 'POS-849201', (SELECT id FROM users WHERE username='acc.dissanayake')),
('RCP-2026-440', (SELECT id FROM billing WHERE invoice_no='INV-2026-9041'),  4140.00, 'Cash', 'CASH-01',    (SELECT id FROM users WHERE username='acc.dissanayake')),
('RCP-2026-439', (SELECT id FROM billing WHERE invoice_no='INV-2026-9037'),  4820.00, 'Cash', 'CASH-02',    (SELECT id FROM users WHERE username='acc.dissanayake')),
('RCP-2026-438', (SELECT id FROM billing WHERE invoice_no='INV-2026-9036'),  4190.00, 'Card', 'POS-849198', (SELECT id FROM users WHERE username='acc.dissanayake'))
ON CONFLICT (receipt_no) DO NOTHING;

-- Supporting Operational Seed Data
INSERT INTO patient_documents (patient_id, file_name, doc_category, uploaded_at) VALUES
((SELECT id FROM patients WHERE patient_code='SLT-P-1042'), 'Lipid_Profile_Lab4102.pdf', 'Lab Report',  '2026-11-21'),
((SELECT id FROM patients WHERE patient_code='SLT-P-1042'), 'ECG_Assessment_14Oct.pdf',  'Cardiology',  '2026-10-14');

INSERT INTO prescriptions (rx_code, emr_id, patient_id, doctor_id, billing_id, items, total_amount_lkr, status) VALUES
('SLT-RX-5042', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8042'), (SELECT id FROM patients WHERE patient_code='SLT-P-1042'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9042'),
 '[{"med_code":"MED-101","name":"Atorvastatin 20mg","qty":30,"total":1350},{"med_code":"MED-102","name":"Amlodipine 5mg","qty":30,"total":750},{"med_code":"MED-103","name":"Aspirin 75mg","qty":30,"total":450}]'::jsonb, 2550.00, 'Ready to Dispense'),
('SLT-RX-5041', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8041'), (SELECT id FROM patients WHERE patient_code='SLT-P-1043'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-102'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9041'),
 '[{"med_code":"MED-104","name":"Paracetamol 500mg","qty":15,"total":120}]'::jsonb, 940.00, 'Dispensed'),
('SLT-RX-5040', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8040'), (SELECT id FROM patients WHERE patient_code='SLT-P-1044'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9040'),
 '[{"med_code":"MED-101","name":"Atorvastatin 20mg","qty":30,"total":1350}]'::jsonb, 4300.00, 'Dispensed'),
('SLT-RX-5039', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8039'), (SELECT id FROM patients WHERE patient_code='SLT-P-1045'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-103'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9039'),
 '[{"med_code":"MED-104","name":"Paracetamol Syrup","qty":1,"total":1380}]'::jsonb, 1380.00, 'Ready to Dispense'),
('SLT-RX-5038', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8038'), (SELECT id FROM patients WHERE patient_code='SLT-P-1046'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9038'),
 '[]'::jsonb, 1850.00, 'Dispensed'),
('SLT-RX-5037', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8037'), (SELECT id FROM patients WHERE patient_code='SLT-P-1047'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-105'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9037'),
 '[]'::jsonb, 1620.00, 'Dispensed'),
('SLT-RX-5036', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8036'), (SELECT id FROM patients WHERE patient_code='SLT-P-1048'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-104'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9036'),
 '[]'::jsonb, 1190.00, 'Dispensed'),
('SLT-RX-5035', (SELECT id FROM medical_records WHERE emr_code='SLT-EMR-8035'), (SELECT id FROM patients WHERE patient_code='SLT-P-1051'), (SELECT id FROM doctors WHERE doctor_code='SLT-DOC-101'), (SELECT id FROM billing WHERE invoice_no='INV-2026-9035'),
 '[]'::jsonb, 2140.00, 'Ready to Dispense')
ON CONFLICT (rx_code) DO NOTHING;

INSERT INTO staff_attendance (employee_id, attendance_date, clock_in, status) VALUES
((SELECT id FROM employees WHERE employee_code='SLT-EMP-101'), '2026-11-21', '07:02', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-108'), '2026-11-21', '07:10', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-112'), '2026-11-21', '07:05', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-115'), '2026-11-21', '07:12', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-119'), '2026-11-21', '07:08', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-124'), '2026-11-21', NULL,    'On Leave'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-128'), '2026-11-21', '06:58', 'Present'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-132'), '2026-11-21', '07:14', 'Present')
ON CONFLICT (employee_id, attendance_date) DO NOTHING;

INSERT INTO leave_records (employee_id, leave_type, start_date, end_date, days_count, reason, status) VALUES
((SELECT id FROM employees WHERE employee_code='SLT-EMP-124'), 'Annual',  '2026-11-21', '2026-11-22', 2, 'Family commitment',       'Approved'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-128'), 'Medical', '2026-11-24', '2026-11-24', 1, 'Dental appointment',      'Pending'),
((SELECT id FROM employees WHERE employee_code='SLT-EMP-132'), 'Casual',  '2026-11-26', '2026-11-27', 2, 'Personal leave request',  'Pending');

INSERT INTO audit_logs (actor_name, actor_role, action, record_ref, status) VALUES
('Rishikesan',        'Administrator',    'Updated staff shift schedule',    'SLT-EMP-124', 'Recorded'),
('Dr. S. Wijesinghe', 'Doctor',           'Saved diagnosis & prescription',  'SLT-EMR-8042','Recorded'),
('K. Jayasuriya',     'Laboratory Staff', 'Published lab result report',     'SLT-LAB-4102','Recorded'),
('P. Senanayake',     'Pharmacist',       'Prepared prescription queue',     'SLT-RX-5042', 'Recorded');

INSERT INTO backup_logs (backup_type, snapshot_ref, status) VALUES
('Daily Incremental', 'BK-DAILY-20261121-0200',  'Verified'),
('Weekly Full',       'BK-WEEKLY-20261115-0300', 'Verified');
