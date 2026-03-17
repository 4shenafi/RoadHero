# RoadHero Backend — Complete API Documentation

> **Version:** 1.0.0 &nbsp;|&nbsp; **Last Updated:** 2026-03-17 &nbsp;|&nbsp; **API Base:** `http://localhost:8000/api/v1/`

---

# Table of Contents

1. [Setup & Getting Started](#1-setup--getting-started)
2. [API Standards](#2-api-standards)
3. [Authentication (Shared — Both Apps)](#3-authentication-shared--both-apps)
4. [🚗 DRIVER APP Endpoints](#4--driver-app-endpoints)
5. [🔧 SERVICE PROVIDER APP Endpoints](#5--service-provider-app-endpoints)
6. [📱 SHARED Endpoints (Both Apps)](#6--shared-endpoints-both-apps)
7. [🔌 WebSocket — Real-Time Tracking](#7--websocket--real-time-tracking)
8. [📋 Data Models Reference](#8--data-models-reference)
9. [🚀 Deployment](#9--deployment)
10. [Changelog](#10-changelog)

---

# Who Uses What?

| Section | Driver App Dev | Provider App Dev | Admin (Jazzmin) |
|---|:---:|:---:|:---:|
| Authentication | ✅ | ✅ | — |
| Driver App Endpoints | ✅ | — | — |
| Provider App Endpoints | — | ✅ | — |
| Shared Endpoints | ✅ | ✅ | — |
| WebSocket Tracking | ✅ | ✅ | — |
| Admin & Analytics | — | — | ✅ (Jazzmin) |

---

# 1. Setup & Getting Started

## Prerequisites

| Requirement | Minimum |
|---|---|
| Docker + Compose | 20.10+ / 2.0+ |
| Python (if no Docker) | 3.12+ |
| PostgreSQL (if no Docker) | 16+ with PostGIS 3.4 |

## Quick Start (Docker)

```bash
# 1. Clone & configure
git clone https://github.com/your-org/RoadHero-Backend.git
cd RoadHero-Backend
cp .env.example .env        # Edit with your values

# 2. Build & start (PostGIS, Redis, Django, Celery)
docker-compose up --build

# 3. Initialize
docker-compose exec web python manage.py migrate
docker-compose exec web python manage.py seed_data
docker-compose exec web python manage.py createsuperuser
```

## Environment Variables

```dotenv
DJANGO_SECRET_KEY=your-secret-key
DJANGO_DEBUG=True
DJANGO_SETTINGS_MODULE=config.settings.dev

POSTGRES_DB=roadhero
POSTGRES_USER=roadhero
POSTGRES_PASSWORD=your-password
POSTGRES_HOST=db
POSTGRES_PORT=5432

REDIS_URL=redis://redis:6379/0

AI_API_PROVIDER=gemini          # "openai" or "gemini"
AI_API_KEY=your-ai-key

CHAPA_SECRET_KEY=your-chapa-key
CHAPA_WEBHOOK_SECRET=your-webhook-secret
```

## Access Points

| URL | Purpose |
|---|---|
| `http://localhost:8000/api/docs/` | Swagger UI (interactive) |
| `http://localhost:8000/api/redoc/` | ReDoc (read-only) |
| `http://localhost:8000/admin/` | Django Admin (Jazzmin) |

## Seeded Data

`python manage.py seed_data` creates:

| Data | Count | Examples |
|---|---|---|
| Car Makes | 20 | Toyota, Hyundai, Suzuki, Nissan, BMW, BYD... |
| Service Categories | 7 | Mechanic Repair, Towing, Fuel Delivery, Tire Service... |
| Spare Part Categories | 9 | Engine Parts, Brake System, Electrical, Tires... |
| Subscription Plans | 3 | Basic (500 ETB), Premium (1200 ETB), Annual (10000 ETB) |

---

# 2. API Standards

## Standard Response Format

**Every single response** from this API follows this exact format:

### ✅ Success

```json
{
  "success": true,
  "data": { ... },
  "error": null
}
```

### ❌ Error

```json
{
  "success": false,
  "data": null,
  "error": {
    "message": "Human-readable error description.",
    "details": { "field_name": ["Specific validation error."] }
  }
}
```

### 📄 Paginated

```json
{
  "success": true,
  "data": {
    "count": 100,
    "next": "http://...?page=2",
    "previous": null,
    "results": [ ... ]
  },
  "error": null
}
```

## Authentication Header

All protected endpoints require:

```
Authorization: Bearer <access_token>
```

| Token | Lifetime | How to Refresh |
|---|---|---|
| Access | 60 min | `POST /api/v1/auth/token/refresh/` |
| Refresh | 7 days | Re-login |

## Pagination

| Param | Default | Max | Description |
|---|---|---|---|
| `page` | 1 | — | Page number |
| `page_size` | 20 | 100 | Items per page |

## Rate Limits

| Scope | Limit |
|---|---|
| Anonymous | 30 req/min |
| Authenticated | 60 req/min |
| OTP | 3 req/min |

## HTTP Status Codes

| Code | Meaning |
|---|---|
| `200` | OK |
| `201` | Created |
| `204` | Deleted (no content) |
| `400` | Validation error |
| `401` | Not authenticated |
| `403` | Not authorized (wrong role) |
| `404` | Not found |
| `429` | Rate limited |

---

# 3. Authentication (Shared — Both Apps)

> **Base:** `/api/v1/auth/` — All endpoints here are **public** (no token needed), except `/logout/`.

## 3.1 Register

```
POST /api/v1/auth/register/
```

### Driver Registration

```json
{
  "phone_number": "+251912345678",
  "full_name": "Abebe Kebede",
  "password": "securepass123",
  "role": "DRIVER",
  "language": "AM",
  "car_make_id": 1,
  "car_model": "Corolla",
  "plate_number": "AA-12345"
}
```

### Provider Registration

```json
{
  "phone_number": "+251987654321",
  "full_name": "Mekdes Auto Service",
  "password": "securepass123",
  "role": "SERVICE_PROVIDER",
  "business_name": "Mekdes Garage",
  "service_category_ids": [1, 3, 5]
}
```

### Request Body Fields

| Field | Type | Required | Notes |
|---|---|---|---|
| `phone_number` | string | ✅ | `+2519XXXXXXXX` |
| `full_name` | string | ✅ | |
| `password` | string | ✅ | Min 8 chars |
| `role` | string | ✅ | `DRIVER` or `SERVICE_PROVIDER` |
| `language` | string | — | `EN` (default), `AM` |
| `car_make_id` | int | Driver ✅ | FK from `/users/car-makes/` |
| `car_model` | string | — | Vehicle model |
| `plate_number` | string | Driver ✅ | License plate |
| `business_name` | string | Provider ✅ | |
| `service_category_ids` | int[] | — | List of ServiceCategory IDs |

### Response `201`

```json
{
  "success": true,
  "data": {
    "access": "eyJ0eXAi...",
    "refresh": "eyJ0eXAi...",
    "user": {
      "id": 1,
      "phone_number": "+251912345678",
      "full_name": "Abebe Kebede",
      "role": "DRIVER",
      "is_verified": false
    }
  },
  "error": null
}
```

---

## 3.2 Login

```
POST /api/v1/auth/login/
```

```json
{
  "phone_number": "+251912345678",
  "password": "securepass123"
}
```

### Response `200` — Driver Login

```json
{
  "success": true,
  "data": {
    "access": "eyJ0eXAi...",
    "refresh": "eyJ0eXAi...",
    "user": {
      "id": 1,
      "phone_number": "+251912345678",
      "full_name": "Abebe Kebede",
      "role": "DRIVER",
      "is_verified": true,
      "language": "AM",
      "driver_profile": {
        "car_make": "Toyota",
        "plate_number": "AA-12345",
        "rating_avg": "4.50"
      }
    }
  },
  "error": null
}
```

### Response `200` — Provider Login

```json
{
  "success": true,
  "data": {
    "access": "eyJ0eXAi...",
    "refresh": "eyJ0eXAi...",
    "user": {
      "id": 2,
      "phone_number": "+251987654321",
      "full_name": "Mekdes Auto Service",
      "role": "SERVICE_PROVIDER",
      "is_verified": true,
      "language": "EN",
      "provider_profile": {
        "business_name": "Mekdes Garage",
        "service_categories": ["Mechanic Repair", "Tire Service"],
        "verification_status": "APPROVED",
        "is_online": true,
        "rating_avg": "4.80",
        "subscription_status": "ACTIVE"
      }
    }
  },
  "error": null
}
```

---

## 3.3 Logout

```
POST /api/v1/auth/logout/       🔒 Auth required
```

```json
{ "refresh": "<refresh_token>" }
```

→ Response: `{"success": true, "data": {"message": "Logged out successfully."}, "error": null}`

---

## 3.4 Token Refresh

```
POST /api/v1/auth/token/refresh/
```

```json
{ "refresh": "<refresh_token>" }
```

→ Response: `{"success": true, "data": {"access": "eyJ..."}, "error": null}`

---

## 3.5 OTP — Request

```
POST /api/v1/auth/otp/request/
```

```json
{
  "phone_number": "+251912345678",
  "purpose": "REGISTRATION"
}
```

| `purpose` values | When to use |
|---|---|
| `REGISTRATION` | After register, to verify phone |
| `PASSWORD_RESET` | Before resetting password |
| `LOGIN` | For OTP-based login |

→ Response: `{"success": true, "data": {"message": "OTP sent to +251...", "debug_code": "123456"}, "error": null}`

> ⚠️ `debug_code` is **dev-only**. In production, OTP is sent via SMS.

---

## 3.6 OTP — Verify

```
POST /api/v1/auth/otp/verify/
```

```json
{
  "phone_number": "+251912345678",
  "code": "123456",
  "purpose": "REGISTRATION"
}
```

OTPs expire after **5 minutes**. For `REGISTRATION` purpose, sets `user.is_verified = true`.

→ Response: `{"success": true, "data": {"message": "OTP verified successfully."}, "error": null}`

---

## 3.7 Password Reset — Request OTP

```
POST /api/v1/auth/password/reset/request/
```

```json
{ "phone_number": "+251912345678" }
```

Does **not** reveal whether phone exists (security).

---

## 3.8 Password Reset — Confirm

```
POST /api/v1/auth/password/reset/confirm/
```

```json
{
  "phone_number": "+251912345678",
  "code": "654321",
  "new_password": "newSecurePass123"
}
```

→ Response: `{"success": true, "data": {"message": "Password reset successful."}, "error": null}`

---

## Auth Flow Diagrams

### Registration Flow

```
App                         Server
 │ POST /register/            │
 │ {phone,name,role,pass,...} │
 │───────────────────────────▶│ → Create User + Profile
 │  ◀── {access, refresh}    │
 │                            │
 │ POST /otp/request/         │
 │ {phone, purpose:REG}       │
 │───────────────────────────▶│ → Generate OTP → [SMS]
 │  ◀── {debug_code}         │
 │                            │
 │ POST /otp/verify/          │
 │ {phone, code, purpose:REG} │
 │───────────────────────────▶│ → is_verified = true
 │  ◀── success              │
```

### Password Reset Flow

```
App                         Server
 │ POST /password/reset/request/ │
 │ {phone}                       │
 │──────────────────────────────▶│ → Generate OTP → [SMS]
 │  ◀── success                 │
 │                               │
 │ POST /password/reset/confirm/ │
 │ {phone, code, new_password}   │
 │──────────────────────────────▶│ → Verify OTP → Reset
 │  ◀── success                 │
```

---

# 4. 🚗 DRIVER APP Endpoints

> Everything a **Driver App developer** needs to integrate.

---

## 4.1 Driver Profile

### Get Profile

```
GET /api/v1/users/profile/       🔒
```

```json
{
  "success": true,
  "data": {
    "id": 1,
    "phone_number": "+251912345678",
    "full_name": "Abebe Kebede",
    "role": "DRIVER",
    "language": "AM",
    "is_verified": true,
    "driver_profile": {
      "car_make": {"id": 1, "name": "Toyota", "logo": null},
      "car_model": "Corolla",
      "plate_number": "AA-12345",
      "emergency_contact": "+251911000000",
      "last_inspection_date": "2026-01-15",
      "rating_avg": "4.50",
      "rating_count": 12
    },
    "provider_profile": null
  },
  "error": null
}
```

### Update Profile

```
PATCH /api/v1/users/profile/     🔒
```

```json
{
  "full_name": "Abebe K.",
  "language": "AM",
  "driver_profile": {
    "car_make_id": 2,
    "car_model": "Vitz",
    "plate_number": "AA-99999",
    "emergency_contact": "+251911000000"
  }
}
```

---

## 4.2 Car Makes (for Registration Dropdown)

```
GET /api/v1/users/car-makes/     🔓 Public
```

```json
{
  "success": true,
  "data": [
    {"id": 1, "name": "Toyota", "logo": "/media/car_makes/toyota.png"},
    {"id": 2, "name": "Hyundai", "logo": null},
    {"id": 3, "name": "Suzuki", "logo": null}
  ],
  "error": null
}
```

Not paginated. Returns all 20 makes.

---

## 4.3 Service Categories

```
GET /api/v1/services/categories/     🔒
```

```json
{
  "success": true,
  "data": [
    {"id": 1, "name": "Mechanic Repair", "description": "General mechanical repair", "icon": null},
    {"id": 2, "name": "Towing / Car Pickup", "description": "Vehicle towing services", "icon": null},
    {"id": 3, "name": "Fuel Delivery", "description": "Emergency fuel delivery", "icon": null},
    {"id": 4, "name": "Oil Change", "description": "...", "icon": null},
    {"id": 5, "name": "Tire Service", "description": "...", "icon": null},
    {"id": 6, "name": "Battery Service", "description": "...", "icon": null},
    {"id": 7, "name": "Vehicle Inspection", "description": "...", "icon": null}
  ],
  "error": null
}
```

Not paginated.

---

## 4.4 Create Service Request

```
POST /api/v1/services/requests/     🔒 Driver only
```

```json
{
  "category": 1,
  "request_type": "EMERGENCY",
  "description": "Car won't start, engine making clicking sound",
  "latitude": 9.0192,
  "longitude": 38.7525,
  "incident_address": "Bole Road, Addis Ababa",
  "idempotency_key": "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `category` | int | — | ServiceCategory ID |
| `request_type` | string | — | `EMERGENCY` (default), `APPOINTMENT` |
| `description` | string | — | Problem description |
| `image` | file | — | Photo (multipart/form-data) |
| `latitude` | float | — | Must be within Ethiopia |
| `longitude` | float | — | Must be within Ethiopia |
| `incident_address` | string | — | Human-readable address |
| `idempotency_key` | UUID | — | Prevents duplicate requests on retry |

### Response `201`

```json
{
  "success": true,
  "data": {
    "id": 42,
    "driver": {"id": 1, "full_name": "Abebe Kebede", "phone_number": "+251912345678"},
    "provider": null,
    "category": {"id": 1, "name": "Mechanic Repair"},
    "status": "CREATED",
    "request_type": "EMERGENCY",
    "description": "Car won't start...",
    "incident_address": "Bole Road, Addis Ababa",
    "created_at": "2026-03-17T12:00:00Z",
    "has_review": false
  },
  "error": null
}
```

**Errors:** Coordinates outside Ethiopia, active request already exists.

---

## 4.5 My Request History

```
GET /api/v1/services/requests/       🔒
```

Paginated. Returns driver's own requests sorted by newest.

---

## 4.6 Request Detail

```
GET /api/v1/services/requests/<id>/     🔒
```

---

## 4.7 Cancel Request

```
PATCH /api/v1/services/requests/<id>/cancel/     🔒 Driver only
```

```json
{ "cancellation_reason": "Found another provider" }
```

→ `{"success": true, "data": {"message": "Request cancelled."}, "error": null}`

---

## 4.8 Resubmit Cancelled Request

```
POST /api/v1/services/requests/<id>/resubmit/     🔒 Driver only
```

Creates a new request with same details. Only works on `CANCELLED` or `CLOSED` requests.

→ Returns new request object with `201`.

---

## 4.9 Find Nearby Providers

```
GET /api/v1/services/nearby-providers/     🔒
```

| Param | Type | Required | Default |
|---|---|---|---|
| `latitude` | float | ✅ | — |
| `longitude` | float | ✅ | — |
| `radius_km` | float | — | 10 |
| `category_id` | int | — | — |

**Example:** `/nearby-providers/?latitude=9.0192&longitude=38.7525&radius_km=5&category_id=1`

```json
{
  "success": true,
  "data": {
    "count": 3,
    "results": [
      {
        "id": 2,
        "full_name": "Mekdes Auto Service",
        "phone_number": "+251987654321",
        "business_name": "Mekdes Garage",
        "service_categories": ["Mechanic Repair", "Tire Service"],
        "rating_avg": "4.80",
        "rating_count": 45,
        "distance_km": 1.23,
        "address": "Bole, Addis Ababa"
      }
    ]
  },
  "error": null
}
```

Sorted by distance (nearest first). Max 20 results. Uses **PostGIS** spatial query.

---

## 4.10 View Provider Profile

```
GET /api/v1/users/providers/<id>/     🔒
```

```json
{
  "success": true,
  "data": {
    "id": 2,
    "full_name": "Mekdes Auto Service",
    "phone_number": "+251987654321",
    "provider_profile": {
      "business_name": "Mekdes Garage",
      "service_categories": [{"id": 1, "name": "Mechanic Repair"}],
      "rating_avg": "4.80",
      "rating_count": 45,
      "address": "Bole, Addis Ababa",
      "is_online": true,
      "coverage_radius_km": "10.00"
    }
  },
  "error": null
}
```

---

## 4.11 View Provider Pricing

```
GET /api/v1/users/providers/<id>/prices/     🔒
```

```json
{
  "success": true,
  "data": [
    {"id": 1, "issue_name": "Flat Tire Repair", "price": "250.00", "description": ""},
    {"id": 2, "issue_name": "Battery Jump Start", "price": "500.00", "description": "Includes cable"}
  ],
  "error": null
}
```

---

## 4.12 Book Appointment

```
POST /api/v1/services/appointments/     🔒 Driver only
```

```json
{
  "garage_id": 2,
  "service_type": "Oil Change",
  "scheduled_date": "2026-03-20T10:00:00Z",
  "notes": "Toyota Corolla 2018"
}
```

Must be at least **2 hours** in the future.

### Response `201`

```json
{
  "success": true,
  "data": {
    "id": 5,
    "driver": {"id": 1, "full_name": "Abebe Kebede"},
    "garage": {"id": 2, "full_name": "Mekdes Auto Service"},
    "service_type": "Oil Change",
    "scheduled_date": "2026-03-20T10:00:00Z",
    "status": "PENDING_CONFIRMATION",
    "notes": "Toyota Corolla 2018",
    "rejection_reason": "",
    "created_at": "2026-03-17T12:00:00Z"
  },
  "error": null
}
```

---

## 4.13 My Appointments

```
GET /api/v1/services/appointments/       🔒  (paginated)
GET /api/v1/services/appointments/<id>/  🔒
```

---

## 4.14 Submit Review

```
POST /api/v1/services/requests/<id>/review/     🔒 Driver only
```

Only for `CLOSED` requests. One review per request.

```json
{
  "rating": 5,
  "comment": "Excellent service! Arrived within 15 minutes."
}
```

| Field | Type | Required | Range |
|---|---|---|---|
| `rating` | int | ✅ | 1-5 |
| `comment` | string | — | |

→ Response `201` with review data. Auto-updates provider's `rating_avg`.

---

## 4.15 Favorite Providers

```
GET    /api/v1/services/favorites/       🔒 Driver only  (list)
POST   /api/v1/services/favorites/       🔒 Driver only  (add)
DELETE /api/v1/services/favorites/<id>/  🔒 Driver only  (remove)
```

### Add Favorite

```json
{ "provider_id": 2, "order": 1 }
```

---

## 4.16 Browse Spare Parts

```
GET /api/v1/inventory/categories/     🔒  (not paginated)
GET /api/v1/inventory/parts/          🔒  (paginated, filterable)
GET /api/v1/inventory/parts/<id>/     🔒
```

### Filter Parts

| Param | Description |
|---|---|
| `provider_id` | Parts from a specific provider |
| `search` | Search name/description |

Example: `/parts/?provider_id=2&search=brake`

---

## 4.17 AI Troubleshooting

```
POST /api/v1/ai/troubleshoot/     🔒
```

```json
{
  "problem": "Engine makes a clicking sound when I turn the key",
  "car_make": "Toyota",
  "car_model": "Corolla"
}
```

```json
{
  "success": true,
  "data": {
    "diagnosis": "Based on your description, this is likely a battery issue...\n\n**Severity: MINOR**\n\n1. Check battery terminals...",
    "problem": "Engine makes a clicking sound..."
  },
  "error": null
}
```

The AI classifies as **MINOR** (self-fixable) or **CRITICAL** (needs professional help).

---

## 4.18 Delete Request from History

```
DELETE /api/v1/services/requests/<id>/     🔒
```

Only `CLOSED` or `CANCELLED` requests can be deleted. Returns `204`.

---

## Driver Endpoint Summary

| # | Method | Endpoint | Action |
|---|---|---|---|
| 1 | GET/PATCH | `/users/profile/` | View/update profile |
| 2 | GET | `/users/car-makes/` | Car makes dropdown |
| 3 | GET | `/services/categories/` | Service categories |
| 4 | POST | `/services/requests/` | Create request |
| 5 | GET | `/services/requests/` | My requests history |
| 6 | GET | `/services/requests/<id>/` | Request detail |
| 7 | PATCH | `/services/requests/<id>/cancel/` | Cancel request |
| 8 | POST | `/services/requests/<id>/resubmit/` | Resubmit |
| 9 | DELETE | `/services/requests/<id>/` | Delete from history |
| 10 | GET | `/services/nearby-providers/` | Find providers |
| 11 | GET | `/users/providers/<id>/` | Provider profile |
| 12 | GET | `/users/providers/<id>/prices/` | Provider pricing |
| 13 | POST | `/services/appointments/` | Book appointment |
| 14 | GET | `/services/appointments/` | My appointments |
| 15 | GET | `/services/appointments/<id>/` | Appointment detail |
| 16 | POST | `/services/requests/<id>/review/` | Submit review |
| 17 | GET/POST/DEL | `/services/favorites/` | Manage favorites |
| 18 | GET | `/inventory/categories/` | Part categories |
| 19 | GET | `/inventory/parts/` | Browse parts |
| 20 | POST | `/ai/troubleshoot/` | AI diagnosis |

---

# 5. 🔧 SERVICE PROVIDER APP Endpoints

> Everything a **Service Provider App developer** needs to integrate.

---

## 5.1 Provider Profile

### Get Profile

```
GET /api/v1/users/profile/     🔒
```

```json
{
  "success": true,
  "data": {
    "id": 2,
    "phone_number": "+251987654321",
    "full_name": "Mekdes Auto Service",
    "role": "SERVICE_PROVIDER",
    "language": "EN",
    "is_verified": true,
    "driver_profile": null,
    "provider_profile": {
      "business_name": "Mekdes Garage",
      "service_categories": [
        {"id": 1, "name": "Mechanic Repair"},
        {"id": 5, "name": "Tire Service"}
      ],
      "service_specializations": ["toyota", "hyundai"],
      "address": "Bole, Addis Ababa",
      "verification_status": "APPROVED",
      "is_online": true,
      "coverage_radius_km": "10.00",
      "working_hours": {"mon": "08:00-18:00", "tue": "08:00-18:00"},
      "rating_avg": "4.80",
      "rating_count": 45,
      "subscription_status": "ACTIVE",
      "subscription_end_date": "2026-04-17T00:00:00Z",
      "service_bay_count": 4,
      "staff_count": 8
    }
  },
  "error": null
}
```

### Update Profile

```
PATCH /api/v1/users/profile/     🔒
```

```json
{
  "provider_profile": {
    "business_name": "Mekdes Premium Garage",
    "is_online": true,
    "coverage_radius_km": 15.00,
    "service_category_ids": [1, 3, 5, 7],
    "service_specializations": ["toyota", "hyundai", "electric"],
    "latitude": 9.0192,
    "longitude": 38.7525,
    "working_hours": {"mon": "07:00-20:00", "sat": "08:00-14:00", "sun": "closed"},
    "service_bay_count": 6,
    "staff_count": 10
  }
}
```

> `latitude` + `longitude` are **write-only**. Validated against Ethiopia bounds (lat: 3.4–14.9, lng: 33.0–48.0).

### Toggle Online/Offline

```json
PATCH /api/v1/users/profile/

{
  "provider_profile": {
    "is_online": false
  }
}
```

---

## 5.2 Verification Statuses

| Status | Meaning | Can Accept Requests? |
|---|---|---|
| `PENDING` | Awaiting admin approval (default after register) | ❌ |
| `APPROVED` | Admin approved → visible in search | ✅ |
| `REJECTED` | Admin rejected (reason in notification) | ❌ |
| `SUSPENDED` | Temporarily suspended by admin | ❌ |

> Provider must upload `business_license` and `tin_document` via profile update for admin review.

---

## 5.3 Incoming Service Requests

```
GET /api/v1/services/incoming/     🔒 Verified Provider only
```

Returns requests waiting for a provider (`WAITING_FOR_ASSIGNMENT` status, no provider assigned).

```json
{
  "success": true,
  "data": {
    "count": 3,
    "results": [
      {
        "id": 42,
        "driver": {"id": 1, "full_name": "Abebe Kebede", "phone_number": "+251912345678"},
        "category": {"id": 1, "name": "Mechanic Repair"},
        "status": "WAITING_FOR_ASSIGNMENT",
        "request_type": "EMERGENCY",
        "description": "Car won't start...",
        "incident_address": "Bole Road, Addis Ababa",
        "created_at": "2026-03-17T12:00:00Z"
      }
    ]
  },
  "error": null
}
```

---

## 5.4 Accept Request

```
POST /api/v1/services/requests/<id>/accept/     🔒 Verified Provider
```

Assigns the provider to the request. Uses `select_for_update()` to prevent two providers from accepting the same request simultaneously.

```json
{
  "success": true,
  "data": {
    "id": 42,
    "status": "ASSIGNED",
    "provider": {"id": 2, "full_name": "Mekdes Auto Service"},
    "driver": {"id": 1, "full_name": "Abebe Kebede"},
    ...
  },
  "error": null
}
```

**Error `404`:** Request already taken by another provider.

---

## 5.5 Reject Request

```
POST /api/v1/services/requests/<id>/reject/     🔒 Verified Provider
```

Returns the request to `WAITING_FOR_ASSIGNMENT` queue for other providers.

→ `{"success": true, "data": {"message": "Request rejected. Returned to queue."}, "error": null}`

---

## 5.6 Update Request Status

```
PATCH /api/v1/services/requests/<id>/status/     🔒 Verified Provider
```

```json
{ "status": "CONNECTED" }
```

or

```json
{ "status": "CLOSED" }
```

### Service Request State Machine

```
CREATED → WAITING_FOR_ASSIGNMENT → ASSIGNED → CONNECTED → CLOSED
                                       ↕
                                   CANCELLED
```

| From | To | Who |
|---|---|---|
| CREATED | WAITING_FOR_ASSIGNMENT | System (dispatch) |
| WAITING | ASSIGNED | Provider (accept) |
| ASSIGNED | CONNECTED | Provider (status update) |
| ASSIGNED | WAITING | Provider (reject — returns to queue) |
| CONNECTED | CLOSED | Provider (service complete) |
| Any active | CANCELLED | Driver (cancel) |

---

## 5.7 My Completed Requests

```
GET /api/v1/services/requests/     🔒
```

Returns requests where provider is assigned. Paginated.

---

## 5.8 Manage Appointments

```
GET   /api/v1/services/appointments/                🔒  (list bookings)
GET   /api/v1/services/appointments/<id>/           🔒  (detail)
PATCH /api/v1/services/appointments/<id>/confirm/   🔒  (accept booking)
PATCH /api/v1/services/appointments/<id>/reject/    🔒  (decline booking)
```

### Confirm

→ `{"success": true, "data": {"message": "Appointment confirmed."}, "error": null}`

### Reject

```json
{ "reason": "Fully booked on that date" }
```

### Appointment Statuses

| Status | Meaning |
|---|---|
| `PENDING_CONFIRMATION` | Awaiting provider action |
| `CONFIRMED` | Accepted by provider |
| `REJECTED` | Declined by provider |
| `COMPLETED` | Service done |
| `CANCELLED` | Driver cancelled |

---

## 5.9 Manage Pricing

```
GET    /api/v1/services/prices/       🔒  (list own prices)
POST   /api/v1/services/prices/       🔒  Provider only (add)
GET    /api/v1/services/prices/<id>/  🔒
PATCH  /api/v1/services/prices/<id>/  🔒  Provider only (update)
DELETE /api/v1/services/prices/<id>/  🔒  Provider only (remove)
```

### Add Price

```json
POST /api/v1/services/prices/

{
  "issue_name": "Flat Tire Repair",
  "price": "250.00",
  "description": "Includes patching or replacement"
}
```

---

## 5.10 Manage Spare Parts Inventory

```
GET    /api/v1/inventory/categories/     🔒  (list categories)
GET    /api/v1/inventory/parts/          🔒  (list own parts)
POST   /api/v1/inventory/parts/          🔒  Provider only (add)
GET    /api/v1/inventory/parts/<id>/     🔒
PATCH  /api/v1/inventory/parts/<id>/     🔒  Owner only (update)
DELETE /api/v1/inventory/parts/<id>/     🔒  Owner only (remove)
```

### Add Part

```json
POST /api/v1/inventory/parts/

{
  "category_id": 1,
  "name": "Oil Filter - Toyota",
  "price": "350.00",
  "quantity": 12,
  "description": "Compatible with Corolla, Vitz, Yaris"
}
```

---

## 5.11 Subscription & Payment

### Initiate Chapa Payment

```
POST /api/v1/subscriptions/initiate/     🔒 Provider only
```

```json
{
  "plan_id": 2,
  "return_url": "roadhero://payment/success"
}
```

```json
{
  "success": true,
  "data": {
    "checkout_url": "https://checkout.chapa.co/checkout/payment/abc123...",
    "tx_ref": "roadhero-a1b2c3d4e5f6"
  },
  "error": null
}
```

→ Open `checkout_url` in a WebView or external browser. After payment, Chapa sends a webhook to the server which activates the subscription automatically.

### Check Subscription Status

```
GET /api/v1/subscriptions/status/     🔒 Provider only
```

```json
{
  "success": true,
  "data": {
    "subscription_status": "ACTIVE",
    "subscription_end_date": "2026-04-17T00:00:00Z",
    "is_active": true
  },
  "error": null
}
```

| Status | Meaning |
|---|---|
| `ACTIVE` | Active subscription |
| `EXPIRED` | Subscription ended |
| `NONE` | Never subscribed |

### Payment History

```
GET /api/v1/subscriptions/history/     🔒 Provider only
```

Paginated list of all payment records.

### Payment Flow Diagram

```
App                         Server                    Chapa
 │ POST /initiate/            │                        │
 │ {plan_id: 2}               │                        │
 │───────────────────────────▶│── Initialize ─────────▶│
 │  ◀── {checkout_url}       │◀── {checkout_url}      │
 │                            │                        │
 │ Open checkout_url ─────────│───────────────────────▶│
 │ (User pays)                │                        │
 │                            │  POST /webhook/        │
 │                            │◀───────────────────────│
 │                            │ → Activate subscription│
 │ (Poll /status/ or         │                        │
 │  receive notification)     │                        │
```

---

## 5.12 Provider Analytics

```
GET /api/v1/analytics/provider/     🔒 Provider only
```

| Param | Type | Default |
|---|---|---|
| `period` | int | 30 |

```json
{
  "success": true,
  "data": {
    "period_days": 30,
    "total_requests": 68,
    "completed": 62,
    "cancelled": 4,
    "rating_avg": "4.80",
    "rating_count": 45
  },
  "error": null
}
```

---

## Provider Endpoint Summary

| # | Method | Endpoint | Action |
|---|---|---|---|
| 1 | GET/PATCH | `/users/profile/` | View/update profile, toggle online |
| 2 | GET | `/services/incoming/` | Incoming requests queue |
| 3 | POST | `/services/requests/<id>/accept/` | Accept request |
| 4 | POST | `/services/requests/<id>/reject/` | Reject request |
| 5 | PATCH | `/services/requests/<id>/status/` | Update status |
| 6 | GET | `/services/requests/` | My requests history |
| 7 | GET | `/services/appointments/` | My appointments |
| 8 | PATCH | `/services/appointments/<id>/confirm/` | Confirm booking |
| 9 | PATCH | `/services/appointments/<id>/reject/` | Reject booking |
| 10 | CRUD | `/services/prices/` | Manage pricing |
| 11 | CRUD | `/inventory/parts/` | Manage spare parts |
| 12 | POST | `/subscriptions/initiate/` | Pay for subscription |
| 13 | GET | `/subscriptions/status/` | Check subscription |
| 14 | GET | `/subscriptions/history/` | Payment records |
| 15 | GET | `/analytics/provider/` | My analytics |

---

# 6. 📱 SHARED Endpoints (Both Apps)

> Used by **both** Driver and Provider apps.

---

## 6.1 Notifications

```
GET  /api/v1/notifications/              🔒  (list, paginated)
PATCH /api/v1/notifications/<id>/read/   🔒  (mark one as read)
POST /api/v1/notifications/read-all/     🔒  (mark all as read)
```

### List Notifications

| Param | Description |
|---|---|
| `unread=true` | Show only unread |
| `page` | Pagination |

```json
{
  "success": true,
  "data": {
    "count": 15,
    "next": null,
    "previous": null,
    "results": [
      {
        "id": 1,
        "title": "Request Accepted",
        "message": "Mekdes Garage has accepted your service request.",
        "notification_type": "REQUEST",
        "is_read": false,
        "related_object_id": 42,
        "related_object_type": "ServiceRequest",
        "created_at": "2026-03-17T12:30:00Z"
      }
    ],
    "unread_count": 3
  },
  "error": null
}
```

### Notification Types

| Type | When it's sent |
|---|---|
| `REQUEST` | Service request status change |
| `APPOINTMENT` | Appointment created/confirmed/rejected |
| `SYSTEM` | Admin broadcast announcement |
| `REMINDER` | Vehicle inspection reminder |
| `VERIFICATION` | Provider verification update |
| `SUBSCRIPTION` | Payment or subscription expiry |

### Mark Read

```
PATCH /api/v1/notifications/1/read/
```

→ `{"success": true, "data": {"message": "Notification marked as read."}, "error": null}`

### Mark All Read

```
POST /api/v1/notifications/read-all/
```

→ `{"success": true, "data": {"message": "3 notifications marked as read."}, "error": null}`

---

## 6.2 Service Categories

```
GET /api/v1/services/categories/     🔒
```

Used by both apps for category selection/display.

---

# 7. 🔌 WebSocket — Real-Time Tracking

> Used by **both** apps during active service requests.

## Connection URL

```
ws://<host>/ws/tracking/request_<request_id>/?token=<access_token>
```

Example: `ws://localhost:8000/ws/tracking/request_42/?token=eyJ...`

Both driver and provider connect to the **same room**.

## Send — Location Update

```json
{
  "type": "location_update",
  "latitude": 9.0192,
  "longitude": 38.7525,
  "heading": 180.0,
  "speed": 45.0,
  "timestamp": "2026-03-17T12:30:00Z"
}
```

| Field | Type | Required |
|---|---|---|
| `type` | string | ✅ (must be `location_update`) |
| `latitude` | float | ✅ |
| `longitude` | float | ✅ |
| `heading` | float | — |
| `speed` | float | — |
| `timestamp` | string | — |

## Receive — Other User's Location

```json
{
  "type": "location_update",
  "user_id": 2,
  "latitude": 9.0180,
  "longitude": 38.7510,
  "heading": 90.0,
  "speed": 30.0,
  "timestamp": "2026-03-17T12:30:01Z"
}
```

## Tracking Flow

```
Driver App                    Server                  Provider App
    │── connect to ws room ──▶│◀── connect to ws room ──│
    │                         │                          │
    │  {"type":"location_update",                        │
    │   "lat":9.01,"lng":38.75}                          │
    │────────────────────────▶│                          │
    │                         │  broadcast to room       │
    │                         │─────────────────────────▶│
    │                         │                          │
    │                         │  {"type":"location_update",
    │                         │   "lat":9.02,"lng":38.76}│
    │                         │◀─────────────────────────│
    │◀────────────────────────│  broadcast to room       │
```

---

# 8. 📋 Data Models Reference

## User

| Field | Type | Notes |
|---|---|---|
| `id` | int | Auto PK |
| `phone_number` | string(15) | Unique, USERNAME_FIELD |
| `full_name` | string(255) | |
| `role` | string(20) | `DRIVER`, `SERVICE_PROVIDER`, `ADMIN` |
| `language` | string(2) | `EN`, `AM` |
| `is_verified` | bool | Phone OTP verified |
| `created_at` | datetime | Auto |

## DriverProfile

| Field | Type | Notes |
|---|---|---|
| `user` | FK → User | 1:1 |
| `car_make` | FK → CarMake | nullable |
| `car_model` | string(100) | |
| `plate_number` | string(20) | |
| `emergency_contact` | string(15) | |
| `last_inspection_date` | date | nullable |
| `rating_avg` | decimal(3,2) | Cached |
| `rating_count` | int | |

## ProviderProfile

| Field | Type | Notes |
|---|---|---|
| `user` | FK → User | 1:1 |
| `business_name` | string(255) | |
| `service_categories` | **M2M → ServiceCategory** | Multiple services |
| `service_specializations` | JSON list | e.g. `["toyota"]` |
| `location` | **PostGIS Point** | GPS coordinates |
| `address` | string(500) | |
| `business_license` | file | For verification |
| `tin_document` | file | For verification |
| `verification_status` | string | `PENDING`/`APPROVED`/`REJECTED`/`SUSPENDED` |
| `is_online` | bool | default false |
| `coverage_radius_km` | decimal(5,2) | default 10 |
| `working_hours` | JSON dict | `{"mon":"08:00-18:00"}` |
| `rating_avg` | decimal(3,2) | Cached from reviews |
| `rating_count` | int | |
| `subscription_status` | string | `ACTIVE`/`EXPIRED`/`NONE` |
| `subscription_end_date` | datetime | nullable |
| `service_bay_count` | int | |
| `staff_count` | int | |

## ServiceCategory

| Field | Type |
|---|---|
| `name` | string(100), unique |
| `description` | text |
| `icon` | image, nullable |
| `is_active` | bool |

## ServiceRequest

| Field | Type | Notes |
|---|---|---|
| `driver` | FK → User | |
| `provider` | FK → User | nullable until accepted |
| `category` | FK → ServiceCategory | nullable |
| `status` | string | State machine |
| `request_type` | string | `EMERGENCY` / `APPOINTMENT` |
| `description` | text | |
| `image` | image | nullable |
| `incident_location` | PostGIS Point | nullable |
| `incident_address` | string(500) | |
| `cancellation_reason` | text | |
| `idempotency_key` | UUID | nullable, unique |
| `completed_at` | datetime | nullable |

## Appointment

| Field | Type |
|---|---|
| `driver` | FK → User |
| `garage` | FK → User (provider) |
| `service_type` | string(255) |
| `scheduled_date` | datetime |
| `status` | string |
| `notes` | text |
| `rejection_reason` | text |

## Review

| Field | Type |
|---|---|
| `service_request` | 1:1 → ServiceRequest |
| `driver` | FK → User |
| `provider` | FK → User |
| `rating` | int (1-5) |
| `comment` | text |

## FavoriteProvider

| Field | Type |
|---|---|
| `driver` | FK → User |
| `provider` | FK → User |
| `order` | int |

Unique together: `(driver, provider)`

## SparePart

| Field | Type |
|---|---|
| `provider` | FK → User |
| `category` | FK → SparePartCategory |
| `name` | string(255) |
| `price` | decimal(10,2) |
| `quantity` | int |
| `description` | text |
| `is_available` | bool |

## Notification

| Field | Type |
|---|---|
| `user` | FK → User |
| `title` | string(255) |
| `message` | text |
| `notification_type` | string |
| `is_read` | bool |
| `related_object_id` | int, nullable |
| `related_object_type` | string |

## SubscriptionPlan

| Field | Type |
|---|---|
| `name` | string(100), unique |
| `description` | text |
| `price` | decimal(10,2) |
| `duration_days` | int |
| `features` | JSON list |
| `is_active` | bool |

## PaymentRecord

| Field | Type |
|---|---|
| `user` | FK → User |
| `plan` | FK → SubscriptionPlan |
| `amount` | decimal(10,2) |
| `currency` | string(3), default "ETB" |
| `status` | string (`PENDING`/`COMPLETED`/`FAILED`/`REFUNDED`) |
| `chapa_tx_ref` | string, unique |
| `subscription_start` | datetime |
| `subscription_end` | datetime |

## Entity Relationships

```
User ──1:1──▶ DriverProfile
     ──1:1──▶ ProviderProfile ──M:M──▶ ServiceCategory
     ──1:N──▶ ServiceRequest (as driver)
     ──1:N──▶ ServiceRequest (as provider)
     ──1:N──▶ Appointment (as driver / as garage)
     ──1:N──▶ Notification
     ──1:N──▶ FavoriteProvider
     ──1:N──▶ SparePart
     ──1:N──▶ CommonIssuePrice
     ──1:N──▶ PaymentRecord

ServiceRequest ──1:1──▶ Review
```

---

# 9. 🚀 Deployment

## Docker Services

| Service | Port | Description |
|---|---|---|
| `web` | 8000 | Django + Channels |
| `db` | 5432 | PostgreSQL + PostGIS |
| `redis` | 6379 | Cache, Channel Layer, Celery Broker |
| `celery_worker` | — | Background tasks |
| `celery_beat` | — | Scheduled tasks |

## Production Deploy

```bash
# 1. Server setup
curl -fsSL https://get.docker.com | sh

# 2. Clone & configure
git clone ... && cd RoadHero-Backend
cp .env.example .env
# Set DJANGO_SETTINGS_MODULE=config.settings.prod
# Set DJANGO_DEBUG=False
# Set strong passwords

# 3. Build & start
docker-compose up -d --build

# 4. Initialize
docker-compose exec web python manage.py migrate
docker-compose exec web python manage.py seed_data
docker-compose exec web python manage.py createsuperuser
docker-compose exec web python manage.py collectstatic --noinput
```

## Nginx Config

```nginx
server {
    listen 80;
    server_name api.roadhero.et;

    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /ws/ {
        proxy_pass http://localhost:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }

    location /static/ { alias /path/to/staticfiles/; }
    location /media/  { alias /path/to/media/; }
}
```

## Backup

```bash
docker-compose exec db pg_dump -U roadhero roadhero > backup_$(date +%Y%m%d).sql
```

---

# 10. Changelog

## [1.0.0] — 2026-03-17

- Phone-based JWT authentication with OTP verification
- 3 user roles: DRIVER, SERVICE_PROVIDER, ADMIN
- Service request state machine with race condition protection
- PostGIS nearby provider search with distance sorting
- Appointments with 2-hour advance booking
- Reviews with auto-cached provider ratings
- Favorite providers bookmarking
- Spare parts inventory management
- AI vehicle troubleshooting (OpenAI/Gemini)
- In-app notifications (6 types)
- Chapa payment integration with webhooks
- WebSocket real-time GPS tracking
- Admin dashboard, reports, provider verification
- Seed data command (20 car makes, 7 service categories, 9 part categories, 3 plans)
- Docker Compose with PostGIS, Redis, Celery
- Standard `{success, data, error}` response format
