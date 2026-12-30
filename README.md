# YOUR_COACHING_NAME — Coaching Management System

Private, login-protected Coaching Management Website built with Next.js (App Router), TypeScript, Tailwind CSS, and Supabase (free-tier compatible).

> **Current Status:** Phase 1 (Project Initialization). Database migrations, authentication, and Student/Admin portals are planned for subsequent phases.

## Tech Stack

- **Framework:** Next.js (App Router) + TypeScript (strict)
- **Styling:** Tailwind CSS (Light & Dark theme design tokens)
- **Backend / Auth / DB:** Supabase (PostgreSQL + Auth + RLS)
- **Validation:** Zod
- **Linting & Formatting:** ESLint + Prettier

## Project Structure

```text
├── coaching_website_antigravity_full_plan.md
├── supabase/
│   └── migrations/          # Version-controlled SQL migrations (Phase 2+)
├── src/
│   ├── app/                 # Next.js App Router pages, layouts, and global CSS
│   ├── components/
│   │   ├── layout/          # Responsive shell and navigation foundations
│   │   └── ui/              # Reusable accessible UI primitives
│   ├── hooks/               # Reusable React client hooks
│   ├── lib/                 # Constants, env validation, formatting, utilities
│   ├── services/            # Server/data service boundaries
│   ├── styles/              # Design system CSS variables (Light/Dark tokens)
│   └── types/               # Shared TypeScript interfaces and domain types
├── .env.example             # Environment variable placeholders (never commit .env.local)
└── package.json
```

## Local Setup

1. **Install dependencies**

   ```bash
   npm install
   ```

2. **Configure environment variables**

   Copy `.env.example` to `.env.local` and replace all placeholders with your Supabase project credentials:

   ```bash
   cp .env.example .env.local
   ```

   - Never commit `.env.local` or any secret keys to Git.
   - `SUPABASE_SERVICE_ROLE_KEY` must remain server-only.

3. **Start the development server**

   ```bash
   npm run dev
   ```

   Open `http://localhost:3000` in your browser.

## Available Scripts

- `npm run dev` — Start local Next.js development server
- `npm run build` — Create production build
- `npm run start` — Start production server
- `npm run lint` — Run ESLint checks
- `npm run typecheck` — Run TypeScript compiler checks (`tsc --noEmit`)
- `npm run format` — Format source files with Prettier
- `npm run format:check` — Verify Prettier formatting
