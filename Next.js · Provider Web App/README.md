<div align="center">

<img src="https://img.shields.io/badge/roadhero--provider--webapp-Next.js%20Provider%20Portal-000000?style=for-the-badge&logo=next.js&logoColor=white" alt="roadhero-provider-webapp" />

<br />

[![Next.js](https://img.shields.io/badge/Next.js-16.1.6-000000?style=flat-square&logo=next.js)](https://nextjs.org/)
[![React](https://img.shields.io/badge/React-19.2-61DAFB?style=flat-square&logo=react)](https://react.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.x-3178C6?style=flat-square&logo=typescript)](https://www.typescriptlang.org/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind%20CSS-4.x-06B6D4?style=flat-square&logo=tailwindcss)](https://tailwindcss.com/)
[![Axios](https://img.shields.io/badge/Axios-1.13-5A29E4?style=flat-square)](https://axios-http.com/)
[![Leaflet](https://img.shields.io/badge/Leaflet-1.9-199900?style=flat-square)](https://leafletjs.com/)

<br />

The web portal for garage owners and service providers on the RoadHero platform. Provides a complete business management dashboard — accept incoming jobs, manage technicians, build service quotes from live inventory, track revenue, and monitor performance analytics.

<br />

[Features](#features) · [Pages](#pages) · [Architecture](#architecture) · [API Service Layer](#api-service-layer) · [Setup](#local-development) · [Configuration](#configuration)

</div>

---

## Features

| Feature | Description |
|---------|-------------|
| Job queue | Live queue of incoming service requests. Accept or reject with a single click. Assign to a specific technician. |
| Real-time tracking | Map view showing the assigned technician's GPS position and job status as it updates. |
| Quote engine | Build itemized service quotes with labor entries and spare parts from the inventory catalogue. Submit to the driver; respond to rejections with a revised quote. |
| Technician management | Create technician sub-accounts with PIN authentication. View active status, current job, and performance history. |
| Inventory management | Manage a spare parts catalogue with quantities. Parts link directly to quote line items for automatic stock deduction on quote approval. |
| Revenue tracking | Log walk-in revenue alongside in-app jobs. View transaction history. Export as CSV. |
| Analytics dashboard | Revenue trends, job counts, active technician load, top-selling parts, and category breakdowns. |
| Subscription management | View current plan, days remaining, and upgrade options. |
| Reviews | View and reply to driver reviews. Mark resolved. |
| Notifications | In-portal notification drawer for new jobs, quote responses, and system alerts. |
| Operations | Job history with status filters and full job detail view. |
| Multi-language | English and Amharic (via `useLanguage` hook with full string map). |
| Dark mode | System-aware theme toggle via `useTheme` hook. |

---

## Pages

All pages are inside `src/app/` using Next.js 16 App Router. Protected pages are under `/provider/*` with a shared `layout.tsx` that enforces authentication.

### Auth Pages (`/auth/*`)

| Route | File | Description |
|-------|------|-------------|
| `/auth/login` | `auth/login/page.tsx` | Phone + password login |
| `/auth/register` | `auth/register/page.tsx` | Provider registration form (name, phone, password) |
| `/auth/register/success` | `auth/register/success/page.tsx` | Registration success — OTP or next step |
| `/auth/verify-otp` | `auth/verify-otp/page.tsx` | OTP verification screen |
| `/auth/pending` | `auth/pending/page.tsx` | Account pending admin verification |
| `/auth/support` | `auth/support/page.tsx` | Support link for auth-stage issues |

### Provider Portal (`/provider/*`)

| Route | File | Description |
|-------|------|-------------|
| `/provider/dashboard` | `dashboard/page.tsx` | KPI cards, revenue chart, recent activity, tech load |
| `/provider/queue` | `queue/page.tsx` | Live incoming job queue with accept/reject actions |
| `/provider/operations` | `operations/page.tsx` | Job management — filter by status, assign technician |
| `/provider/tracker` | `tracker/page.tsx` | Real-time map tracking for a selected active job |
| `/provider/history` | `history/page.tsx` | Completed and cancelled job history |
| `/provider/inventory` | `inventory/page.tsx` | Spare parts list, add new part, stock levels |
| `/provider/inventory/[id]` | `inventory/[id]/page.tsx` | Part detail — update quantity, pricing, restock |
| `/provider/technicians` | `technicians/page.tsx` | Technician sub-account list, create new technician |
| `/provider/technicians/[id]` | `technicians/[id]/page.tsx` | Technician detail — status, current job, history |
| `/provider/revenue` | `revenue/page.tsx` | Transaction list, walk-in income logger, CSV export |
| `/provider/reviews` | `reviews/page.tsx` | Driver reviews, reply form, resolve action |
| `/provider/services` | `services/page.tsx` | Service offerings and pricing catalogue |
| `/provider/services/[id]` | `services/[id]/page.tsx` | Service offer detail and edit |
| `/provider/subscription` | `subscription/page.tsx` | Current plan, expiry, upgrade CTA |
| `/provider/messages` | `messages/page.tsx` | Support thread messaging |
| `/provider/notifications` | `notifications/page.tsx` | Full notification list |
| `/provider/settings` | `settings/page.tsx` | Profile settings, gallery, social links, password change |
| `/provider/support` | `support/page.tsx` | Open support ticket from within the portal |

### Public Pages

| Route | Description |
|-------|-------------|
| `/` | Landing page |
| `/privacy` | Privacy policy |
| `/terms` | Terms of service |
| `/support` | Public support contact |

---

## Architecture

```
src/
├── app/                    # Next.js App Router
│   ├── auth/               # Unauthenticated pages
│   ├── provider/           # Authenticated provider portal (layout.tsx enforces auth)
│   │   └── layout.tsx      # Sidebar navigation, notification drawer, auth guard
│   ├── layout.tsx          # Root layout
│   └── page.tsx            # Landing page
│
├── components/             # Shared UI components
│   ├── DashboardHeader.tsx     # Top bar with user info and notification bell
│   ├── ProviderSidebar.tsx     # Left navigation sidebar
│   ├── InteractiveMap.tsx      # Leaflet map (job tracking)
│   ├── Map.tsx                 # Static map display
│   ├── NotificationDrawer.tsx  # Slide-over notification panel
│   ├── Toast.tsx               # Toast notification system
│   ├── Logo.tsx                # RoadHero logo component
│   ├── PublicHeader.tsx        # Header for public (non-portal) pages
│   ├── PublicFooter.tsx        # Footer for public pages
│   └── modals/
│       └── IncomeModal.tsx     # Walk-in income logging modal
│
├── hooks/
│   ├── useLanguage.tsx         # Translation hook — EN / AM string map
│   └── useTheme.tsx            # Dark / light mode management
│
├── lib/
│   ├── axios.ts                # Axios instance with JWT auth interceptor + auto-refresh
│   └── cloudinary.ts           # Cloudinary config for image uploads
│
└── services/
    ├── api.service.ts          # All API calls — typed functions per feature area
    ├── cloudinary.service.ts   # Cloudinary upload wrapper
    └── upload.service.ts       # File upload orchestration
```

---

## API Service Layer

All backend calls are centralized in `src/services/api.service.ts`. Functions are grouped by feature and return typed responses. The file is imported by page components — no raw `axios` calls in pages.

### Service Groups

**`authService`**
```typescript
authService.register(payload: RegisterPayload)
authService.login(payload: LoginPayload)
authService.logout()
authService.verifyOtp(phone, otp)
```

**`onboardingService`**
```typescript
onboardingService.updateBusiness(payload: BusinessOnboardingPayload)
onboardingService.updateLocation(payload: LocationOnboardingPayload)
onboardingService.submitVerification(payload: VerificationPayload)
```

**`providerService`**
```typescript
providerService.getProfile()
providerService.updateProfileSettings(payload: ProfileSettingsPayload)
providerService.changePassword(payload: ChangePasswordPayload)
providerService.updateNotificationPreferences(prefs)
providerService.getOnlineStatus()
providerService.toggleOnlineStatus()
```

**`jobService`**
```typescript
jobService.getPendingJobs()
jobService.getActiveJobs()
jobService.acceptJob(jobId, etaMinutes, technicianId?)
jobService.rejectJob(jobId, reason)
jobService.updateJobStatus(jobId, status)
jobService.finalizeJob(jobId, payload)
jobService.getJobDetail(jobId)
jobService.createQuote(jobId)
```

**`technicianService`**
```typescript
technicianService.createTechnician(payload)
technicianService.listTechnicians()
technicianService.getTechnicianDetail(id)
technicianService.updateTechnician(id, payload)
technicianService.deleteTechnician(id)
```

**`inventoryService`**
```typescript
inventoryService.listParts()
inventoryService.createPart(payload)
inventoryService.updatePart(id, payload)
inventoryService.deletePart(id)
inventoryService.restockPart(id, quantity)
```

**`revenueService`**
```typescript
revenueService.getTransactions(params?)
revenueService.logWalkInRevenue(payload)
revenueService.exportCsv()
```

**`reviewService`**
```typescript
reviewService.getReviews(params?)
reviewService.replyToReview(id, message)
reviewService.resolveReview(id)
```

**`subscriptionService`**
```typescript
subscriptionService.getStatus()
subscriptionService.getPlans()
subscriptionService.subscribe(planId)
```

**`analyticsService`**
```typescript
analyticsService.getDashboardMetrics()
analyticsService.getProviderAnalytics()
```

**`notificationService`**
```typescript
notificationService.getNotifications()
notificationService.markRead(id)
notificationService.markAllRead()
```

### Axios Interceptor

`src/lib/axios.ts` handles JWT auth automatically:

- Attaches `Authorization: Bearer {token}` to every request from localStorage
- Intercepts `401` responses and attempts a token refresh via `/provider/auth/token/refresh/`
- Queues concurrent requests during token refresh to prevent race conditions
- Redirects to `/auth/login` if refresh fails

---

## Local Development

### Prerequisites

- Node.js 20+
- A running instance of `roadhero-backend` (local or `https://roadhero.online`)

### Setup

```bash
git clone https://github.com/your-org/roadhero.git
cd roadhero/roadhero-provider-webapp

npm install
```

Create `.env.local`:

```bash
NEXT_PUBLIC_API_BASE_URL=http://localhost:8000/api/v1
NEXT_PUBLIC_WS_BASE_URL=ws://localhost:8000/ws
NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME=your_cloud_name
NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET=your_upload_preset
```

Run the dev server:

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000).

### Build for Production

```bash
npm run build
npm start
```

### Lint

```bash
npm run lint
```

---

## Configuration

### Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `NEXT_PUBLIC_API_BASE_URL` | Yes | Backend REST API base URL |
| `NEXT_PUBLIC_WS_BASE_URL` | Yes | WebSocket base URL for tracking |
| `NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME` | For uploads | Cloudinary cloud name |
| `NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET` | For uploads | Unsigned upload preset |

### Auth Token Storage

Tokens are stored in `localStorage` under the keys `rh_access_token` and `rh_refresh_token`. The axios interceptor reads and updates these keys on every request cycle.

---

## Key Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `next` | 16.1.6 | App Router, SSR, routing |
| `react` | 19.2.3 | UI library |
| `typescript` | 5.x | Type safety |
| `tailwindcss` | 4.x | Utility-first CSS |
| `axios` | ^1.13.6 | HTTP client with interceptors |
| `leaflet` | ^1.9.4 | Interactive maps (OpenStreetMap) |
| `react-leaflet` | ^5.0.0 | React bindings for Leaflet |
| `framer-motion` | ^12.36.0 | Animations and transitions |
| `lucide-react` | ^0.577.0 | Icon library |
| `clsx` | ^2.1.1 | Conditional class name utility |
| `tailwind-merge` | ^3.5.0 | Merge Tailwind classes safely |

---

## License

MIT — see [LICENSE](../LICENSE)
