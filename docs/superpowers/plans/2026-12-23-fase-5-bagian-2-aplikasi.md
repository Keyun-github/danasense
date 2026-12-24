# Phase 5 Part 2: Check a Proof and Share Menu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The user scans or shares a BCA or QRIS proof, corrects what the AI read, and saves it as an expense or a
transfer between wallets, with the admin fee beside it. A proof that is already recorded is refused.

**Architecture:** `ProofDraft` is the counterpart of `ReceiptDraft`: an immutable value with all rules of "Periksa
bukti" and no Flutter code. `ScanScreen` stays the one place that goes from photo to transaction and gets two new
steps. Photos from the share menu arrive through `SharedPhotoSource`; one widget above the router decides whether
they may be read and hands them to `ScanScreen`.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 3, go_router, freezed, Kotlin 2.4. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-23-fase-5-bukti-bca-qris-design.md` (§7, §8.3, §9 to §12, §14). Part 1
(`2026-12-23-fase-5-bagian-1-server.md`) comes first. Tasks 1 to 8 run on fakes; Task 9 needs Part 1 in the cloud.

## Global Constraints

- Money is `int` rupiah, never `double`.
- UI text in Indonesian, exactly as in the spec. Code and comments in English.
- Material comes from `package:material_ui/material_ui.dart`. Design v3 widgets and `AppColors` only.
- Repositories and photo sources throw `AppFailure` only.
- The photo lives in memory only. The share bridge writes no file and logs nothing.
- Text at 200% never cuts off an amount. A mark is always icon and text, never colour alone. Text contrast at
  least 4.5:1.
- After changing a freezed class: `dart run build_runner build --delete-conflicting-outputs` in `app/`.
- "Periksa struk" and the manual form keep their behaviour; their tests change only where this plan changes a text.
- No commits while working: the user tries the app first and then says when to commit. Branch `development`.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec (§7.1, §7.4, §7.5, §8.3) in Task 1.

1. **"Buka Riwayat"** opens the month of the proof. A form that was still open under the scan is closed then.
2. **The fixed fee category cannot be loaded** (bad connection): the user is asked to choose it, without an error.
3. **Two photos shared one after the other:** only the newest is read.
4. **Tapping the DanaSense icon while its camera or gallery is open** closes that camera or gallery. This comes
   with `singleTask`.
5. **A reference number that another payment already has** is refused by the database, also when the amount differs.
   Some QRIS apps may reuse short numbers, so the message also says what to do: `Bukti atau nomor referensi ini
   sudah tercatat. Cek di Riwayat. Kalau ini pembayaran lain, kosongkan No. referensi.`

## Review Focus

1. DanaSense is reopened from the recent apps list after a share: the same photo must not be read again, which
   would cost one of the 30 reads. → Task 6 step 4, checked in Task 8 row 9 (Kotlin has no unit tests here).
2. The user is typing in "Tambah transaksi", shares a proof and saves it: what was typed is still there. → Task 7
   `the form under it keeps its text`.
3. The save reply is lost, the user changes the type and saves again: the same id is sent. → Task 4 `can be
   repeated after changing the type`.
4. A photo is shared while the fee sheet or "Buat dompet" is open above "Periksa bukti". → Task 7 `with a sheet
   above it`.
5. The fixed fee category was archived since the last fee: ask again, do not fail when saving. → Task 1 `an
   archived fee category is not used`.

## File Structure

```
app/lib/features/scan/
  domain/scan_result.dart                 + proof fields
  domain/proof_draft.dart                 new: the state and rules of "Periksa bukti"
  data/scan_repository.dart, supabase_scan_repository.dart, scan_errors.dart    + proofs, new texts
  data/shared_photo_source.dart           new: photos from the share menu
  data/device_photo_source.dart           + shrinkPhotoBytes
  application/incoming_photo.dart         new: the shared photo that waits to be read
  presentation/review_parts.dart          new: moved out of receipt_review.dart
  presentation/proof_review.dart          new: "Periksa bukti"
  presentation/proof_sheets.dart          new: Biaya admin; No. referensi
  presentation/scan_screen.dart           + proof, already recorded, shared photos
app/lib/app/shared_photo_gate.dart        new: may a shared photo be read now?
app/lib/app/app.dart, app/lib/main.dart   wiring
app/lib/features/transactions/            source of a transaction, delete text, NothingToChoose
app/android/…/MainActivity.kt, AndroidManifest.xml    the share bridge
app/test/helpers/proofs.dart, fake_shared_photo_source.dart    new
```

---

### Task 1: `ProofDraft`

**Files:**
- Create: `features/scan/domain/proof_draft.dart`, `test/helpers/proofs.dart`
- Modify: `features/scan/domain/scan_result.dart`
- Test: `test/features/scan/proof_draft_test.dart`, `scan_repository_test.dart`

**Interfaces:**
- Consumes: the server's `draft` (`reference_no`, `admin_fee`, `transfer.{to_account,to_name,to_bank,note,status}`),
  `TransactionDraft`, `Category`.
- Produces:

```dart
// scan_result.dart
typedef ScannedTransfer = ({String? name, String? account, String? bank, String? note, String? status});
// ScanResult: final int adminFee; final String? reference; final ScannedTransfer transfer;
//             bool get alreadyRecorded;
//             unsupportedMessage: only for DocumentKind.unknown

// proof_draft.dart
enum ProofDoubt { total, date, reference }

@Freezed(toJson: false, fromJson: false)
abstract class ProofDraft with _$ProofDraft {
  const factory ProofDraft({
    required DocumentKind kind,                  // bcaTransfer or qrisPayment
    @Default(TransactionType.expense) TransactionType type,   // expense or transfer
    int? total,                                  // without the fee
    @Default('') String party,
    String? account,                             // "BCA ••••1234", only to look at
    required DateTime occurredAt,
    String? walletId,
    String? toWalletId,
    String? categoryId,
    @Default(0) int fee,
    String? feeCategoryId,
    @Default('') String reference,
    @Default('') String note,
    String? statusWarning,                       // null when the proof says it succeeded
    @Default(false) bool statusConfirmed,
    @Default({}) Set<ProofDoubt> doubts,
    @Default(false) bool possibleDuplicate,
  }) = _ProofDraft;

  factory ProofDraft.fromScan(ScanResult scan, {required DateTime now, required String? walletId,
    String? feeCategoryId, required List<Category> categories});
  bool get isBca;
  String? get problem;
  ProofDraft withWallet(String id);              // clears toWalletId when it is the same wallet
  ProofDraft checked(ProofDoubt doubt);
  TransactionDraft toTransaction();
  TransactionDraft? toFeeTransaction();          // null without a fee
  Map<String, Object?> toSaveParams(String id, String extractionId);
}
```

- [ ] **Step 1: Write the five choices above into the spec.**
- [ ] **Step 2: Add the fixtures.** `bcaProof({draft, transfer, warnings})`: extraction `e2`, Budi Santoso,
  `2026-12-23T12:40:00+07:00`, 250000, fee 2500, reference `2612 2312 4000 0042`, account `••••1234`, bank `BCA`,
  note `Bayar kos`, status `Berhasil`, no warnings. `qrisProof(…)`: extraction `e3`, Kopi Pagi, 35000, reference
  `QR1`, no transfer details.
- [ ] **Step 3: Write the failing tests for the first state** (spec §7.3):

| Scan | Draft |
| --- | --- |
| BCA as above, fee category `bank` | expense, 250000, `Budi Santoso`, `BCA ••••1234`, fee 2500 in `bank`, reference and note as read, no doubts, `problem` `Pilih kategori.` |
| `merchant_or_party` null | party from `to_name`; both null → `''` |
| bank null; account null | account `••••1234`; account `null` |
| QRIS with `admin_fee` 1000 | fee 0, account null, note `''` |
| fee −2500 | 0 |
| total null; total 0 | null |
| date null | `now` without seconds, `ProofDoubt.date` |
| party of 81 letters; note of 201 letters | 80; 200 |
| `LOW_CONFIDENCE:total`, `LOW_CONFIDENCE:occurred_at`, `DATE_SUSPICIOUS`, `LOW_CONFIDENCE:reference_no` | the matching doubt |
| `POSSIBLE_DUPLICATE` | `possibleDuplicate` |
| `TRANSFER_NOT_SUCCESS`, status `Sedang diproses` | `Status di bukti: Sedang diproses. Simpan hanya kalau uangnya sudah terkirim.` |
| `TRANSFER_NOT_SUCCESS`, status null | `Status tidak terbaca di bukti.` |

  `an archived fee category is not used`: archived, deleted, and an income category all give `feeCategoryId` null.
  `ScanResult`: a receipt without `transfer` keys still parses; `unknown` gives the text of spec §7.1.

- [ ] **Step 4: Write the failing tests for the rules.** `problem`, each row with everything after it missing too:

| Missing | Text |
| --- | --- |
| amount null or 0 | `Isi nominal.` |
| status not confirmed | `Pastikan dulu uangnya sudah terkirim.` |
| wallet | `Pilih dompet.` |
| transfer without a destination / expense without a category | `Pilih dompet tujuan.` / `Pilih kategori.` |
| fee above 0 without a category | `Pilih kategori biaya admin.` |
| nothing | null |

  `toSaveParams` has exactly the fourteen names of `save_proof_transaction`. As an expense `p_to_wallet_id` is null;
  as a transfer `p_category_id` and `p_merchant_or_party` are null; without a fee `p_fee_amount` is 0 and
  `p_fee_category_id` null; an empty reference or note is null. `p_final` is exactly:

```dart
{'doc_type': 'bca_transfer', 'type': 'expense', 'merchant_or_party': 'Budi Santoso',
 'occurred_at': '2026-12-23T12:40', 'total': 250000, 'admin_fee': 2500, 'reference_no': '2612 2312 4000 0042'}
```

  `switching the type keeps everything else`: expense → transfer → expense gives an equal draft.
  `the account is never sent`: `jsonEncode(toSaveParams(…))` does not contain `1234`.

- [ ] **Step 5: Run** `flutter test test/features/scan`. Expected: FAIL, `proof_draft.dart` missing.
- [ ] **Step 6: Implement**, run build_runner, and move `_short` and `_jakartaMinute` to where both drafts can use
  them.
- [ ] **Step 7: Run** `flutter analyze` and `flutter test test/features/scan`. Expected: no issues; all pass.

---

### Task 2: Repository and texts

**Files:**
- Modify: `scan_repository.dart`, `supabase_scan_repository.dart`, `scan_errors.dart`,
  `test/helpers/fake_scan_repository.dart`
- Test: `test/features/scan/scan_repository_test.dart`

**Interfaces:**
- Produces, on `ScanRepository`:

```dart
/// Records [proof] and its admin fee. Safe to repeat with the same [id], also after a lost reply and
/// with another type: what was saved earlier is replaced.
Future<void> saveProof(String id, String extractionId, ProofDraft proof);
/// The category of the user's last admin fee. Null when there is none.
Future<String?> adminFeeCategory();
```

  `FakeScanRepository`: `feeCategoryId`, calls `saveProof:<id>:<extraction id>` and `feeCategory`, `lastProof`. A
  saved proof replaces `<id>` and `<id>-fee` in the fake transactions.

- [ ] **Step 1: Write the failing tests** in the style of the file:

| Test | Expected |
| --- | --- |
| reading | body has `doc_type_hint: auto` |
| saving a proof | `POST /rest/v1/rpc/save_proof_transaction` with `toSaveParams` |
| the fee category | `GET /rest/v1/user_settings?select=admin_fee_category_id`; no row → null |
| the fee category hangs | `AppFailure` after 5 s |
| `23505` on a proof | the text of choice 5 |
| `23505` on a receipt | unchanged: `Struk ini sudah dicatat. Cek di Riwayat.` |
| `AI_BUSY` | `Pembaca foto sedang sibuk. Coba lagi sebentar.` |
| `AI_QUOTA` | `Kuota pembaca foto hari ini habis. Coba besok atau catat manual.` |
| `AI_FAILED` | `Foto belum bisa dibaca. Coba lagi atau foto ulang.` |
| timeout while reading | `Pembaca foto terlalu lama menjawab. Coba lagi.` |

- [ ] **Step 2: Run** `flutter test test/features/scan/scan_repository_test.dart`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze` and `flutter test test/features/scan`. Expected: no issues; all pass.

---

### Task 3: "Periksa bukti"

**Files:**
- Create: `presentation/review_parts.dart`, `proof_review.dart`, `proof_sheets.dart`
- Modify: `receipt_review.dart`, `receipt_photo_view.dart` (label), `transactions/presentation/form_parts.dart`,
  `transaction_form.dart`
- Test: `test/features/scan/proof_review_test.dart`

**Interfaces:**
- Produces:

```dart
// review_parts.dart, moved without changes in behaviour: TotalButton (gets a label), ReviewMark, ReviewError
// form_parts.dart, moved from transaction_form.dart: NothingToChoose
class ProofReview extends StatefulWidget {
  const ProofReview({super.key, required this.initial, required this.photo, required this.wallets,
    required this.categories, required this.now, required this.onSubmit, required this.onCreateWallet,
    this.pickDateTime});
  final Future<void> Function(ProofDraft proof) onSubmit;   // may throw AppFailure
}
// proof_sheets.dart; null when closed without "Selesai"
typedef AdminFee = ({int amount, String? categoryId});
Future<AdminFee?> editFee(BuildContext context, AdminFee fee, List<Category> categories);
Future<String?> editReference(BuildContext context, String reference);
```

- [ ] **Step 1: Move the shared parts** and run `flutter test test/features/scan test/features/transactions`.
  Expected: all pass, no test changed.
- [ ] **Step 2: Write the failing widget tests.**

| Test | Checks |
| --- | --- |
| the rows of an expense, a transfer and QRIS | the table of spec §7.2, row by row; QRIS has no type choice |
| everything can be corrected and is submitted | amount, party, date, wallet, category, fee, reference, note |
| a fee of 0 | shows `Tidak ada`; can be filled in |
| a fee without a fixed category | `Rp2.500 · Pilih kategori`; "Simpan" locked with `Pilih kategori biaya admin.` |
| the reference | `Tidak terbaca` when empty; can be changed and cleared; a long one wraps |
| pindah dana with one wallet | the text and "Buat dompet" call `onCreateWallet`; a wallet added later can be chosen |
| pindah dana to the same wallet | choosing it as the source clears the destination |
| switching the type and back | keeps the category and the party |
| a proof that is not successful | red text with an icon; "Simpan" locked until `Uangnya sudah terkirim`; `Batalkan` locks it again |
| yellow marks | `Periksa nominal. AI kurang yakin.`, `Periksa tanggal. AI kurang yakin.`, `Periksa nomor referensi. AI kurang yakin.`; each goes away after its value was opened and closed; none locks |
| a possible duplicate | `Bukti ini mungkin sudah dicatat.`; does not lock |
| before the opening balance | the notice names both wallets of a transfer |
| a failed save | the message, everything still filled in, "Simpan" active again |
| two quick taps on "Simpan" | one submit |
| 360 dp wide, text 200%, light and dark | no overflow; the amount and the fee are readable in full |

- [ ] **Step 3: Run** `flutter test test/features/scan/proof_review_test.dart`. Expected: FAIL.
- [ ] **Step 4: Implement.** The layout is the sketch in spec §7.2; labels of the amount: `Nominal`.
- [ ] **Step 5: Run** `flutter analyze` and `flutter test test/features/scan`. Expected: no issues; all pass.

---

### Task 4: The scan screen handles proofs

**Files:**
- Modify: `scan_screen.dart`, `ios/Runner/Info.plist` (`struk` → `struk atau bukti` in both texts)
- Test: `scan_screen_test.dart`

**Interfaces:**
- Consumes: `ProofReview`, `saveProof`, `adminFeeCategory`, `historyMonthProvider`.
- Produces: steps `_ReviewingReceipt`, `_ReviewingProof` (both a `_Reviewing` with photo, extraction id and
  transaction id) and `_Recorded`.

- [ ] **Step 1: Change the texts in the existing tests:** `Scan`, `Foto struk atau bukti`, `Membaca foto…`. Tap the
  button on Beranda through its own key or type, because the title now has the same text.
- [ ] **Step 2: Write the failing tests.**

| Test | Checks |
| --- | --- |
| from a BCA photo to Beranda | "Periksa bukti", the fixed fee category filled in, saved, `Transaksi disimpan` |
| QRIS | the fee category is not asked for |
| the fee category cannot be loaded | "Periksa bukti" opens without it |
| cancelled while the fee category loads | back to choosing; the late answer changes nothing |
| already recorded | the text and both buttons of spec §7.1; "Periksa bukti" never opens |
| … "Buka Riwayat" | Riwayat shows the month of the proof |
| … "Scan yang lain" | back to choosing |
| not a known document | the new text, with "Catat manual" |
| can be repeated after changing the type | the reply is lost, then Pindah dana: the same id twice, one transaction |
| a refused reference number | the text of choice 5; cleared and saved again: recorded once |
| leaving a proof | `Bukti ini belum dicatat. Yang sudah kamu isi ikut hilang.`; after a failed save `Bukti ini mungkin sudah dicatat walau tadi gagal disimpan. Cek di Riwayat.` |

- [ ] **Step 3: Run** `flutter test test/features/scan/scan_screen_test.dart`. Expected: the new tests FAIL.
- [ ] **Step 4: Implement.** The fee category is asked for after the reading and only for BCA, while the screen
  still says `Membaca foto…`.
- [ ] **Step 5: Run** `flutter analyze` and `flutter test test/features/scan test/app`. Expected: no issues; all
  pass.

---

### Task 5: Deleting a transfer says what happens to its fee

**Files:**
- Modify: `transactions/domain/transaction.dart`, `data/supabase_transaction_repository.dart`,
  `presentation/transaction_form_screen.dart`
- Test: `test/features/supabase_repositories_test.dart`, `transaction_form_screen_test.dart`

**Interfaces:**
- Produces, on `Transaction`: `@Default('manual') String source`, `String? relatedTransactionId`,
  `bool get mayHaveFee` (a `bca_transfer` that is not itself a fee).

- [ ] **Step 1: Write the failing tests:** the `select` asks for `source` and `related_transaction_id`; the
  question ends with `Biaya adminnya, kalau ada, ikut terhapus.` for a BCA transfer and does not for a manual
  transaction, QRIS, a receipt, and the fee itself.
- [ ] **Step 2: Run** both files. Expected: the new tests FAIL.
- [ ] **Step 3: Implement**, run build_runner.
- [ ] **Step 4: Run** `flutter analyze` and `flutter test test/features/transactions
  test/features/supabase_repositories_test.dart`. Expected: no issues; all pass.

---

### Task 6: Photos from the share menu

**Files:**
- Create: `data/shared_photo_source.dart`, `test/helpers/fake_shared_photo_source.dart`
- Modify: `device_photo_source.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `main.dart`, `app_harness.dart`
- Test: `test/features/scan/shared_photo_source_test.dart`

**Interfaces:**
- Produces:

```dart
/// Photos that another app sends to DanaSense.
abstract class SharedPhotoSource {
  /// Small, upright JPEGs in memory, also the one the app was opened with. A photo that cannot be used is
  /// an [AppFailure] on this stream, which goes on after it. For one listener.
  Stream<Uint8List> get photos;
}
final sharedPhotoSourceProvider = Provider<SharedPhotoSource>(…);   // overridden in main()
class ChannelSharedPhotoSource implements SharedPhotoSource {
  ChannelSharedPhotoSource({MethodChannel channel, Future<Uint8List> Function(Uint8List) shrink, Duration timeout});
}
// device_photo_source.dart
Future<Uint8List> shrinkPhotoBytes(Uint8List photo);   // the rules of shrinkSide
```

- The bridge: channel `com.danasense.app/share`. Dart calls `take` → the bytes of the newest waiting photo, `null`
  when none waits, or the error `unreadable`. Android calls `arrived` when a photo comes in while the app is open.

- [ ] **Step 1: Write the failing Dart tests** on a mocked channel: the photo the app was opened with; `arrived`
  asks again; nothing waiting gives no event; `unreadable`, broken bytes and no answer within 15 s each give
  `Foto tidak bisa dibaca. Coba foto lain.` and the next photo still comes through; a platform without the bridge
  (`MissingPluginException`) gives no event and no error.
- [ ] **Step 2: Run** the file. Expected: FAIL.
- [ ] **Step 3: Implement the Dart side** and run the file again. Expected: PASS.
- [ ] **Step 4: Write `MainActivity.kt`** (about 60 lines). Rules:
  - Take a photo only from `ACTION_SEND` with one `content://` address in `EXTRA_STREAM`.
  - Refuse an address whose provider belongs to DanaSense itself (`resolveContentProvider(…).packageName ==
    packageName`, with a leading `<user>@` removed from the authority). Otherwise another app could make DanaSense
    send its own files to the AI.
  - In `onCreate`, ignore the intent when `savedInstanceState` is not null or
    `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` is set. In `onNewIntent`, take it and call `arrived`.
  - Read on a background thread, at most 20 MB (20 × 1024 × 1024 bytes); more is `unreadable`. Answer on the main
    thread. Every exception is `unreadable`. Write no file and no log line.
- [ ] **Step 5: Manifest:** `launchMode` `singleTask`; a second intent filter with `android:label="Scan di
  DanaSense"`, action `SEND`, category `DEFAULT`, type `image/*`. No new permission.
- [ ] **Step 6: Run** `flutter analyze`, `flutter test test/features/scan` and `flutter build apk --debug`.
  Expected: no issues; all pass; the APK is built.

---

### Task 7: When may a shared photo be read?

**Files:**
- Create: `app/shared_photo_gate.dart`, `scan/application/incoming_photo.dart`
- Modify: `app/app.dart`, `scan_screen.dart`
- Test: `test/app/shared_photo_gate_test.dart`

**Interfaces:**
- Consumes: `SharedPhotoSource`, `setupStatusProvider`, `currentUserIdProvider`, `routerProvider`.
- Produces: `incomingPhotoProvider` (`Notifier<Uint8List?>` with `offer(Uint8List photo)` and `Uint8List? take()`),
  and `SharedPhotoGate({required Widget child})`, placed in the `builder` of `MaterialApp.router`.

- [ ] **Step 1: Write the failing tests** with the whole app on fakes (spec §7.5):

| Test | Checks |
| --- | --- |
| the app was closed | waits until wallets and categories are loaded, then reads; one scan screen |
| loading failed first | still read after "Coba lagi" succeeds |
| not signed in; no wallet; no category | `Selesaikan dulu pengaturan awal, lalu bagikan lagi.`; nothing is read, also not after the setup is done |
| signed out while it waits | dropped |
| the form under it keeps its text | "Tambah transaksi" with text, share, save: the form is back with the text |
| the scan screen is open | choosing and failed: reads in the same screen; one scan screen |
| while the camera is open | the shared photo is read; a camera photo that comes later is ignored |
| while reading | the first request is cancelled, the second counts |
| while checking, "Buang" | the new photo is read |
| while checking, "Batal" | everything filled in is still there; the new photo is dropped |
| two shares while the question is open | one question; the newest photo is read |
| with a sheet above it | the fee sheet and "Dompet baru" close after "Buang"; stay after "Batal" |
| while saving | `Tunggu sampai selesai disimpan, lalu bagikan lagi.`; the save goes on |
| a photo that cannot be used | `Foto tidak bisa dibaca. Coba foto lain.` on the present screen |

- [ ] **Step 2: Run** the file. Expected: FAIL.
- [ ] **Step 3: Implement.** The gate pushes `Routes.scan` only when the router's current matches do not contain it.
  `_close` in `scan_screen.dart` first closes what is open above this screen (`popUntil` its own route) and then
  pops this screen, instead of `go(Routes.home)`, so that a form under it stays.
- [ ] **Step 4: Run** `flutter analyze`, then all tests in three groups, one after the other: `flutter test
  test/app test/core`, `flutter test test/features/scan`, and the other feature tests. Expected: no issues; all pass.

---

### Task 8: On screen, with fake data

The user watches on the emulator. The real app is stopped first; no real data and no AI call.

- [ ] **Step 1: Run the walk-through** (the script of Phase 4, copied to `test/scan_on_screen.dart` and removed
  afterwards): a BCA proof as an expense with a fee, one as Pindah dana, one that is still in process, QRIS, one that
  is already recorded, deleting a transfer, and a receipt as before.
- [ ] **Step 2: Check the share menu by hand** and write down each result:

| # | Do | Expected |
| --- | --- | --- |
| 1 | Share a photo from the gallery, app closed | the app opens and reads it |
| 2 | … app open on Beranda | the same app, no second copy in recent apps |
| 3 | … with text in "Tambah transaksi" | Scan above it; the text is still there afterwards |
| 4 | … while checking | the question |
| 5 | Share two photos at once, and a PDF | DanaSense is not in the list |
| 6 | Share an image over 20 MB; send a `file://` address with `adb` | `Foto tidak bisa dibaca. Coba foto lain.` |
| 7 | Send an address of DanaSense's own provider (`com.danasense.app.flutter.image_provider`) with `adb` | the same text |
| 8 | `adb logcat` during row 1 | no file name and no address of the photo from DanaSense |
| 9 | After row 1: back to the home screen, stop the process, open it from recent apps | Beranda; nothing is read |
| 10 | Camera, gallery, and the icon tapped while the gallery is open | they still work |
| 11 | Dark mode and text 200% | readable, nothing cut off |

- [ ] **Step 3: Fix what is wrong**, test first where a test can show it.

---

### Task 9: Real proofs (needs the user, and Part 1 in the cloud)

- [ ] **Step 1: Start the real app** on the emulator (`flutter run -d emulator-5554
  --dart-define-from-file=env/dev.json`) and check that Google login still works after the `singleTask` change: sign
  out and in.
- [ ] **Step 2: The user records** at least one proof of each kind they have: m-BCA, myBCA and QRIS, one of them
  through the share menu, and one with an admin fee if they have it. They compare the wallet balances.
- [ ] **Step 3: The user scans one of them again.** Expected: "Bukti ini sudah tercatat. Cek di Riwayat."
- [ ] **Step 4: Check the stored rows with counts only:** proofs saved, fees linked to a transfer, 0 full account
  numbers in `extractions`.
- [ ] **Step 5: Update the documents:** `PLAN.md` (Phase 5 checklist) and `CLAUDE.md` (structure: `proof_draft.dart`,
  share bridge).

## Final checks

- [ ] `flutter analyze` and all three test groups; `deno task test` — Expected: no issues; all pass.
- [ ] `git status --short` shows no walk-through script, no photo and no `env/dev.json`.
- [ ] `git diff` of `pubspec.yaml` is empty.
- [ ] Review the whole diff against this plan and the spec, §5 and §14 in particular.
- [ ] Report to the user: results, what was not tested (iPhone, KlikBCA with a real proof), and any difference from
  `PLAN.md`. Ask for confirmation before Phase 6. Commit when they ask for it.

## Not in this part

The share menu on iPhone, several photos at once, PDF files, guessing the wallet or category, splitting a proof on
the review screen, and a settings screen for the fixed fee category.
