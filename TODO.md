# TODO — ContentFlow

> Rencana build **5 hari kerja fokus** oleh satu developer full-stack level menengah.
> Tiap checkbox ≈ satu sesi kerja (~1–2 jam). **Centang tiap tugas begitu selesai**
> (lihat aturan di CLAUDE.md).

---

## Hari 1 — Fondasi & Setup

- [ ] Inisialisasi proyek Next.js 14 (App Router) + TypeScript (strict) + Tailwind CSS
- [ ] Setup ESLint/Prettier + struktur folder sesuai ARCHITECTURE.md
- [ ] Buat database Neon + isi `.env` (`DATABASE_URL`) & `.env.example`
- [ ] Setup Prisma: `schema.prisma` (model `Generation`) + `npx prisma migrate dev --name init`
- [ ] Buat `lib/prisma.ts` (Prisma client singleton) + verifikasi koneksi

## Hari 2 — Abstraksi AI Provider (inti proyek) ⭐

- [ ] Definisikan kontrak di `lib/ai/types.ts` (`AIProvider`, `Platform`, `Tone`, I/O;
      `GenerateOutput` = `Partial<Record<Platform, string>>`, bukan wajib semua key)
- [ ] Buat `lib/ai/prompt.ts` (builder prompt per platform + tone)
- [ ] Buat `lib/ai/output-schema.ts` — skema zod `GenerateOutput` (semua field
      `.optional()`, sinkron dengan tipe di `types.ts`) + fallback ekstraksi JSON
      (regex/strip markdown fence) untuk output provider yang membungkus JSON dengan teks
- [ ] Implementasi `lib/ai/nvidia.ts` (NVIDIA NIM, OpenAI-compatible) + validasi lewat
      `output-schema.ts` + tes manual
- [ ] Implementasi `lib/ai/anthropic.ts` (`@anthropic-ai/sdk`) + validasi lewat
      `output-schema.ts`
- [ ] Buat factory `lib/ai/index.ts` (`getAIProvider()` via env `AI_PROVIDER`)

## Hari 3 — API Route & Validasi

- [ ] Skema validasi `lib/validation.ts` (zod: konten, platforms, tone)
- [ ] Route Handler `POST /api/generate` (validasi → adapter → simpan Prisma → respons)
- [ ] Penanganan error terstruktur (rate limit, timeout, gagal parse) + kode status tepat
- [ ] Uji route end-to-end via curl/Thunder Client untuk kedua provider

## Hari 4 — UI Utama

- [ ] `ContentInput.tsx` (textarea + live character counter + batas min/maks)
- [ ] `PlatformSelector.tsx` (toggle multi-select) + `ToneSelector.tsx` (single-select)
- [ ] `GenerateButton.tsx` (loading state + disabled saat invalid/berjalan)
- [ ] `ResultCard.tsx` (kartu per platform + copy-to-clipboard) + render error inline
- [ ] Rangkai semua di `app/page.tsx` + wiring ke `/api/generate`

## Hari 5 — Riwayat, Polish & Deploy

- [ ] `HistoryList.tsx` + halaman `app/history/page.tsx` (baca dari Prisma)
- [ ] Polish UI (responsive, empty state, loading skeleton) + aksesibilitas dasar
- [ ] Tulis `README.md` (setup, env, cara ganti provider, screenshot/demo)
- [ ] Deploy ke Vercel + Neon; set `AI_PROVIDER=anthropic` di production
- [ ] Uji smoke end-to-end di URL production + verifikasi record tersimpan

---

## Buffer / Nice-to-have (jika ada sisa waktu)

- [ ] Regenerasi per kartu
- [ ] Salin ulang dari item riwayat
- [ ] Skeleton loading yang lebih halus + animasi transisi kartu
- [ ] Badge kecil di `ResultCard.tsx` yang menampilkan provider yang dipakai
      (mis. "Generated via Claude") — bukti visual arsitektur dual-provider untuk
      pembaca portfolio, bukan cuma klaim di README

> **Aturan scope:** jangan menambah tugas di luar MVP (lihat "jangan lakukan" di CLAUDE.md).
> Jika sebuah ide muncul, catat di backlog PRD, jangan kerjakan di 5 hari ini.
