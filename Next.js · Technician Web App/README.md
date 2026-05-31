<div align="center">

<img src="https://img.shields.io/badge/roadhero--technician--webapp-Next.js%20Technician%20Portal-000000?style=for-the-badge&logo=next.js&logoColor=white" alt="roadhero-technician-webapp" />

<br />

[![Next.js](https://img.shields.io/badge/Next.js-16.2.4-000000?style=flat-square&logo=next.js)](https://nextjs.org/)
[![React](https://img.shields.io/badge/React-19-61DAFB?style=flat-square&logo=react)](https://react.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.x-3178C6?style=flat-square&logo=typescript)](https://www.typescriptlang.org/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind%20CSS-3.x-06B6D4?style=flat-square&logo=tailwindcss)](https://tailwindcss.com/)

<br />

The field-facing web portal for technicians employed by RoadHero service providers. Technicians log in with a PIN (no password required), view their assigned jobs, update job status in real time, build service quotes, and navigate to driver locations via a built-in map.

</div>

---

## What This App Does

A technician opens this portal on a tablet or phone browser at the start of their shift. They log in with their phone number and a 4-digit PIN set by their garage owner. From there they can:

- See all jobs currently assigned to them
- Update the job status as they work through the repair (EN_ROUTE → ARRIVED → DIAGNOSING → IN_PROGRESS → COMPLETED)
- Open a map showing the driver's location and navigate to them
- Build a service quote with labor and spare parts from the garage inventory
- Review quote history for any job
- View completed job history and earnings

---

## Architecture

The app is intentionally lightweight. There is no Redux or BLoC — state is managed with three React Context providers that wrap the entire app:

| Context | File | Responsibility |
|---------|------|----------------|
| `AuthContext` | `context/AuthContext.tsx` | PIN login, token storage, logout, current technician profile |
| `JobsContext` | `context/JobsContext.tsx` | Active and historical job list, status update actions, polling |
| `QuoteContext` | `context/QuoteContext.tsx` | Quote creation, line item management, quote submission |

All components import from these contexts directly. There is no service layer file — API calls are made inside the context providers.

```
src/
├── app/
│   ├── layout.tsx          # Root layout — wraps app in all three Context providers
│   ├── page.tsx            # Entry — routes to Login or Dashboard based on auth state
│   ├── globals.css
│   └── favicon.ico
│
├── components/             # One file per screen/view
│   ├── Login.tsx           # PIN login form
│   ├── Dashboard.tsx       # Home screen — job summary cards
│   ├── ActiveJobs.tsx      # List of currently assigned jobs
│   ├── JobHistory.tsx      # Completed job list with earnings
│   ├── JobMap.tsx          # Map container (handles SSR boundary)
│   ├── JobMapInner.tsx     # Leaflet map — driver pin, technician navigation
│   ├── LiveNavigation.tsx  # Navigation container (handles SSR boundary)
│   ├── LiveNavigationInner.tsx  # Turn-by-turn style live nav view
│   ├── Profile.tsx         # Technician profile and PIN change
│   ├── QuoteModal.tsx      # Create and edit a service quote
│   └── QuoteDetailModal.tsx     # Read-only quote detail view
│
└── context/
    ├── AuthContext.tsx
    ├── JobsContext.tsx
    └── QuoteContext.tsx
```

---

## How to Run

### Prerequisites

- Node.js 20+
- A running `roadhero-backend` instance (local or production)

### Install

```bash
cd roadhero-technician-webapp
npm install
```

### Environment

Create `.env.local` in the project root:

```bash
NEXT_PUBLIC_API_BASE_URL=http://localhost:8000/api/v1
```

For production, point this at `https://roadhero.online/api/v1`.

### Development

```bash
npm run dev
```

Open [http://localhost:3001](http://localhost:3001) (or whichever port Next.js assigns if 3000 is taken by the provider webapp).

### Production Build

```bash
npm run build
npm start
```

---

## How to Use

### Logging In

Technicians do not have passwords. They log in with:

- **Phone number** — the number registered by their garage owner
- **PIN** — the 4-digit PIN set when the garage owner created their account

The garage owner creates technician accounts from the Provider Portal under **Technicians → Add Technician**.

### Job Status Flow

Once logged in, the technician works through this status sequence for each job:

```
EN_ROUTE  →  ARRIVED  →  DIAGNOSING  →  IN_PROGRESS  →  COMPLETED
```

Each status update is sent to the backend immediately and triggers a real-time WebSocket push to the driver's app. The technician taps the status button on the Active Jobs screen to advance the job.

### Creating a Quote

1. Open any active job from the **Active Jobs** screen.
2. Tap **Create Quote** — this opens `QuoteModal`.
3. Add line items:
   - **Labor** — description and price, entered manually.
   - **Part** — select from the garage's inventory catalogue; quantity is set here and deducted automatically when the driver approves the quote.
4. Tap **Submit to Driver** — the driver receives a push notification with the itemized total.
5. If the driver rejects, the quote can be revised once and resubmitted.

### Map and Navigation

Tap **Navigate** on any active job to open the map. The driver's location pin is shown. The `LiveNavigation` view provides a heading and estimated distance. Tap the external navigation button to hand off to Google Maps or Apple Maps.

---

## API Endpoints Used

The technician portal talks to the `/api/v1/provider/tech/` namespace on the backend:

| Action | Endpoint |
|--------|----------|
| Login | `POST /provider/auth/tech/login` |
| List assigned jobs | `GET /provider/tech/jobs/` |
| Update job status | `PATCH /provider/tech/jobs/{id}/status` |
| Create quote | `POST /provider/jobs/{id}/quotes` |
| Add quote item | `POST /provider/quotes/{id}/items` |
| Submit quote | `POST /provider/quotes/{id}/submit` |
| Get inventory | `GET /provider/inventory/` |
| View profile | `GET /provider/tech/profile` |

---

## Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `next` | 16.2.4 | App Router, routing |
| `react` | 19.x | UI library |
| `typescript` | 5.x | Type safety |
| `tailwindcss` | 3.x | Utility-first CSS |
| `leaflet` | ^1.9.4 | Map rendering (OpenStreetMap) |
| `react-leaflet` | ^5.0.0 | React bindings for Leaflet |
| `lucide-react` | ^1.14.0 | Icons |

---

## License

MIT — see [LICENSE](../LICENSE)
