# SLTCARE - Hospital Management System

Enterprise Hospital Management System developed for the **Sri Lanka Telecom (SLT) Digital Platforms Development Section** software engineering internship assignment.

## Architecture

Follows a 4-layer architecture:

1. **Presentation Layer (`client/`)** - Flutter Web application implementing all 15 responsive desktop & tablet views.
2. **Application Layer (`server/src/routes`, `server/src/controllers`)** - Express.js REST API with JWT authentication, 15-minute session timeout enforcement, and 7-role RBAC authorization.
3. **Business Logic Layer (`server/src/services`)** - Clinical, diagnostic, pharmacy, billing, staff, reporting, and audit workflows.
4. **Database Layer (`database/`, `server/src/repositories`)** - PostgreSQL relational schema with all 13 core HMS modules (`roles`, `users`, `departments`, `employees`, `doctors`, `patients`, `appointments`, `admissions`, `medical_records`, `laboratory_tests`, `pharmacy`, `billing`, `payments`) and supporting operational tables.

## User Roles (RBAC)

- Administrator (`rishikesan`)
- Doctor (`dr.wijesinghe`)
- Nurse (`nurse.perera`)
- Receptionist (`recep.nimali`)
- Laboratory Staff (`lab.jayasuriya`)
- Pharmacist (`pharm.senanayake`)
- Accountant (`acc.dissanayake`)

Seeded demo password for all accounts: `SltCare@2026`

## Local Setup

### 1. Database (PostgreSQL / Supabase)

Run `database/schema.sql` followed by `database/seed.sql`, or configure `server/.env` and run:

```bash
cd server
npm install
npm run db:init
```

### 2. Backend API

```bash
cd server
npm run dev
```

API runs on `http://localhost:4000/api` (`GET /api/health`).

### 3. Flutter Web Client

```bash
cd client
flutter pub get
flutter run -d chrome
```

For production build (served directly by Express at `/`):

```bash
cd client
flutter build web --release
```
