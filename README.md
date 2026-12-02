<div align="center">

# SEEK

### Student Employment & Employer Connect

**A local campus-recruitment workspace that connects student applications, recruiter workflows, and placement-office oversight in one system.**

React + TypeScript on the client, Express + TypeScript and MySQL behind it.

[Get started](#getting-started) · [Explore the architecture](#how-it-works) · [Read the viva guide](docs/explanation_for_viva.md)

</div>

<br />

| [Student workspace](docs/screenshots/student-desktop.png) | [Placement-office workspace](docs/screenshots/03_admin_dashboard.png) |
| :---: | :---: |
| ![Student dashboard showing opportunities, applications, an interview, and profile status](docs/screenshots/student-desktop.png) | ![Placement dashboard showing recruiter approval and placement analytics](docs/screenshots/03_admin_dashboard.png) |

> **Local academic project.** SEEK is designed to run on a configured computer or private development environment. It is not a hosted service or a claim of production readiness.

## Navigate

[Experience](#the-placement-experience) · [How it works](#how-it-works) · [Architecture](#architecture) · [Getting started](#getting-started) · [Verification and boundaries](#verification-and-boundaries) · [Documentation](#documentation)

## The placement experience

SEEK supports the people involved in a campus placement season without giving every role the same controls.

| Portal | What the user does | Outcome |
| --- | --- | --- |
| **Student** | Completes an academic profile, discovers eligible jobs, applies, follows interview stages, and responds to offers. | A single view of their placement journey and next action. |
| **Recruiter** | Registers for approval, maintains a company profile, creates drives and jobs, reviews applicants, schedules interviews, and issues offers. | A controlled hiring workflow for campus roles. |
| **Placement office** | Approves or suspends recruiters, manages students and branches, monitors drives and jobs, and reviews analytics and audit activity. | Operational oversight of the placement season. |

The central journey is: **profile → eligibility → application → shortlist → interview → selection → offer → acceptance**.

## How it works

```mermaid
flowchart LR
  S[Student profile] --> E{Eligible for job?}
  R[Approved recruiter] --> D[Create drive and job]
  D --> E
  E -->|Yes| A[Application]
  E -->|No| X[Explain eligibility issue]
  A --> P[Recruiter review]
  P --> I[Interview rounds]
  I --> O[Offer]
  O --> C[Student accepts or declines]
  A --> M[Placement-office reporting]
  C --> M
```

Eligibility is evaluated on the server when a student applies. The implemented checks include a resume URL, CGPA, backlog limit, branch mapping, graduation year, job and drive status, deadline, prior application, and the single accepted-offer policy. An ineligible result is explained rather than silently accepted.

<details>
<summary><strong>Workflow rules implemented in the application</strong></summary>

- Public registration creates student or recruiter accounts only. Recruiters begin pending until an administrator approves them.
- An application moves through controlled stages: `applied → shortlisted/rejected`, `shortlisted → interview/selected/rejected`, and `interview → selected/rejected`.
- Recruiters can issue an offer only for a selected application. A student can accept or decline before the response deadline.
- A student with an accepted offer cannot submit a new application. Database constraints and transactions back up these rules.
- Jobs with applications preserve their terms; a recruiter closes the role and creates a replacement instead of rewriting historical conditions.

</details>

## Architecture

```mermaid
flowchart LR
  UI[React + Vite frontend] -->|/api requests| API[Express API]
  API --> G[Authentication, role checks, ownership checks]
  G --> V[Zod validation and placement rules]
  V --> Q[Parameterized mysql2 queries and transactions]
  Q --> DB[(MySQL / InnoDB)]
  API -->|production build| UI
```

| Component | Responsibility |
| --- | --- |
| `frontend/` | React 19 user interface, React Router portal routes, API client, views, shared UI, and the Vite development server. |
| `backend/src/app.ts` | Express routes for authentication, profiles, jobs, drives, applications, interviews, offers, and administration. |
| `backend/src/domain.ts` | Pure placement rules, including eligibility and permitted application-stage transitions. |
| `backend/src/validators.ts` | Zod input validation for public API payloads. |
| `backend/src/database/` | MySQL connection helpers, schema migration, seed data, and administrator-creation command. |
| `tests/` | Database-independent domain tests and an opt-in integration test suite for an isolated test database. |

The browser never connects directly to MySQL. After sign-in, SEEK stores a one-hour signed session in an `HttpOnly`, `SameSite=Lax` cookie. The API checks the account status and token version for authenticated requests. It also applies security headers, authentication rate limiting, parameterized SQL, request-origin checks for writes, and no-store API responses. These are implemented controls, not an independent security audit.

<details>
<summary><strong>Data model at a glance</strong></summary>

The MySQL schema contains twelve related tables: `users`, `students`, `recruiters`, `companies`, `branches`, `placement_drives`, `jobs`, `job_branches`, `applications`, `interviews`, `offers`, and `audit_logs`.

- A student profile belongs to one user and one branch.
- A recruiter belongs to a company; companies own placement drives; drives contain jobs.
- Applications join students to jobs. Interviews and an optional offer belong to an application.
- `job_branches` provides the many-to-many branch eligibility mapping; no mapping means the job is open to all branches.
- Unique constraints protect duplicate emails, enrollments, applications, interview rounds, and offers. Foreign-key relations preserve recruitment history.

See [project details](docs/project_details.md) for the ER diagram, API map, analytics definitions, and fuller rule descriptions.

</details>

## Getting started

### On the prepared local computer

Open the project root and double-click [`Start-SEEK.cmd`](Start-SEEK.cmd). It starts the prepared local MySQL workspace and the built app, then visit:

```text
http://127.0.0.1:3001
```

The prepared demonstration accounts are:

| Role | Email | Password |
| --- | --- | --- |
| Student | `student@seek.test` | `SeekCampus2027!` |
| Recruiter | `recruiter@seek.test` | `SeekCampus2027!` |
| Administrator | `admin@seek.test` | `SeekCampus2027!` |

These are fictional local demonstration accounts. They are not real credentials.

### Clean setup on another computer

**Prerequisites:** Node.js 22.13 or later, MySQL 8.0.16 or later (MySQL 8.4 LTS was used during verification), and an empty MySQL database.

1. Create a database and scoped user in MySQL. Exact SQL is available in [the setup guide](docs/setup.md#clean-setup-on-another-computer).
2. Copy `backend/.env.example` to `backend/.env` and set the database values, `JWT_SECRET`, and `SEED_PASSWORD`. Keep `.env` private.
3. From the repository root, install, initialize, build, and run:

```sh
npm ci
npm run db:migrate
npm run db:seed
npm run build
npm start
```

4. Open `http://localhost:3001` and sign in using a seed account and the `SEED_PASSWORD` you selected.

For hot-reload development, use:

```sh
npm run dev
```

Then open `http://localhost:5173`. The Vite development server proxies API requests to Express on port 3001.

> On Windows PowerShell, use `npm.cmd` in place of `npm` if script execution blocks `npm.ps1`.

<details>
<summary><strong>Optional local MySQL with Docker</strong></summary>

If Docker is already installed, set `DB_PASSWORD` and `MYSQL_ROOT_PASSWORD` in your shell, then run:

```sh
docker compose up -d mysql
```

Set the same `DB_PASSWORD` in `backend/.env`. Docker starts only the MySQL service; the SEEK application still runs through the Node commands above. This optional path is included in the repository but was not part of the recorded verification.

</details>

## Verification and boundaries

### Commands

| Purpose | Command | Notes |
| --- | --- | --- |
| Build backend and frontend | `npm run build` | Produces the Express and Vite build output. |
| Run local application | `npm start` | Starts the built Express application on the configured port. |
| Run domain tests | `npm test` | Tests business rules without a database. |
| Run integration tests | `npm run test:integration` | Requires a separately configured database whose name ends in `_test`. |

For integration testing, first run migrations and seeds against a dedicated database such as `seek_test`; never point the test run at a database containing valuable records. The complete commands and safeguards are in [the setup guide](docs/setup.md#testing).

### Boundaries

- SEEK is a local academic application, not a multi-university or public hosted service.
- It does not include password recovery, email verification, notifications, resume file storage, AI ranking, payments, or external HR integrations.
- Academic fields are self-declared. A real campus deployment would require a verification process.
- Before using real data, replace demo accounts and secrets, use a fresh database, and separately configure HTTPS, production cookies, a precise allowed origin, backups, and deployment access.

## Documentation

| Resource | Use it for |
| --- | --- |
| [Setup and troubleshooting](docs/setup.md) | Environment setup, MySQL configuration, local launcher details, tests, and common issues. |
| [Project details](docs/project_details.md) | Schema, workflows, REST API map, analytics definitions, and design decisions. |
| [Viva preparation](docs/explanation_for_viva.md) | Suggested demonstration order and questions for project evaluation. |
| [SQL examples](docs/queries.sql) | Example queries for explaining the database during a viva. |
| [Interactive architecture guide](SEEK-Architecture-Viva.html) | Clickable offline explanation of the system pipeline and project phases. |
| [Design system](DESIGN.md) | Implemented visual tokens, layout rules, and component behavior. |

Start with [the setup guide](docs/setup.md) to run SEEK, then use [the viva guide](docs/explanation_for_viva.md) to walk through a complete student, recruiter, and administrator demonstration.
