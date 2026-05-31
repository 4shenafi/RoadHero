<div align="center">

<img src="https://img.shields.io/badge/RoadHero-On--Demand%20Roadside%20Assistance-0F172A?style=for-the-badge&logoColor=white" alt="RoadHero" />

<br />

[![Live](https://img.shields.io/badge/Live-roadhero.online-22C55E?style=flat-square)](https://roadhero.online)
[![Django](https://img.shields.io/badge/Django-5.1-092E20?style=flat-square&logo=django)](https://www.djangoproject.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)](https://flutter.dev/)
[![Next.js](https://img.shields.io/badge/Next.js-16-000000?style=flat-square&logo=next.js)](https://nextjs.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-PostGIS-336791?style=flat-square&logo=postgresql)](https://postgis.net/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)

<br />

**RoadHero** is a production-deployed, on-demand roadside assistance platform connecting drivers with service providers and technicians across Ethiopia — built as a full-stack monorepo spanning a Django REST backend, Flutter mobile app, and two Next.js web portals.

<br />

[Backend API](#roadhero-backend) · [Driver App](#roadhero-driver-app) · [Provider Portal](#roadhero-provider-webapp) · [Technician Portal](#roadhero-technician-webapp) · [Architecture](#system-architecture) · [Setup](#getting-started)

</div>

---

## Monorepo Structure

This repository is organized as a monorepo containing four independent, deployable projects that form a complete platform.

```
RoadHero/
├── roadhero-backend/           # Django REST API — the platform backbone
├── roadhero-driver-app/        # Flutter mobile app — driver-facing
├── roadhero-provider-webapp/   # Next.js 16 — garage/provider portal
└── roadhero-technician-webapp/ # Next.js 16 — technician field portal
```

---

## Project Map

| Project | Stack | Role | Status |
|---------|-------|------|--------|
| [`roadhero-backend`](./roadhero-backend/README.md) | Django 5.1 · DRF · PostgreSQL/PostGIS · Celery · Redis · Channels | REST API, WebSocket dispatch, Celery tasks, Admin | ![Deployed](https://img.shields.io/badge/Deployed-AWS-FF9900?style=flat-square) |
| [`roadhero-driver-app`](./roadhero-driver-app/README.md) | Flutter · Dart 3.8 · BLoC/Cubit · Dio · GoRouter | Driver mobile app (Android & iOS) | ![Active](https://img.shields.io/badge/Active-Play%20Store-34A853?style=flat-square) |
| [`roadhero-provider-webapp`](./roadhero-provider-webapp/README.md) | Next.js 16 · React 19 · TypeScript · Tailwind CSS 4 | Garage owner web portal | ![Deployed](https://img.shields.io/badge/Deployed-Vercel-000000?style=flat-square) |
| [`roadhero-technician-webapp`](./roadhero-technician-webapp/README.md) | Next.js 16 · React 19 · TypeScript · Tailwind CSS 3 | Field technician web portal | ![Deployed](https://img.shields.io/badge/Deployed-Vercel-000000?style=flat-square) |

---

## System Architecture

```
                          ┌─────────────────────────────────────────────────────┐
                          │               roadhero-backend                       │
                          │                                                       │
  Driver App  ──HTTP/WS──▶│  Django REST API  +  Django Channels (WebSocket)     │
  Provider Portal──HTTP──▶│                                                       │
  Tech Portal  ──HTTP───▶│  PostgreSQL / PostGIS  ←──  Redis  ←──  Celery       │
                          │                                                       │
                          │  /api/v1/driver/    /api/v1/provider/   /admin/       │
                          └─────────────────────────────────────────────────────┘

  External Services
  ├── Chapa            Payment gateway (ETB)
  ├── Firebase FCM     Push notifications
  ├── AWS S3           File / image storage
  ├── Google Gemini    AI vehicle diagnosis (client-side)
  └── Nginx            Reverse proxy + SSL termination
```

### Request Lifecycle

```
Driver                      Backend                      Provider / Technician
  │                            │                                   │
  ├── POST /driver/requests ──▶│                                   │
  │                            ├── Celery: broadcast_to_providers ▶│
  │                            │   (PostGIS radius query)          │
  │                            │                                   ├── Accept job
  │                            │◀─────────────── PATCH /jobs/{id}/accept
  │◀── WebSocket: job.accepted─┤                                   │
  │                            │                                   ├── Status updates
  │◀── WebSocket: status.update┤                                   │   EN_ROUTE → ARRIVED
  │                            │                                   │   → DIAGNOSING
  │                            │◀────────── POST /jobs/{id}/quotes │
  │◀── Push: quote received ───┤                                   │
  ├── POST /quotes/{id}/approve▶│                                  │
  │                            ├── Inventory: soft→hard deduction  │
  │                            ├── Payment: Chapa hold             │
  │                            │                                   ├── COMPLETED
  │◀── Push: job complete ─────┤                                   │
  ├── POST /driver/reviews ───▶│                                   │
  │                            │                                   │
```

---

## Three User Roles

### Driver
Uses the **Flutter mobile app** to request roadside assistance. Can browse nearby garages, use AI-powered diagnostics, track a technician in real time, approve or reject itemized quotes, pay via Chapa or cash, and leave reviews.

### Provider (Garage Owner)
Uses the **Next.js provider portal** to manage their business. Accepts and assigns jobs, creates itemized service quotes from their inventory, manages technician sub-accounts, tracks revenue and analytics, and manages their subscription to the platform.

### Technician
Uses the **Next.js technician portal** (PIN login, no password required) to see assigned jobs, update job status in real time (EN_ROUTE → ARRIVED → DIAGNOSING → IN_PROGRESS → COMPLETED), create service quotes, and navigate to the driver's location via the built-in map.

---

## Core Features

| Feature | Description |
|---------|-------------|
| Broadcast dispatch | New requests broadcast to all nearby providers within a configurable radius using PostGIS geospatial queries. Radius expands automatically if no provider accepts within the timeout window. |
| Quote engine | Providers build itemized quotes (labor + parts). Quote approval triggers automatic inventory deduction via soft-to-hard reservation conversion. Supports counter-offers and one revision cycle. |
| Real-time tracking | WebSocket channels (Django Channels + Redis) push job status updates and technician location to the driver app without polling. |
| AI diagnostics | Drivers describe vehicle symptoms; Gemini 2.5 Flash returns diagnosis suggestions directly in the app. |
| Inventory management | Per-provider spare parts catalogue with quantity tracking, soft reservations on quote submission, and automatic deduction on approval. Low-stock alerts included. |
| Subscription system | Providers pay to list on the platform. Celery Beat handles expiry warnings and automatic deactivation on a daily schedule. |
| Chapa payments | Full Chapa integration with webhook verification for digital payment flows. Cash and manual payment options also available. |
| Multi-language | Driver app supports English and Amharic (Ethiopia). |

---

## API Overview

> **Base URL:** `https://roadhero.online/api/v1`
> **Auth:** JWT Bearer — 15-minute access tokens, 30-day refresh tokens

| Namespace | Description | Endpoints |
|-----------|-------------|-----------|
| `/driver/` | Driver mobile app — auth, requests, vehicles, quotes, payments, notifications, favorites | 40+ |
| `/provider/` | Provider portal — jobs, quotes, inventory, technicians, revenue, analytics, subscriptions | 55+ |
| `/provider/tech/` | Technician sub-app — PIN login, job list, status updates | 8 |
| `/analytics/` | Admin analytics dashboard | 6 |
| `/webhooks/` | Chapa payment webhook | 1 |

Full reference: [`roadhero-backend/api-doc/COMPLETE_API_REFERENCE.md`](./roadhero-backend/api-doc/COMPLETE_API_REFERENCE.md)

---

## Getting Started

### Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Python | 3.12+ | Backend |
| PostgreSQL | 16+ with PostGIS | Spatial database |
| Redis | 7+ | Celery broker + Channels |
| Node.js | 20+ | Provider & technician portals |
| Flutter | 3.x (Dart 3.8+) | Driver mobile app |
| Docker & Docker Compose | Latest | Local full-stack environment |

### Clone the Repository

```bash
git clone https://github.com/your-org/roadhero.git
cd roadhero
```

### Full Stack with Docker

The fastest way to run the entire backend stack locally:

```bash
cd roadhero-backend
cp .env.example .env          # fill in required values
docker compose up --build
```

This starts four containers: PostgreSQL/PostGIS, Redis, Django web server, and Celery worker + beat scheduler.

Then in a second terminal:

```bash
docker compose exec web python manage.py migrate
docker compose exec web python manage.py createsuperuser
docker compose exec web python manage.py seed_data   # optional: load sample data
```

Backend is available at `http://localhost:8000`. Admin panel at `http://localhost:8000/admin/`.

### Individual Project Setup

Each project has its own README with detailed local setup instructions:

- [Backend setup](./roadhero-backend/README.md#local-development)
- [Driver app setup](./roadhero-driver-app/README.md#local-development)
- [Provider portal setup](./roadhero-provider-webapp/README.md#local-development)
- [Technician portal setup](./roadhero-technician-webapp/README.md#local-development)

---

## Environment Variables

### Backend (`.env`)

```bash
DJANGO_SECRET_KEY=your-secret-key
DJANGO_DEBUG=True
DJANGO_SETTINGS_MODULE=config.settings.dev

DB_NAME=roadhero
DB_USER=roadhero
DB_PASSWORD=roadhero_password
DB_HOST=localhost
DB_PORT=5432

REDIS_URL=redis://localhost:6379/0

AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_STORAGE_BUCKET_NAME=roadhero-uploads
AWS_S3_REGION=eu-west-1

CHAPA_SECRET_KEY=
CHAPA_WEBHOOK_SECRET=

FIREBASE_SERVER_KEY=
AI_API_KEY=
```

### Provider & Technician Portals (`.env.local`)

```bash
NEXT_PUBLIC_API_BASE_URL=http://localhost:8000/api/v1
NEXT_PUBLIC_WS_BASE_URL=ws://localhost:8000/ws
NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME=
NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET=
```

### Driver App (`--dart-define`)

```bash
flutter run \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1 \
  --dart-define=WS_BASE_URL=ws://localhost:8000/ws \
  --dart-define=GEMINI_API_KEY=your-gemini-key
```

---

## Development Workflow

```
main                      ← production-ready, auto-deploys to AWS / Vercel
  └── develop             ← integration branch, always passing CI
        ├── feature/...   ← new feature development
        ├── fix/...       ← bug fixes
        └── chore/...     ← maintenance, deps, config
```

Branch naming: `feature/driver-notifications`, `fix/quote-expiry-logic`, `chore/update-deps`

---

## Deployment

| Project | Platform | Trigger |
|---------|----------|---------|
| `roadhero-backend` | AWS | Push to `main` |
| `roadhero-provider-webapp` | Vercel | Push to `main` |
| `roadhero-technician-webapp` | Vercel | Push to `main` |
| `roadhero-driver-app` | Manual APK / Play Store | Tagged release |

The backend uses a two-stage Docker build (see [`Dockerfile.prod`](./roadhero-backend/Dockerfile.prod)). Static files are served by WhiteNoise; media files are stored on AWS S3.

---

## Repository Structure

```
RoadHero/
│
├── roadhero-backend/
│   ├── apps/                   # Django applications (10 apps)
│   ├── config/                 # Settings: base, dev, prod
│   ├── services/               # Business logic service layer
│   ├── tasks/                  # Celery async task modules
│   ├── api-doc/                # API reference, workflow guides, HTML docs
│   ├── postman/                # Postman collections + environments
│   ├── nginx/                  # nginx config for production
│   ├── requirements/           # base.txt, dev.txt, prod.txt
│   ├── docker-compose.yml
│   └── Dockerfile / Dockerfile.prod
│
├── roadhero-driver-app/
│   ├── lib/
│   │   ├── core/               # DI, router, theme, API client, services
│   │   └── features/           # auth / home / support (Clean Architecture)
│   ├── android/
│   ├── ios/
│   └── pubspec.yaml
│
├── roadhero-provider-webapp/
│   └── src/
│       ├── app/                # Next.js App Router pages
│       ├── components/         # Shared UI components
│       ├── hooks/              # useLanguage, useTheme
│       ├── lib/                # axios instance, Cloudinary config
│       └── services/           # API service layer (TypeScript)
│
└── roadhero-technician-webapp/
    └── src/
        ├── app/                # Next.js App Router entry
        ├── components/         # Page-level components (Dashboard, Jobs, Map)
        └── context/            # Auth, Jobs, Quote React contexts
```

---

## Contributing

1. Fork the repository and create a feature branch from `develop`.
2. Follow the coding standards in each project (see individual READMEs).
3. Write clear commit messages following [Conventional Commits](https://www.conventionalcommits.org/).
4. Open a pull request against `develop` with a description of changes and test evidence.
5. Ensure all existing tests pass before requesting review.

---

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

---

<div align="center">

Built for Ethiopia · Deployed at [roadhero.online](https://roadhero.online)

</div>
