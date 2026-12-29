# SLTCARE - Hospital Management System

[![Live Demo](https://img.shields.io/badge/Live_App-sltcare.rishiware.com-0055A5?style=for-the-badge&logo=googlechrome&logoColor=white)](https://sltcare.rishiware.com)
[![Flutter](https://img.shields.io/badge/Flutter_Web-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![Express](https://img.shields.io/badge/Express.js-000000?style=for-the-badge&logo=express&logoColor=white)](https://expressjs.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Render](https://img.shields.io/badge/Render-46E3B7?style=for-the-badge&logo=render&logoColor=black)](https://render.com)
[![License: CC BY-NC-ND 4.0](https://img.shields.io/badge/License-CC_BY--NC--ND_4.0-lightgrey.svg?style=for-the-badge)](https://creativecommons.org/licenses/by-nc-nd/4.0/)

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
