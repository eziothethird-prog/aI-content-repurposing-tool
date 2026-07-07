# DEPLOYMENT — ContentFlow

> Panduan deploy MVP ke **Vercel** dengan managed PostgreSQL. Fokus: langkah minimal untuk
> demo publik yang andal.

---

## 1. Pilihan Managed PostgreSQL: **Neon**

Dipilih **Neon** (bukan Supabase) untuk MVP ini karena:

- **Serverless Postgres murni** dengan autoscale-to-zero — hemat untuk demo yang traffic-nya
  sporadis (proyek portfolio jarang punya beban konstan).
- **Integrasi first-class dengan Vercel** (Vercel Postgres kini didukung Neon) — provisioning
  dan pengisian `DATABASE_URL` nyaris otomatis.
- **Branching database** memudahkan menjaga data dev vs prod terpisah.

> Supabase tetap pilihan valid jika nanti butuh fitur ekstra (auth bawaan, storage,
> realtime). Untuk MVP yang hanya butuh satu tabel Postgres, Neon lebih ringkas.

---

## 2. Environment Variables

Daftar lengkap yang dibutuhkan aplikasi:

| Variabel            | Wajib     | Keterangan                                            |
| ------------------- | --------- | ----------------------------------------------------- |
| `AI_PROVIDER`       | ✅        | `nvidia` (dev) atau `anthropic` (**production**)      |
| `ANTHROPIC_API_KEY` | ✅ (prod) | API key Claude, dipakai saat `AI_PROVIDER=anthropic`  |
| `NVIDIA_API_KEY`    | ✅ (dev)  | API key NVIDIA NIM, dipakai saat `AI_PROVIDER=nvidia` |
| `DATABASE_URL`      | ✅        | Connection string PostgreSQL (dari Neon)              |

### ⚠️ Pengingat penting

> Di environment **production**, `AI_PROVIDER` **harus** bernilai `anthropic`, **bukan**
> `nvidia`. NVIDIA NIM free tier (~40 req/menit) tidak ditujukan untuk production sesuai
> ketentuan NVIDIA, dan kualitas/kepatuhan JSON Claude lebih reliable untuk demo publik.

### Contoh `.env.example`

```bash
# Pilih provider aktif: "nvidia" untuk dev lokal, "anthropic" untuk production
AI_PROVIDER=nvidia

# Claude API (dipakai saat AI_PROVIDER=anthropic)
ANTHROPIC_API_KEY=

# NVIDIA NIM (dipakai saat AI_PROVIDER=nvidia) — https://integrate.api.nvidia.com/v1
NVIDIA_API_KEY=

# PostgreSQL (dari Neon)
DATABASE_URL=
```

---

## 3. Langkah Deploy ke Vercel

### 3.1 Siapkan database (Neon)

1. Buat project di [neon.tech](https://neon.tech) → buat database.
2. Salin **connection string** (mode pooled direkomendasikan untuk serverless).
3. Simpan sebagai nilai `DATABASE_URL`.

### 3.2 Push kode ke Git

1. Push repo ke GitHub/GitLab.
2. Pastikan `.env` **tidak** ter-commit (ada di `.gitignore`); hanya `.env.example` yang ikut.

### 3.3 Import ke Vercel

1. [vercel.com](https://vercel.com) → **New Project** → import repo.
2. Framework otomatis terdeteksi sebagai **Next.js**.
3. Di **Settings → Environment Variables**, isi untuk environment **Production**:
   - `AI_PROVIDER = anthropic` ← wajib `anthropic` di production
   - `ANTHROPIC_API_KEY = <key>`
   - `DATABASE_URL = <neon pooled url>`
   - (`NVIDIA_API_KEY` opsional di prod; berguna jika ingin fallback ke Preview env)

### 3.4 Jalankan migrasi database

Migrasi production memakai `migrate deploy` (bukan `migrate dev`):

```bash
# Set DATABASE_URL ke Neon, lalu:
npx prisma migrate deploy
```

> Opsional: tambahkan ke build agar migrasi jalan otomatis saat deploy —
> `"build": "prisma generate && prisma migrate deploy && next build"` di `package.json`.
> Untuk MVP, menjalankan `migrate deploy` manual sekali juga cukup.
>
> ⚠️ **Jika mengaktifkan opsi ini**, pastikan dulu `DATABASE_URL` di environment
> **Preview** Vercel **berbeda** dari Production (mis. Neon branch terpisah). Kalau
> keduanya menunjuk database yang sama, tiap push ke branch preview akan ikut
> menjalankan migrasi terhadap database production — kesalahan setup yang umum
> terjadi dan sulit dilacak setelahnya.

### 3.5 Deploy & verifikasi

1. Klik **Deploy**.
2. Buka URL production, lakukan satu generate uji coba untuk 3 platform.
3. Cek Neon (atau `npx prisma studio`) memastikan record `Generation` tersimpan.

---

## 4. Checklist Pra-Production

- [ ] `AI_PROVIDER=anthropic` di Production (bukan `nvidia`).
- [ ] `ANTHROPIC_API_KEY` valid & punya kredit.
- [ ] `DATABASE_URL` menunjuk Neon production (pooled).
- [ ] `npx prisma migrate deploy` sudah dijalankan terhadap DB production.
- [ ] `.env` tidak ter-commit.
- [ ] Satu generate uji coba end-to-end berhasil di URL production.
