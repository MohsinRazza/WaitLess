# WaitLess — Project Specification (extracted)

Source: `Documentation.pdf` (SRS + Design) and `WaitLess_FYP Final Proposal.pdf`.
This file keeps only **functional scope, rules and data model**. UI/visual design from the docs is intentionally **not** followed.

## 1. Product

AI-assisted hospital OPD queue & appointment system. Patients get a digital token, see patients ahead and a **predicted consultation time + waiting duration (ETA)** that updates live on every queue event, with the **reason** for the change.

| Client | Users | Tech |
|---|---|---|
| Mobile app | Patient | Flutter (Android 10+) |
| Web portal | Doctor, Admin / Reception | Next.js |
| Backend | — | Spring Boot (REST + WebSockets), PostgreSQL |
| AI engine | — (called only by backend) | Python, FastAPI, scikit-learn, XGBoost |
| Push | — | Firebase Cloud Messaging |
| Deploy | — | Docker |

**Out of scope:** video consultation, AI diagnosis/triage (priority is decided by staff only), medicine ordering/payments, ERP/government integration, SMS/WhatsApp, maps.

## 2. Modules

| Module | Functions |
|---|---|
| Accounts | Registration, login, profile, visit history, role-based access |
| Booking | Hospital → department → doctor selection; book / reschedule / cancel; predicted wait before confirm |
| Queue | Digital token, live position, doctor queue control, mark absent, emergency priority |
| AI prediction | Consultation-time, ETA, no-show (simulated training data) |
| Communication | Real-time updates, push notifications, reminders |
| Prescription | Digital prescription, versioned revisions by treating doctor only, follow-up requests |
| Administration | Hospitals, departments, doctors, patients, appointments; reports, MAE/RMSE, what-if simulation |

## 3. Functional requirements

| ID | The system shall… | Priority |
|---|---|---|
| FR-01 | Register a patient (name, phone, email, password) | High |
| FR-02 | Authenticate and restrict by role (Patient, Doctor, Admin/Reception) | High |
| FR-03 | Patient updates profile and views visit history | Medium |
| FR-04 | Patient selects hospital, department, doctor | High |
| FR-05 | Patient books, reschedules, cancels an appointment | High |
| FR-06 | Show predicted waiting time before booking is confirmed | High |
| FR-07 | Generate a unique digital token for a doctor's queue on a given day | High |
| FR-08 | Separate queue per doctor, at least six departments | High |
| FR-09 | Show current token, patient's token, number ahead | High |
| FR-10 | Predict consultation duration for each queued patient | High |
| FR-11 | Show predicted consultation time and waiting duration | High |
| FR-12 | Recalculate ETAs after any queue event and show the reason | High |
| FR-13 | Doctor views queue; call, start, complete consultations | High |
| FR-14 | Store actual duration of every completed consultation | High |
| FR-15 | Doctor/staff marks a patient absent | Medium |
| FR-16 | Authorised staff insert an emergency/priority patient (reason required) | High |
| FR-17 | Notify at 10 ahead, 3 ahead, and "please reach the hospital" | High |
| FR-18 | Appointment reminders | Medium |
| FR-19 | Flag appointments with high no-show risk | Medium |
| FR-20 | Doctor creates a digital prescription after consultation | Medium |
| FR-21 | Only treating doctor revises a prescription; every dated version kept | Medium |
| FR-22 | Patient views/downloads current and past prescriptions | Medium |
| FR-23 | Patient sends follow-up (side effects / refill) | Medium |
| FR-24 | Admin manages doctors and departments (and hospitals, DA-05) | High |
| FR-25 | Admin/reception manage patient & appointment records | High |
| FR-26 | Reports: waiting time, patient flow, doctor daily stats | Medium |
| FR-27 | Predicted vs actual with MAE and RMSE | Medium |
| FR-28 | What-if simulation (e.g. add a doctor, change arrival rate) | Low |

## 4. Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | Affected ETAs refreshed within **5 s** of a queue event |
| NFR-02 | Consultation-time **MAE ≤ 3 min** on test set |
| NFR-03 | 95% of API requests < 2 s at 100 concurrent users |
| NFR-04 | Salted password hashes; HTTPS |
| NFR-05 | RBAC on all data; only treating doctor modifies a prescription |
| NFR-06 | Book + get token in ≤ 5 taps from booking screen |
| NFR-07 | After reconnect, latest queue state within 10 s; no duplicate tokens |
| NFR-08 | ≥ 99% availability during evaluation hours |
| NFR-09 | Android 10+; Chrome, Edge, Firefox |
| NFR-10 | Dockerised services, version-controlled |
| NFR-11 | Audit who/when for priority insertions and prescription changes |

## 5. Design assumptions (DA)

- **DA-01** Every token belongs to one appointment; a same-day token request = appointment for today.
- **DA-02** Patient checks in on the appointment day; same-day booking is auto checked-in.
- **DA-03** Skipped patient may rejoin while session is open; otherwise appointment → No-Show.
- **DA-04** Each doctor belongs to one department and has one queue per session date.
- **DA-05** Admin can add/edit hospitals.
- **DA-06** If AI engine is unavailable, use the doctor's average consultation time (labelled as fallback).

## 6. Domain model

| Entity | Key attributes |
|---|---|
| User (abstract) → Patient, Doctor, Admin | name, email, phone, passwordHash, role |
| Patient | dateOfBirth |
| Doctor | specialization, avgConsultMinutes, available, department |
| Admin | role (ADMIN / RECEPTION), hospital |
| Hospital | name, address |
| Department | name, hospital |
| Appointment | patient, doctor, scheduledAt, status |
| Queue | doctor, sessionDate (one per doctor per date) |
| QueueToken | queue, appointment, number, status, priority, priorityReason, issuedAt |
| WaitingTimePrediction | token, consultMinutes, predictedStart, waitMinutes, changeReason, modelVersion, createdAt, fallback |
| ConsultationRecord | appointment, startedAt, endedAt (→ training data) |
| Notification | user, type, message, sentAt, read |
| Prescription | appointment, doctor, patient, version, status (CURRENT / REPLACED), createdAt |
| PrescriptionItem | medicine, dosage, frequency, duration (+ notes on prescription) |
| FollowUpRequest | prescription, message, status, sentAt |

Relationships: Hospital 1–1..* Department · Department 1–0..* Doctor · Hospital 1–1..* Admin · Patient 1–0..* Appointment · Doctor 1–0..* Appointment · Doctor 1–0..* Queue · Queue 1–0..* QueueToken · Appointment 1–0..1 QueueToken · QueueToken 1–0..* WaitingTimePrediction · Patient 1–0..* Notification · Appointment 1–0..1 ConsultationRecord · Appointment 1–0..* Prescription · Prescription 1–1..* PrescriptionItem · Prescription 1–0..* FollowUpRequest.

## 7. State machines

### Appointment
`REQUESTED → CONFIRMED → CHECKED_IN → WAITING → IN_CONSULTATION → COMPLETED`

| From | Event | Guard | To |
|---|---|---|---|
| — | book() | | REQUESTED |
| REQUESTED | confirm() | slot available | CONFIRMED |
| REQUESTED | cancel() | slot unavailable | CANCELLED |
| CONFIRMED | reschedule() | new slot free | CONFIRMED |
| CONFIRMED | checkIn() | appointment day | CHECKED_IN |
| CONFIRMED | cancel() | | CANCELLED |
| CONFIRMED | markNoShow() | slot passed | NO_SHOW |
| CHECKED_IN | joinQueue() | token activated | WAITING |
| CHECKED_IN | cancel() | | CANCELLED |
| WAITING | startConsultation() | token CALLED | IN_CONSULTATION |
| WAITING | cancel() | token WAITING | CANCELLED |
| WAITING | markNoShow() | session closed | NO_SHOW |
| IN_CONSULTATION | complete() | | COMPLETED |

Final: COMPLETED, CANCELLED, NO_SHOW. No cancel once token is called.

### QueueToken
| From | Event | Guard | To |
|---|---|---|---|
| — | issueToken() | | GENERATED |
| GENERATED | activate() | checked in | WAITING |
| GENERATED | cancel() | | CANCELLED |
| WAITING | call() | next in queue (priority first) | CALLED |
| WAITING | cancel() | | CANCELLED |
| CALLED | start() | patient present | IN_SERVICE |
| CALLED | skip() | patient absent | SKIPPED |
| SKIPPED | rejoin() | session open | WAITING |
| SKIPPED | cancel() | session closed | CANCELLED |
| IN_SERVICE | complete() | | COMPLETED |

`closeSession()` cancels skipped tokens and marks their appointments NO_SHOW.

## 8. Key flows

- **Booking (SD3):** check slot + save in one transaction (no double booking) → Appointment CONFIRMED → issue token (GENERATED) → if today: checkIn, activate (WAITING), joinQueue.
- **ETA (SD4):** `ETA = now + remaining(current consultation) + Σ predicted(patients ahead)`. AI engine per patient; fallback to doctor average. Save prediction.
- **Live update (SD5):** on complete / absent / rejoin / emergency → recalculate → publish over WebSocket → check notification milestones. Disconnected clients fetch status on reconnect.
- **Doctor queue (SD6):** callNext (priority first) → start → complete → store ConsultationRecord; or markAbsent → SKIPPED.
- **Admin (SD7):** doctor deactivation blocked while active queue; appointment change notifies patient; emergency insert requires reason + audit entry.
- **Notifications (SD8):** each milestone sent once; saved in-app even if FCM fails; markRead.
- **Prescription (SD9):** create v1 → notify; follow-up request; revise only by treating doctor → new version, old kept as REPLACED → notify.

## 9. AI method

- **Consultation time** (regression): baseline = doctor historical average; compare Linear Regression, Random Forest, Gradient Boosting, XGBoost on a time-ordered 80/20 split; pick lowest MAE, report RMSE. Features: doctor, department, patient type (new/follow-up), day, time, recent consultation durations.
- **No-show** (classification): Logistic Regression vs Random Forest; precision, recall, F1.
- **Data:** simulated — right-skewed durations, per-doctor/department averages, random absences and emergency insertions. Actual durations are written back for periodic retraining.
