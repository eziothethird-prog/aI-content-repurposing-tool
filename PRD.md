# PRD — ContentFlow

> **Status:** Draft perencanaan (MVP)
> **Versi:** 0.1
> **Tipe proyek:** Portfolio / demo (freelance & visibilitas LinkedIn)
> **Target pasar:** Klien remote Malaysia / Singapura (Upwork)

---

## 1. Problem Statement

Content creator, marketer, dan founder solo secara rutin menulis satu artikel panjang atau
memiliki satu transcript (misalnya dari podcast/webinar), lalu harus **menulis ulang secara
manual** menjadi beberapa versi konten yang cocok untuk tiap platform sosial. Proses ini:

- Memakan waktu (menulis ulang 1 sumber ke 3 platform bisa 30–60 menit).
- Membutuhkan pemahaman gaya tiap platform (LinkedIn formal-profesional, X ringkas &
  punchy, Instagram visual & bernuansa caption).
- Sering menghasilkan output tidak konsisten karena dikerjakan buru-buru.

**ContentFlow** memangkas proses ini menjadi satu aksi: paste sumber → pilih platform →
pilih tone → generate. Hasilnya adalah satu draf khusus per platform yang siap disunting
dan di-copy.

---

## 2. Target Pengguna

| Persona                    | Kebutuhan utama                                           | Kenapa ContentFlow                 |
| -------------------------- | --------------------------------------------------------- | ---------------------------------- |
| **Solo content creator**   | Distribusi 1 konten ke banyak channel tanpa menulis ulang | Cepat, tanpa perlu tim             |
| **Freelance marketer**     | Menghasilkan draf per-klien dengan tone berbeda           | Kontrol tone + output per platform |
| **Founder / indie hacker** | Konsistensi presence di sosial tanpa hire copywriter      | Murah, self-serve                  |

> Catatan scope: MVP **belum** memiliki multi-user auth, jadi persona di atas diasumsikan
> memakai instance yang sama (mis. demo publik atau instance pribadi).

---

## 3. User Stories (per fitur MVP)

### 3.1 Input konten

- Sebagai pengguna, saya ingin **mem-paste artikel/transcript** ke dalam textarea agar bisa
  dijadikan sumber generate.
- Sebagai pengguna, saya ingin melihat **live character counter** agar tahu apakah panjang
  konten saya valid.
- Sebagai pengguna, saya ingin mendapat **peringatan validasi** jika konten terlalu pendek
  atau terlalu panjang, agar tidak menghabiskan request yang pasti gagal.

### 3.2 Pemilih platform

- Sebagai pengguna, saya ingin **memilih satu atau lebih platform** (LinkedIn, X/Twitter,
  Instagram) lewat toggle, agar hanya generate konten yang saya butuhkan.

### 3.3 Pemilih tone

- Sebagai pengguna, saya ingin **memilih satu tone** (Profesional, Santai, Storytelling),
  agar output sesuai suara brand saya.

### 3.4 Aksi generate

- Sebagai pengguna, saya ingin menekan tombol **Generate** dan melihat **loading state**,
  agar tahu prosesnya sedang berjalan.
- Sebagai pengguna, saya ingin tombol **disabled selama request berjalan**, agar tidak
  mengirim request ganda.
- Sebagai pengguna, saya ingin **error validasi ditampilkan inline**, agar tahu apa yang
  perlu diperbaiki tanpa kehilangan input saya.

### 3.5 Output per platform

- Sebagai pengguna, saya ingin melihat hasil sebagai **satu kartu per platform terpilih**,
  agar mudah membandingkan.
- Sebagai pengguna, saya ingin tombol **copy-to-clipboard** di tiap kartu, agar bisa
  langsung menempel hasil ke platform tujuan.

### 3.6 Riwayat generate

- Sebagai pengguna, saya ingin **riwayat generate sebelumnya tersimpan**, agar bisa
  melihat/menyalin ulang hasil lama tanpa generate ulang.

---

## 4. Functional Requirements

| ID    | Requirement                                                                      | Prioritas |
| ----- | -------------------------------------------------------------------------------- | --------- |
| FR-1  | Textarea input dengan live character counter                                     | Must      |
| FR-2  | Validasi panjang: min **100** karakter, maks **15.000** karakter                 | Must      |
| FR-3  | Multi-select platform (LinkedIn, X/Twitter, Instagram); minimal 1 dipilih        | Must      |
| FR-4  | Single-select tone (Profesional, Santai, Storytelling)                           | Must      |
| FR-5  | Tombol Generate: disabled saat input invalid atau saat request berjalan          | Must      |
| FR-6  | Loading state selama request AI                                                  | Must      |
| FR-7  | Error validasi & error API ditampilkan inline (tidak menghapus input)            | Must      |
| FR-8  | Output dirender satu kartu per platform terpilih                                 | Must      |
| FR-9  | Tombol copy-to-clipboard per kartu                                               | Must      |
| FR-10 | Simpan tiap generate ke PostgreSQL (via Prisma)                                  | Must      |
| FR-11 | Tampilkan daftar riwayat generate (tanpa auth per user)                          | Must      |
| FR-12 | AI provider dapat dipertukarkan lewat env `AI_PROVIDER` (`nvidia` / `anthropic`) | Must      |

> Batas 100 / 15.000 karakter adalah **asumsi default** (lihat DEPLOYMENT/CLAUDE untuk cara
> mengubah). Angka ini bisa disesuaikan setelah uji coba dengan konten nyata.

---

## 5. Non-Goals (Eksplisit di luar scope MVP)

Item berikut **sengaja tidak** dikerjakan di MVP, namun dicatat sebagai **pertimbangan masa
depan**:

- **Autentikasi multi-user** — riwayat MVP bersifat global, bukan per akun.
- **Billing / subscription** — tidak ada paywall, kuota berbayar, atau integrasi payment.
- **Auto-posting / scheduling** ke platform sosial — output hanya bisa di-copy manual.

### Pertimbangan masa depan (backlog, bukan komitmen)

- Auth (mis. NextAuth / Clerk) + riwayat per user.
- Kuota & billing (Stripe) untuk model SaaS.
- Auto-post / scheduling via API resmi platform (LinkedIn, X).
- Regenerasi per kartu, editing inline, dan penyimpanan draf.
- Dukungan bahasa output tambahan & preview media Instagram.

---

## 6. Metrik Keberhasilan (realistis untuk portfolio/demo)

Bukan vanity metric. Fokus pada bukti kompetensi & fungsi:

1. **Reliabilitas generate:** ≥ 95% request valid menghasilkan output terstruktur yang
   benar untuk semua platform terpilih (JSON parse sukses, tidak ada kartu kosong).
2. **Latency yang dapat diterima:** median waktu generate end-to-end < 15 detik untuk 3
   platform sekaligus pada provider production (Anthropic).
3. **Bukti portfolio konkret:** README + demo publik live di Vercel yang bisa ditunjukkan ke
   ≥ 3 prospek/klien Upwork, dengan pola adapter AI provider yang terdokumentasi jelas
   sebagai artefak reusable.

---

## 7. Asumsi & Risiko (ringkas)

- Batas karakter (FR-2) adalah tebakan awal; perlu divalidasi dengan konten nyata.
- Kualitas Instagram caption bergantung pada prompt; tanpa gambar, output hanya teks caption
  dan saran hashtag.
- Free tier NVIDIA NIM (~40 req/menit) cukup untuk dev, tidak untuk production (lihat
  DEPLOYMENT.md).
