<div align="center">

<img src="https://img.shields.io/badge/roadhero--backend-Django%20REST%20API-092E20?style=for-the-badge&logo=django&logoColor=white" alt="roadhero-backend" />

<br />

[![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white)](https://python.org)
[![Django](https://img.shields.io/badge/Django-5.1-092E20?style=flat-square&logo=django)](https://www.djangoproject.com/)
[![DRF](https://img.shields.io/badge/DRF-3.15-A30000?style=flat-square)](https://www.django-rest-framework.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%20+%20PostGIS-336791?style=flat-square&logo=postgresql)](https://postgis.net/)
[![Celery](https://img.shields.io/badge/Celery-5.4-37814A?style=flat-square&logo=celery)](https://docs.celeryq.dev/)
[![Redis](https://img.shields.io/badge/Redis-7-DC382D?style=flat-square&logo=redis)](https://redis.io/)
[![Channels](https://img.shields.io/badge/Django%20Channels-4.1-44B78B?style=flat-square)](https://channels.readthedocs.io/)
[![Deployed](https://img.shields.io/badge/Deployed-AWS-FF9900?style=flat-square)](https://aws.amazon.com)

<br />

The backbone of the RoadHero platform. A production-grade Django REST API with WebSocket real-time dispatch, geospatial provider search, a quote engine with inventory auto-deduction, Chapa payment integration, and Celery-powered background task scheduling.

<br />

[Architecture](#architecture) · [Apps](#django-applications) · [API Reference](#api-reference) · [Local Development](#local-development) · [Celery Tasks](#celery-tasks) · [Configuration](#configuration) · [Deployment](#deployment)

</div>

---

## Architecture

```
                     ┌────────────────────────────────────────┐
  HTTP Clients ───▶  │  Nginx (reverse proxy + SSL)            │
  WebSocket    ───▶  │                                          │
                     └─────────────┬──────────────────────────┘
                                   │
                     ┌─────────────▼──────────────────────────┐
                     │  Daphne (ASGI server)                    │
                     │  Django 5.1 + DRF + Django Channels      │
                     │                                          │
                     │  ┌─────────────┐  ┌──────────────────┐  │
                     │  │  REST API   │  │  WebSocket       │  │
                     │  │  /api/v1/   │  │  /ws/tracking/   │  │
                     │  └──────┬──────┘  └────────┬─────────┘  │
                     └─────────┼───────────────────┼────────────┘
                               │                   │
               ┌───────────────▼───┐   ┌───────────▼──────────┐
               │  PostgreSQL 16    │   │  Redis 7              │
               │  + PostGIS 3.4    │   │  Channels layer       │
               │  (spatial queries)│   │  Celery broker        │
               └───────────────────┘   └──────────────────────┘
                                                 │
               ┌─────────────────────────────────▼─────────────┐
               │  Celery Worker + Celery Beat                    │
               │  (broadcast dispatch, payments, subscriptions)  │
               └─────────────────────────────────────────────────┘
```

### Layer Structure

| Layer | Location | Responsibility |
|-------|----------|----------------|
| URL routing | `config/urls.py` + per-app `*_urls.py` | Route HTTP requests to views |
| Views | `apps/*/views.py` | Request/response handling, auth, permission checks |
| Service layer | `services/` | Business logic — job lifecycle, quote engine, payments, inventory |
| Celery tasks | `tasks/` | Async background processing |
| Models | `apps/*/models.py` | Database schema and state machine transitions |
| Serializers | `apps/*/serializers.py` | Data validation and serialization |
| Core utilities | `apps/core/` | Shared permissions, pagination, renderers, middleware |

---

## Django Applications

The project is organized into 10 Django apps under the `apps/` directory:

### `apps/users`
Custom user model (`AUTH_USER_MODEL = "users.User"`) supporting three roles: `DRIVER`, `SERVICE_PROVIDER`, and `TECHNICIAN`. Phone-number-based authentication via a custom `PhoneNumberBackend`. OTP verification for new driver registrations. Password reset via OTP.

### `apps/services`
The central domain model. Contains `ServiceRequest` (the main job entity), `Appointment` (legacy scheduled bookings), `Review`, `FavoriteProvider`, `CommonIssuePrice`, `DriverPayment`, and `JobBroadcastOffer`.

`ServiceRequest` implements a two-field state machine:
- `status` (legacy single-field): `PENDING → ACCEPTED → EN_ROUTE → ARRIVED → DIAGNOSING → QUOTE_PENDING → QUOTE_ACCEPTED → IN_PROGRESS → COMPLETED → CANCELLED`
- `request_stage` (broadcast lifecycle): `BROADCAST → ASSIGNED → IN_PROGRESS → AWAITING_PAYMENT → COMPLETED → CANCELLED`
- `job_status` (technician physical status): `EN_ROUTE → ARRIVED → DIAGNOSING → REPAIRING → DONE`

### `apps/driver`
All driver-facing API endpoints, split into focused URL modules:

| Module | Endpoints |
|--------|-----------|
| `auth_urls.py` | Register, OTP verify, login, logout, token refresh, forgot/reset password |
| `request_urls.py` | Create request, list, detail, cancel, rebook, confirm completion |
| `vehicle_urls.py` | CRUD for driver vehicles |
| `payment_urls.py` | Initiate Chapa payment, verify payment |
| `provider_urls.py` | Nearby providers, provider detail, provider reviews |
| `notification_urls.py` | List, mark read, mark all read |
| `favorite_urls.py` | Add / remove / list favorite providers |
| `support_urls.py` | Create support thread, send message |
| `user_urls.py` | Profile, settings |
| `ai_urls.py` | AI diagnose (client-side; `urlpatterns = []`) |

### `apps/provider`
All provider-facing API endpoints across 16 URL modules including:

| Module | Endpoints |
|--------|-----------|
| `auth_urls.py` | Register, login, tech/login (PIN) |
| `onboarding_urls.py` | Business info, location, verification documents |
| `job_urls.py` | Job list, accept, reject, status update, finalize, quote creation |
| `quote_urls.py` | Quote detail, add/remove items, submit, approve, reject |
| `technician_urls.py` | Create, list, activate/deactivate technician sub-accounts |
| `inventory_urls.py` | CRUD for inventory; routes to `apps/inventory` |
| `revenue_urls.py` | Transaction list, walk-in revenue logging, CSV export |
| `analytics_urls.py` | Provider analytics summary |
| `dashboard_urls.py` | Dashboard metrics |
| `review_urls.py` | Review list, reply to review, resolve review |
| `subscription_urls.py` | Subscription status, plans, subscribe |
| `availability_urls.py` | Weekly availability schedule, unavailability dates |
| `support_urls.py` | Create/list support threads, resolve thread |
| `profile_urls.py` | Profile settings (public phone, gallery, social links) |
| `tech_urls.py` | Technician-scoped job list and status update endpoints |
| `notification_urls.py` | Provider notifications |

### `apps/dispatch`
Django Channels WebSocket consumer for real-time job tracking. Manages `tracking_{request_id}` channel groups. Handles location updates from the technician and broadcasts to the driver. Routing defined in `routing.py`.

### `apps/inventory`
`SparePart` model with per-provider stock management. `InventoryReservation` with `SOFT → HARD → RELEASED` lifecycle. Soft reservations are created when a quote is submitted; converted to hard deductions when the driver approves. Released automatically on quote rejection, expiry, or job cancellation.

### `apps/notifications`
`Notification` model with types: `REQUEST`, `QUOTE`, `PAYMENT`, `JOB_UPDATE`, `SYSTEM`. Push delivery via Firebase FCM through `apps/core/push_utils.py`. Both driver and provider views for listing and marking read.

### `apps/subscriptions`
`SubscriptionPlan` and `ProviderSubscription` models. Celery tasks for daily expiry checks and expiry warning notifications. Plans are linked to provider verification and job acceptance capability.

### `apps/analytics`
Admin analytics views (revenue totals, provider counts, request volumes, category breakdowns). Provider-scoped analytics views (revenue trends, technician performance, top-selling parts).

### `apps/core`
Shared infrastructure across all apps:

| File | Purpose |
|------|---------|
| `models.py` | `AuditLog`, `CommissionRule`, shared abstract models |
| `permissions.py` | `IsDriver`, `IsProvider`, `IsVerifiedProvider`, `IsProviderOrTechnician`, `IsTechnician`, `IsAdminUser` |
| `renderers.py` | `StandardJSONRenderer` — wraps all responses in `{"success": bool, "message": str, "data": {...}}` |
| `exceptions.py` | Custom DRF exception handler, maps Django/DRF exceptions to standard envelope |
| `pagination.py` | `StandardPagination` (page size 20) |
| `middleware.py` | `RequestLoggingMiddleware`, `InputSanitizationMiddleware` |
| `chapa_utils.py` | Chapa API client — initialize payment, verify transaction |
| `push_utils.py` | Firebase FCM push notification delivery |
| `s3_utils.py` | AWS S3 presigned upload URL generation |
| `validators.py` | `validate_ethiopia_coordinates()` — geofence check for all location inputs |

---

## Service Layer

Business logic is extracted into stateless service classes under `services/` to keep views thin:

### `services/job_service.py` — `JobService`
Handles the complete job lifecycle: `create_broadcast()`, `accept_job()`, `reject_job()`, `update_status()`, `confirm_completion()`, `cancel_job()`. All methods are `@staticmethod` and `@transaction.atomic`. Writes `AuditLog` entries on accept and completion.

### `services/quote_engine.py` — `QuoteEngine`
Manages quote lifecycle: `submit_quote()` (creates soft inventory reservations), `approve_quote()` (converts to hard deductions, triggers payment hold), `reject_quote()` (supports counter-offers), `revise_quote()` (creates `QuoteRevision` snapshot, one revision allowed), `expire_quote()`, `finalize_quote()`.

### `services/inventory_service.py` — `InventoryService`
`create_soft_reservation()`, `convert_to_hard_deduction()`, `release_reservation()`, `release_reservations_for_job()`, `release_expired_reservations()`, `restock_part()`. All stock changes use `select_for_update()` to prevent race conditions.

### `services/payment_service.py` — `PaymentService`
`create_payment_hold()` — creates `DriverPayment` in `HOLD` status, initializes Chapa checkout. `release_escrow()` — releases funds on driver completion confirmation. `process_refund()`. `calculate_commission()` — queries `CommissionRule` table with fallback defaults (7% digital, 20 ETB flat cash).

### `services/broadcast_service.py`
Finds nearby providers using PostGIS spatial queries, creates `JobBroadcastOffer` records per provider, sends push notifications, and handles offer expiry.

---

## Celery Tasks

Periodic tasks scheduled via `django-celery-beat`:

| Task | Schedule | Description |
|------|----------|-------------|
| `driver.auto_cancel_stale_requests` | Every 5 min | Cancel requests with no provider response after 15 min |
| `jobs.expire_unanswered_broadcasts` | Every 5 min | Mark broadcast offers as `EXPIRED` after 10 min |
| `jobs.send_appointment_reminders` | Every hour | Push reminders for upcoming scheduled appointments |
| `payments.expire_pending_quotes` | Every 5 min | Expire `SENT` quotes past their deadline; release reservations |
| `payments.reconcile_pending_payments` | Every 30 min | Verify pending Chapa transactions via API |
| `payments.release_expired_reservations` | Every 10 min | Release inventory soft reservations past expiry |
| `payments.generate_weekly_provider_reports` | Sunday 00:00 | Generate weekly revenue summaries per provider |
| `subscriptions.deactivate_expired_subscriptions` | Daily 00:30 | Deactivate subscriptions past their end date |
| `subscriptions.subscription_expiry_warning` | Daily 09:00 | Push notification warning for subscriptions expiring in 7 days |
| `driver.vehicle_inspection_reminder` | Daily 08:00 | Remind drivers with no recent inspection records |

---

## API Reference

> **Base URL:** `https://roadhero.online/api/v1`

Full reference: [`api-doc/COMPLETE_API_REFERENCE.md`](api-doc/COMPLETE_API_REFERENCE.md)
Quote workflow: [`api-doc/QUOTE_WORKFLOW_GUIDE.md`](api-doc/QUOTE_WORKFLOW_GUIDE.md)
HTML docs: [`api-doc/index.html`](api-doc/index.html)
Postman collection: [`postman/RoadHero_API.postman_collection.json`](postman/RoadHero_API.postman_collection.json)

### Authentication

All protected endpoints use JWT Bearer tokens:

```
Authorization: Bearer <access_token>
```

| Token | Lifetime | Usage |
|-------|----------|-------|
| `access` | 15 minutes | API calls |
| `refresh` | 30 days | Obtain new access token |

### Quick Endpoint Reference

```
GET    /health/                                     Health check (no auth)
GET    /api/v1/driver/meta/service-types            Service categories
POST   /api/v1/driver/auth/register                 Register driver
POST   /api/v1/driver/auth/login                    Driver login
POST   /api/v1/driver/auth/token/refresh/           Refresh access token
GET    /api/v1/driver/providers/nearby              Find nearby providers (lat, lng)
POST   /api/v1/driver/requests/                     Create service request
GET    /api/v1/driver/requests/{id}                 Request detail + status
POST   /api/v1/provider/auth/register               Register provider
POST   /api/v1/provider/auth/login                  Provider login
POST   /api/v1/provider/auth/tech/login             Technician PIN login
GET    /api/v1/provider/jobs/                       Provider job queue
POST   /api/v1/provider/jobs/{id}/accept            Accept a job
POST   /api/v1/provider/jobs/{id}/quotes            Create quote for a job
POST   /api/v1/provider/quotes/{id}/submit          Send quote to driver
POST   /api/v1/provider/quotes/{id}/approve         Driver approves quote
POST   /api/v1/provider/tech/jobs/                  Technician job list
PATCH  /api/v1/provider/tech/jobs/{id}/status       Technician status update
```

### Response Envelope

Every response uses this envelope:

```json
{
  "success": true,
  "message": "Operation completed.",
  "data": { }
}
```

Error responses:

```json
{
  "success": false,
  "message": "Descriptive error message.",
  "error_code": "MACHINE_READABLE_CODE"
}
```

---

## Local Development

### Prerequisites

- Python 3.12+
- PostgreSQL 16 with PostGIS 3.4 extension
- Redis 7
- GDAL / GEOS / PROJ system libraries (required for PostGIS)

### Option A — Docker Compose (Recommended)

```bash
git clone https://github.com/your-org/roadhero.git
cd roadhero/roadhero-backend

cp .env.example .env
# Edit .env — minimum required: DJANGO_SECRET_KEY, Chapa keys, Firebase key

docker compose up --build
```

Services started:
- `db` — PostgreSQL 16 + PostGIS on port `5432`
- `redis` — Redis 7 on port `6379`
- `web` — Django dev server on port `8000`
- `celery_worker` — Celery worker
- `celery_beat` — Celery beat scheduler

Run initial setup:

```bash
docker compose exec web python manage.py migrate
docker compose exec web python manage.py createsuperuser
docker compose exec web python manage.py seed_data    # load sample categories, providers
```

### Option B — Manual Setup

**Install system dependencies (Ubuntu/Debian):**

```bash
sudo apt-get install -y \
  libpq-dev gdal-bin libgdal-dev libgeos-dev libproj-dev
```

**macOS:**

```bash
brew install postgresql postgis redis gdal geos proj
```

**Python environment:**

```bash
cd roadhero/roadhero-backend
python -m venv venv
source venv/bin/activate
pip install -r requirements/dev.txt
```

**Database:**

```bash
createdb roadhero
psql roadhero -c "CREATE EXTENSION postgis;"
```

**Environment:**

```bash
cp .env.example .env
# Edit .env with your values
```

**Run:**

```bash
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver

# In a separate terminal — Celery worker:
celery -A config.celery worker -l info

# In a separate terminal — Celery beat:
celery -A config.celery beat -l info \
  --scheduler django_celery_beat.schedulers:DatabaseScheduler
```

---

## Configuration

All settings inherit from `config/settings/base.py`. The active settings module is controlled by `DJANGO_SETTINGS_MODULE`:

| Module | Use case |
|--------|----------|
| `config.settings.dev` | Local development |
| `config.settings.prod` | Production (general) |

### Required Environment Variables

```bash
# Core Django
DJANGO_SECRET_KEY=          # Required. Use a long random string.
DJANGO_SETTINGS_MODULE=config.settings.dev
DJANGO_DEBUG=True

# Database (dev — manual values)
DB_NAME=roadhero
DB_USER=roadhero
DB_PASSWORD=roadhero_password
DB_HOST=localhost
DB_PORT=5432

# Database (AWS prod — single variable)
DATABASE_URL=postgresql://user:pass@host/db?sslmode=require

# Redis
REDIS_URL=redis://localhost:6379/0

# Payments
CHAPA_SECRET_KEY=           # Required for payment flows
CHAPA_WEBHOOK_SECRET=       # Required for webhook verification

# Push Notifications
FIREBASE_SERVER_KEY=        # Required for FCM push delivery

# File Storage (production)
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_STORAGE_BUCKET_NAME=roadhero-uploads
AWS_S3_REGION=eu-west-1

# AI (optional — backend only if moving AI server-side)
AI_API_KEY=
AI_API_PROVIDER=openai

# JWT Lifetimes (optional overrides)
JWT_ACCESS_TOKEN_LIFETIME_MINUTES=15
JWT_REFRESH_TOKEN_LIFETIME_DAYS=30
```

---

## Folder Structure

```
roadhero-backend/
│
├── apps/
│   ├── analytics/          # Revenue + request analytics views
│   ├── core/               # Permissions, renderers, middleware, utils
│   ├── dispatch/           # WebSocket consumers + Channels routing
│   ├── driver/             # Driver API — 10 URL modules + views
│   │   └── meta/           # Public metadata (vehicle makes, service types)
│   ├── inventory/          # Spare parts + reservations
│   ├── notifications/      # Notification model + push delivery
│   ├── provider/           # Provider API — 16 URL modules + views
│   ├── services/           # ServiceRequest, DriverPayment, Review, etc.
│   ├── subscriptions/      # Subscription plans + Celery tasks
│   └── users/              # Custom User model + auth backends
│
├── config/
│   ├── settings/
│   │   ├── base.py         # Shared settings (DB, JWT, Celery, CORS)
│   │   ├── dev.py          # Development overrides
│   │   └── prod.py         # Production overrides
│   ├── asgi.py             # ASGI config (Daphne + Channels)
│   ├── celery.py           # Celery app + Beat schedule
│   ├── urls.py             # Root URL config (14 namespaces)
│   └── wsgi.py
│
├── services/               # Stateless business logic service layer
│   ├── broadcast_service.py
│   ├── inventory_service.py
│   ├── job_service.py
│   ├── payment_service.py
│   └── quote_engine.py
│
├── tasks/                  # Celery task definitions
│   ├── job_tasks.py
│   └── payment_tasks.py
│
├── api-doc/                # API reference documentation
│   ├── COMPLETE_API_REFERENCE.md
│   ├── QUOTE_WORKFLOW_GUIDE.md
│   ├── PROJECT_OVERVIEW.md
│   └── index.html + endpoints/*.html
│
├── postman/                # Postman collections + environments
├── nginx/                  # nginx.conf for production
├── requirements/           # base.txt, dev.txt, prod.txt
├── docker-compose.yml
├── docker-compose.prod.yml
├── Dockerfile
├── Dockerfile.prod
└── manage.py
```

---

## Deployment

The production stack uses a two-stage Docker build for a minimal final image:

```bash
# Build production image
docker build -f Dockerfile.prod -t roadhero-backend:prod .

# Production compose (web + celery_worker + celery_beat + nginx)
docker compose -f docker-compose.prod.yml up -d
```

The production compose runs Daphne (ASGI) for WebSocket support, with Nginx as the reverse proxy. Static files are served by WhiteNoise; media files are on AWS S3.

---

## Key Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `django` | >=5.1 | Web framework |
| `djangorestframework` | >=3.15 | REST API |
| `djangorestframework-simplejwt` | >=5.3 | JWT auth |
| `channels` | >=4.1 | WebSocket / ASGI |
| `channels-redis` | >=4.2 | Redis channel layer |
| `celery` | >=5.4 | Async task queue |
| `django-celery-beat` | >=2.6 | Periodic task scheduler |
| `psycopg2-binary` | >=2.9 | PostgreSQL driver |
| `django-cors-headers` | >=4.3 | CORS middleware |
| `drf-spectacular` | >=0.27 | OpenAPI schema generation |
| `django-jazzmin` | >=3.0 | Admin UI skin |
| `boto3` | >=1.34 | AWS S3 integration |
| `python-decouple` | >=3.8 | Environment variable management |
| `daphne` | >=4.0 | ASGI server |
| `gunicorn` | >=22.0 | WSGI server (prod fallback) |
| `sentry-sdk` | >=2.0 | Error tracking (prod) |
| `whitenoise` | >=6.5 | Static file serving |

---

## License

MIT — see [LICENSE](../LICENSE)
