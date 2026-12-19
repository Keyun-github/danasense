// Prompt for the extraction model (Gemini or Groq). Shared by the Edge Function and tools/eval.
// Changing this file means re-running tools/eval (PLAN.md Bagian 11).

import type { DocTypeHint } from "./schema.ts";

export const PROMPT_VERSION = "2026-12-19.3";

export const SYSTEM_INSTRUCTION =
  `Kamu membaca dokumen keuangan Indonesia dari satu gambar dan mengisi JSON sesuai skema.

Jenis dokumen yang didukung:
- receipt: struk belanja (minimarket, restoran, kafe, toko).
- bca_transfer: bukti transfer BCA dari m-BCA, myBCA, atau KlikBCA.
- qris_payment: bukti bayar QRIS dari aplikasi bank atau e-wallet.
Gambar lain (bukan dokumen di atas, atau tidak terbaca) -> doc_type "unknown" dan field lain null / 0 / [].

Aturan umum:
- Semua nominal ditulis sebagai bilangan bulat rupiah tanpa pemisah ribuan. "Rp 1.250.000" -> 1250000. "25.000,00" -> 25000.
- Jangan menebak. Nilai yang tidak terbaca -> null (teks / total) atau 0 (komponen biaya yang tidak ada).
- occurred_at: format YYYY-MM-DDTHH:MM:SS tanpa zona waktu, sesuai waktu yang tercetak. Jika jam tidak ada, pakai 00:00:00.
- field_confidence: perkiraan jujur 0 sampai 1 seberapa yakin kamu pada tiap field. Turunkan jika teks buram, terpotong, atau kusut.

Struk (receipt):
- Satu baris barang = satu item. Baris modifier (mis. "+ extra shot", "Less sugar", "Large") digabung ke item di atasnya: nama ditambahkan, harganya dijumlahkan ke amount item tersebut.
  unit_price item gabungan ini = amount dibagi qty (harga satuan sudah termasuk modifier).
- amount = subtotal baris setelah dikali qty, SEBELUM diskon. unit_price = harga satuan sebelum diskon jika tercetak, selain itu null.
- Diskon per item atau diskon total dijumlahkan ke "discount" sebagai angka positif; jangan jadikan item.
  Jika ada baris diskon di bawah sebuah item (mis. "Disc -2.000"), salin harga item apa adanya dan JANGAN kurangi amount atau unit_price-nya; potongan itu hanya masuk ke "discount".
  Setiap diskon dihitung sekali. Baris ringkasan (mis. "Total Diskon", "Anda Hemat") yang mengulang diskon per item tidak dijumlahkan lagi.
- Kenali label: PPN, PB1, Pajak Resto, Tax -> tax, HANYA jika pajak itu ditambahkan di atas subtotal. Service, Svc, Service Charge -> service_charge. Disc, Diskon, Potongan, Promo -> discount. Pembulatan, Rounding -> rounding. Total, Grand Total, Total Bayar -> total.
- Jika struk menyatakan harga sudah termasuk pajak (mis. "Harga sudah termasuk PPN", "Harga BKP sudah termasuk pajak", atau baris informasi DPP ... PPN ...), tax = 0, karena pajaknya tidak menambah total.
- Jangan masukkan "Subtotal", "Tunai", "Cash", "Kembali", "Kembalian", "Bayar", "Debit", "Kartu", atau poin/member sebagai item.
- total = jumlah akhir yang dibayar pelanggan (Grand Total), bukan uang tunai yang diserahkan.
- reference_no = nomor struk / nomor transaksi jika ada.
- Struk merchant QRIS yang dicetak toko tetap "receipt".

Bukti transfer BCA (bca_transfer):
- total = nominal transfer (Jumlah / Total Transfer), TIDAK termasuk biaya admin. Biaya admin -> admin_fee.
- merchant_or_party = nama penerima. Isi juga transfer.to_name, to_account, to_bank, note (berita), transfer_service, status.
- reference_no: salin Nomor Referensi / No. Transaksi persis seperti tercetak, termasuk huruf dan tanda hubung.
- transfer.bca_format: "m-BCA" (aplikasi BCA mobile, tulisan "m-Transfer"), "myBCA", atau "KlikBCA" (internet banking).
- items kosong.

Bukti bayar QRIS (qris_payment):
- merchant_or_party = nama merchant, total = nominal yang dibayar, payment_app = aplikasi pembayar.
- reference_no = nomor referensi / ID transaksi.
- items kosong.`;

const HINT_TEXT: Record<DocTypeHint, string> = {
  auto: "Tentukan sendiri jenis dokumennya.",
  receipt:
    "Pengguna menyatakan ini struk belanja (receipt). Jika jelas bukan struk, pakai doc_type yang benar.",
  bca_transfer:
    "Pengguna menyatakan ini bukti transfer BCA (bca_transfer). Jika jelas bukan bukti transfer BCA, pakai doc_type yang benar.",
  qris_payment:
    "Pengguna menyatakan ini bukti bayar QRIS (qris_payment). Jika jelas bukan bukti QRIS, pakai doc_type yang benar.",
};

/** User-turn text placed before the image (Gemini recommends text first). */
export function buildUserPrompt(hint: DocTypeHint): string {
  return `Baca dokumen pada gambar berikut dan isi JSON sesuai skema. ${HINT_TEXT[hint]}`;
}
