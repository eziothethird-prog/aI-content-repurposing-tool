# DATABASE — ContentFlow

> Skema penyimpanan untuk **riwayat generate**. MVP hanya butuh satu tabel; belum ada auth
> per user, jadi riwayat bersifat global.

---

## 1. Model Data

Satu tabel: `Generation`. Tiap baris = satu aksi generate (satu sumber → hasil untuk semua
platform terpilih). Hasil per platform disimpan sebagai kolom **JSON** agar fleksibel tanpa
tabel anak.

| Field             | Tipe                  | Keterangan                                                |
| ----------------- | --------------------- | --------------------------------------------------------- |
| `id`              | `String` (cuid)       | Primary key                                               |
| `originalContent` | `String` (`@db.Text`) | Konten sumber yang di-paste pengguna                      |
| `platforms`       | `String[]`            | Platform terpilih (mis. `["linkedin","twitter"]`)         |
| `tone`            | `Tone` (enum)         | `profesional` \| `santai` \| `storytelling`               |
| `results`         | `Json`                | Hasil generate per platform: `{ "linkedin": "...", ... }` |
| `provider`        | `Provider` (enum)     | Provider yang dipakai: `nvidia` \| `anthropic`            |
| `createdAt`       | `DateTime`            | Timestamp pembuatan (default `now()`)                     |

---

## 2. Skema Prisma

> Proyek ini memakai **Prisma 7**, yang mengganti generator default menjadi
> `"prisma-client"` (output di-generate langsung ke `lib/generated/prisma`, bukan lagi ke
> paket `@prisma/client`) dan memindahkan `DATABASE_URL` dari blok `datasource` ke
> `prisma.config.ts`. Lihat §5 untuk detail koneksi (driver adapter).

```prisma
// prisma/schema.prisma

generator client {
  provider = "prisma-client"
  output   = "../lib/generated/prisma"
}

datasource db {
  provider = "postgresql"
}

enum Tone {
  profesional
  santai
  storytelling
}

enum Provider {
  nvidia
  anthropic
}

model Generation {
  id              String   @id @default(cuid())
  originalContent String   @db.Text
  platforms       String[]
  tone            Tone
  results         Json     // { "linkedin": "...", "twitter": "...", "instagram": "..." }
  provider        Provider
  createdAt       DateTime @default(now())

  @@index([createdAt])
}
```

> **Catatan:** `platforms` disimpan sebagai `String[]` (array Postgres) alih-alih enum array
> untuk kesederhanaan; nilai divalidasi di layer aplikasi (`zod`). `results` sengaja `Json`
> agar penambahan platform baru tidak memerlukan migrasi schema.

---

## 3. Diagram ER (mermaid)

```mermaid
erDiagram
    GENERATION {
        string   id PK
        string   originalContent
        string[] platforms
        enum     tone
        json     results
        enum     provider
        datetime createdAt
    }
```

> MVP hanya punya satu entitas. Saat auth ditambahkan di masa depan (lihat PRD non-goals),
> tabel `User` akan berelasi one-to-many ke `Generation` (`userId` FK).

---

## 4. Perintah Menjalankan Secara Lokal

Pastikan `DATABASE_URL` sudah diisi di `.env` (lihat DEPLOYMENT.md).

```bash
# 1. Install dependency Prisma (sekali saja)
npm install -D prisma dotenv
npm install @prisma/client

# 2. Buat migrasi awal + terapkan ke database lokal
npx prisma migrate dev --name init

# 3. (Re)generate Prisma Client setelah mengubah schema
npx prisma generate
```

Perintah bantu (opsional):

```bash
# Buka Prisma Studio untuk inspeksi data
npx prisma studio

# Setelah mengubah schema.prisma, buat migrasi baru
npx prisma migrate dev --name <nama_perubahan>
```

> Di **production** (Vercel), gunakan `npx prisma migrate deploy` (bukan `migrate dev`) —
> lihat DEPLOYMENT.md.

---

## 5. Koneksi via Driver Adapter (Prisma 7 + Neon)

Sejak Prisma 7, `PrismaClient` **wajib** dikonstruksi dengan sebuah *driver adapter* —
tidak lagi otomatis membaca `datasource.url`. Karena target deploy proyek ini adalah Neon
(lihat DEPLOYMENT.md), dipakai `@prisma/adapter-neon`, yang direkomendasikan Neon untuk
lingkungan serverless seperti Vercel (koneksi lewat HTTP/WebSocket, menghindari exhaustion
koneksi TCP pada function serverless).

```typescript
// lib/prisma.ts
import { PrismaNeon } from "@prisma/adapter-neon";
import { PrismaClient } from "./generated/prisma/client";

const adapter = new PrismaNeon({ connectionString: process.env.DATABASE_URL });

const globalForPrisma = globalThis as unknown as { prisma: PrismaClient | undefined };

export const prisma = globalForPrisma.prisma ?? new PrismaClient({ adapter });

if (process.env.NODE_ENV !== "production") {
  globalForPrisma.prisma = prisma;
}
```

Dependency tambahan yang dibutuhkan pola ini: `@prisma/adapter-neon` dan
`@neondatabase/serverless`.

> `prisma.config.ts` (dibuat otomatis oleh `npx prisma init`) tetap menyimpan
> `DATABASE_URL` untuk kebutuhan CLI (`migrate dev`, `studio`, dll). Runtime aplikasi
> (`lib/prisma.ts`) membaca env var yang sama secara terpisah untuk driver adapter di atas.
