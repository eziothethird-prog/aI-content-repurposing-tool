# ARCHITECTURE — ContentFlow

> Dokumen arsitektur sistem untuk MVP. Bagian paling penting & paling reusable ada di
> **§3 Pola Adapter AI Provider** — dirancang agar bisa dipahami sekali baca.

---

## 1. Ringkasan Sistem

ContentFlow adalah aplikasi **Next.js 14 (App Router)** full-stack tunggal: frontend dan
backend hidup di repo & deployment yang sama. Tidak ada server terpisah untuk MVP — backend
diimplementasikan sebagai **Route Handlers**. Data persisten disimpan di **PostgreSQL** via
**Prisma ORM**. Generasi konten didelegasikan ke **AI provider yang dapat dipertukarkan** di
balik satu abstraksi.

**Tech stack:**

| Layer    | Teknologi                                         | Alasan                                                        |
| -------- | ------------------------------------------------- | ------------------------------------------------------------- |
| Frontend | Next.js 14 (App Router), TypeScript, Tailwind CSS | SSR/CSR fleksibel, DX cepat, styling utility konsisten        |
| Backend  | Next.js Route Handlers                            | Tanpa server terpisah; deploy & maintenance minimal untuk MVP |
| ORM      | Prisma                                            | Type-safe, migrasi mudah, cocok dengan TypeScript strict      |
| Database | PostgreSQL (managed)                              | Relasional, andal, JSON column untuk hasil per platform       |
| AI       | NVIDIA NIM (dev) / Anthropic Claude (prod)        | Hemat kredit saat dev, kualitas tinggi saat prod              |
| Deploy   | Vercel + Neon                                     | Integrasi first-class Next.js + Postgres serverless           |

---

## 2. Alur Data

```
Input pengguna
  → Frontend Next.js (form: konten, platform[], tone)
    → API Route Handler  POST /api/generate  (validasi input)
      → Adapter AI Provider  generateContent()  (Claude ATAU NVIDIA NIM)
        → PostgreSQL via Prisma  (simpan hasil generate)
      ← Respons JSON (hasil per platform)
    ← Render kartu per platform ke client
```

### Diagram alur (mermaid)

```mermaid
sequenceDiagram
    participant U as Pengguna
    participant FE as Next.js Frontend
    participant API as Route Handler /api/generate
    participant AD as AI Adapter (generateContent)
    participant P as Provider (NVIDIA / Anthropic)
    participant DB as PostgreSQL (Prisma)

    U->>FE: Isi konten, pilih platform + tone
    FE->>FE: Validasi client (panjang, min 1 platform)
    FE->>API: POST /api/generate { content, platforms[], tone }
    API->>API: Validasi server (zod)
    API->>AD: generateContent(input)
    AD->>P: Panggil provider terpilih (env AI_PROVIDER)
    P-->>AD: Hasil terstruktur (JSON per platform)
    AD-->>API: GenerateResult
    API->>DB: prisma.generation.create(...)
    DB-->>API: record tersimpan
    API-->>FE: 200 { results per platform }
    FE-->>U: Render kartu per platform + tombol copy
```

---

## 3. Pola Adapter AI Provider ⭐

**Tujuan:** aplikasi mendukung dua provider yang dapat dipertukarkan lewat env
`AI_PROVIDER`, **tanpa pernah menyentuh kode pemanggil** saat berganti provider.

- `nvidia` → **NVIDIA NIM** (`https://integrate.api.nvidia.com/v1`), endpoint
  OpenAI-compatible. Dipakai selama development/testing lokal agar tidak membakar kredit
  berbayar. Free tier ~40 req/menit; **bukan** untuk production.
- `anthropic` → **Claude API** (`@anthropic-ai/sdk`). Dipakai untuk demo publik/production
  karena kualitas output & kepatuhan format JSON terstruktur yang lebih reliable.

### Kontrak bersama (sketsa interface — **bukan** implementasi penuh)

```typescript
// lib/ai/types.ts
export type Platform = "linkedin" | "twitter" | "instagram";
export type Tone = "profesional" | "santai" | "storytelling";

export interface GenerateInput {
  content: string;
  platforms: Platform[];
  tone: Tone;
}

// Hasil: hanya berisi key untuk platform yang diminta — BUKAN ketiganya selalu ada.
// Partial di sini bukan detail kosmetik: mencerminkan perilaku nyata (user boleh
// pilih 1-2 platform saja) dan harus tetap sinkron dengan skema zod di
// lib/ai/output-schema.ts (semua field .optional()) yang memvalidasi respons provider.
export type GenerateOutput = Partial<Record<Platform, string>>;

// Kontrak yang WAJIB dipenuhi setiap adapter provider.
export interface AIProvider {
  readonly name: "nvidia" | "anthropic";
  generateContent(input: GenerateInput): Promise<GenerateOutput>;
}
```

```typescript
// lib/ai/index.ts — factory: satu-satunya tempat yang tahu provider mana yang aktif.
import { nvidiaAdapter } from "./nvidia";
import { anthropicAdapter } from "./anthropic";
import type { AIProvider } from "./types";

export function getAIProvider(): AIProvider {
  switch (process.env.AI_PROVIDER) {
    case "anthropic":
      return anthropicAdapter;
    case "nvidia":
      return nvidiaAdapter;
    default:
      throw new Error(`AI_PROVIDER tidak dikenal: ${process.env.AI_PROVIDER}`);
  }
}
```

**Kode pemanggil tidak pernah tahu provider mana yang dipakai:**

```typescript
// app/api/generate/route.ts (inti)
const provider = getAIProvider();
const results = await provider.generateContent({ content, platforms, tone });
// ...simpan via Prisma, kembalikan results
```

> **Poin kunci portfolio:** menambah provider ketiga (mis. OpenAI, Gemini) hanya berarti
> membuat satu file adapter baru yang mengimplementasikan `AIProvider`, lalu menambah satu
> `case` di factory. Tidak ada kode UI atau route yang berubah. Lihat CLAUDE.md untuk
> langkah pastinya.

### Kenapa dua adapter, bukan satu SDK OpenAI-compatible?

NVIDIA NIM OpenAI-compatible sehingga bisa dipanggil dengan SDK `openai`, sedangkan Anthropic
memakai `@anthropic-ai/sdk` dengan bentuk request/response berbeda (mis. `system` prompt &
blok `content`). Adapter menyeragamkan keduanya ke kontrak `AIProvider` yang sama, termasuk
parsing output menjadi `GenerateOutput` per platform.

---

## 4. Struktur Folder (Next.js 14 App Router)

```
contentflow/
├── app/
│   ├── layout.tsx                 # Root layout + Tailwind
│   ├── page.tsx                   # Halaman utama (form + hasil)
│   ├── history/
│   │   └── page.tsx               # Daftar riwayat generate
│   └── api/
│       └── generate/
│           └── route.ts           # POST: validasi → adapter → simpan → respons
├── components/
│   ├── ContentInput.tsx           # Textarea + character counter
│   ├── PlatformSelector.tsx       # Toggle multi-select platform
│   ├── ToneSelector.tsx           # Single-select tone
│   ├── GenerateButton.tsx         # Tombol + loading/disabled state
│   ├── ResultCard.tsx             # Kartu per platform + copy button
│   └── HistoryList.tsx            # Render riwayat
├── lib/
│   ├── ai/
│   │   ├── types.ts               # Kontrak AIProvider + tipe bersama
│   │   ├── index.ts               # Factory getAIProvider()
│   │   ├── nvidia.ts              # Adapter NVIDIA NIM (OpenAI-compatible)
│   │   ├── anthropic.ts           # Adapter Claude
│   │   └── prompt.ts              # Builder prompt per platform + tone
│   ├── validation.ts              # Skema zod (input generate)
│   ├── prisma.ts                  # Prisma client singleton (driver adapter, lihat DATABASE.md §5)
│   └── generated/prisma/          # Output generator Prisma — di-gitignore, jangan diedit manual
├── prisma/
│   └── schema.prisma              # Model Generation (lihat DATABASE.md)
├── .env.example
├── PRD.md
├── ARCHITECTURE.md
├── DATABASE.md
├── DEPLOYMENT.md
├── TODO.md
└── CLAUDE.md
```

---

## 5. Alasan Pilihan Teknologi Utama

- **Next.js 14 App Router** — satu codebase untuk UI + API, streaming/SSR bila diperlukan,
  dan deploy mulus ke Vercel. Menghindari overhead memelihara backend terpisah untuk MVP.
- **TypeScript strict** — kontrak `AIProvider` & tipe `Platform`/`Tone` menjadi jaminan
  compile-time; kesalahan bentuk data ketahuan lebih awal.
- **Tailwind CSS** — styling cepat & konsisten tanpa berpindah file, cocok untuk UI kartu
  yang seragam.
- **Prisma + PostgreSQL** — type-safe query, migrasi deklaratif, dan dukungan kolom `Json`
  untuk menyimpan hasil per platform tanpa tabel anak.
- **Adapter pattern untuk AI** — memisahkan "apa yang di-generate" dari "siapa yang
  meng-generate", membuat provider swap gratis dan menjadi highlight portfolio.

---

## 6. Penanganan Error (ringkas)

- Validasi input berlapis: client (UX cepat) + server via `zod` (sumber kebenaran).
- Error provider (rate limit NVIDIA, timeout) ditangkap di route dan dikembalikan sebagai
  respons error terstruktur → dirender inline di UI, input pengguna tidak hilang.
- Kegagalan parse JSON dari provider diperlakukan sebagai error generate (bukan crash).
