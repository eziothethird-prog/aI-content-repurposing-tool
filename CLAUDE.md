# CLAUDE.md — Instruksi Proyek ContentFlow

> Instruksi level proyek untuk Claude Code. **Ikuti otomatis di setiap sesi** pada repo ini.

---

## Ringkasan Proyek

**ContentFlow** — AI content repurposing tool. Satu artikel/transcript → versi konten khusus
per platform (LinkedIn, X/Twitter, Instagram). Proyek **portfolio/demo**. Baca `PRD.md`,
`ARCHITECTURE.md`, `DATABASE.md`, `DEPLOYMENT.md`, dan `TODO.md` untuk konteks penuh sebelum
mengubah kode.

## Tech Stack

- **Frontend:** Next.js 14 (App Router), TypeScript, Tailwind CSS
- **Backend:** Next.js Route Handlers (tanpa server terpisah)
- **ORM/DB:** Prisma + PostgreSQL (Neon)
- **AI:** NVIDIA NIM (dev) / Anthropic Claude (production), di balik satu adapter
- **Deploy:** Vercel + Neon

## Ekspektasi TypeScript

- **`strict: true` wajib.** Tidak ada `any` implisit. Hindari `any` eksplisit — pakai tipe
  yang benar atau `unknown` + narrowing.
- Semua boundary I/O (API route, adapter AI) memakai tipe eksplisit dari `lib/ai/types.ts`.
- Validasi input eksternal dengan `zod`; jangan percaya bentuk data dari client/provider.

## Konvensi Penamaan

- **Komponen React:** `PascalCase` (`ResultCard.tsx`).
- **Fungsi/variabel:** `camelCase` (`generateContent`).
- **Tipe/interface:** `PascalCase` (`AIProvider`, `GenerateInput`).
- **File util/lib:** `camelCase` atau `kebab-case` konsisten dengan folder (`prisma.ts`).
- **Enum value & literal union** (Platform/Tone/Provider): lowercase (`"linkedin"`,
  `"profesional"`, `"nvidia"`) — harus konsisten dengan enum Prisma & validasi zod.

## Adapter AI Provider (bagian paling penting)

- Lokasi: **`lib/ai/`**
  - `types.ts` — kontrak `AIProvider` + tipe bersama (`Platform`, `Tone`, I/O)
  - `index.ts` — factory `getAIProvider()` (memilih via `process.env.AI_PROVIDER`)
  - `nvidia.ts` — adapter NVIDIA NIM (OpenAI-compatible)
  - `anthropic.ts` — adapter Claude (`@anthropic-ai/sdk`)
  - `prompt.ts` — builder prompt per platform + tone
- **Kode pemanggil (route/UI) TIDAK boleh tahu provider mana yang aktif.** Selalu lewat
  `getAIProvider().generateContent(...)`.

### Cara menambah provider ketiga (mis. OpenAI/Gemini)

1. Buat `lib/ai/<provider>.ts` yang mengimplementasikan interface `AIProvider`.
2. Tambahkan satu `case` di factory `lib/ai/index.ts`.
3. Tambahkan nilai baru ke enum `Provider` di `schema.prisma` + buat migrasi.
4. Tambahkan env key yang relevan di `.env.example` & DEPLOYMENT.md.
5. **Jangan** menyentuh komponen UI atau `route.ts` — jika perlu, berarti abstraksi bocor.

## Aturan Alur Kerja

- **`TODO.md` adalah sumber kebenaran progres.** Centang (`[x]`) setiap tugas **begitu
  selesai**, di sesi yang sama. Jangan biarkan checkbox tertinggal.
- Jika menambah tugas baru yang sah dalam scope MVP, tambahkan ke `TODO.md` di hari yang
  sesuai.
- Ikuti urutan hari di `TODO.md` kecuali ada alasan kuat; jangan lompat ke UI sebelum
  adapter AI berfungsi.

## Jangan Lakukan (jaga scope MVP)

- ❌ **Jangan scaffold autentikasi** (NextAuth/Clerk/dsb.). Riwayat MVP global, tanpa auth.
- ❌ **Jangan integrasi pembayaran** (Stripe/billing/subscription).
- ❌ **Jangan fitur auto-posting / scheduling** ke platform sosial.
- ❌ Jangan menambah platform/tone baru tanpa diminta.
- ❌ Jangan mengganti tech stack inti tanpa diskusi.

> Ide di luar scope → catat di backlog `PRD.md` ("pertimbangan masa depan"), **jangan**
> dikerjakan di MVP.

## Catatan Provider di Production

- Production **harus** `AI_PROVIDER=anthropic`. `nvidia` hanya untuk dev/testing lokal
  (free tier ~40 req/menit, bukan untuk production). Lihat DEPLOYMENT.md.

## Catatan Khusus Prisma 7 (jangan tulis kode Prisma versi lama)

Proyek ini terinstal Prisma **7.8.0** (rewrite besar, query engine pindah ke TypeScript).
Ini mengubah beberapa hal secara fundamental dibanding kebiasaan Prisma 5/6 — jangan tulis
pola lama berikut:

- `new PrismaClient()` **tanpa** `adapter` akan **throw saat startup**, bukan sekadar warning.
- `import { PrismaClient } from "@prisma/client"` **tidak akan resolve** di proyek ini —
  generator schema pakai `output` kustom (`../lib/generated/prisma`), jadi `PrismaClient`
  hanya bisa diimpor dari `lib/generated/prisma/client` (lihat `lib/prisma.ts`), bukan dari
  paket `@prisma/client`.
- `PrismaNeon` (dari `@prisma/adapter-neon`) menerima **objek config** (`{ connectionString }`),
  **bukan** instance `Pool` — `new PrismaNeon(pool)` gagal type-check di versi ini.
- Koneksi CLI (`migrate`, `generate`, `studio`) dikonfigurasi di **`prisma.config.ts`** (root
  project), bukan `url` di blok `datasource` pada `schema.prisma`. `.env` tidak otomatis
  ke-load oleh Prisma CLI — `prisma.config.ts` meng-import `dotenv/config` secara eksplisit.
- `lib/prisma.ts` men-set `neonConfig.webSocketConstructor = ws` (paket `ws` + `@types/ws`)
  karena adapter Neon connect lewat WebSocket; jangan hilangkan ini meski Node.js lokal
  sudah punya `WebSocket` global, karena runtime Node di Vercel tidak dijamin sama.

Kalau ragu soal API adapter/generator, cek `node_modules/@prisma/adapter-neon/dist/index.d.ts`
langsung daripada mengandalkan contoh kode dari sumber lain — API-nya berubah antar versi
major Prisma.
