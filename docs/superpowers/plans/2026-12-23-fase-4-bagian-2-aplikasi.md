# Phase 4 Part 2: Scan and Review Screens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The user photographs a receipt, corrects what the AI read, gives the items their categories, and
saves one expense whose lines add up to exactly what they paid.

**Architecture:** `ReceiptDraft` is an immutable value that holds everything on the review screen and works out
the difference, the lock message, the allocated lines and the values to store; it has no Flutter code. Camera,
gallery and shrinking sit behind `ReceiptPhotoSource`, the server behind `ScanRepository`, so every screen runs on
fakes. One route, `/scan`, has four states and passes no data between routes.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 3, go_router, freezed, supabase_flutter 2.18; new:
`google_mlkit_document_scanner` ^0.7.2, `image_picker` ^1.2.4, `flutter_image_compress` ^2.5.1, `path_provider`
(already used indirectly).

**Spec:** `docs/superpowers/specs/2026-12-23-fase-4-scan-struk-design.md` (§7, §8.3, §9 to §12, §14). Part 1
(`2026-12-23-fase-4-bagian-1-server.md`) is finished first: this part uses its answers and its `FinalReceipt`.

## Global Constraints

- Money is `int` rupiah, never `double`. A quantity is an `int` in thousandths (`375` = 0,375). Products of two
  amounts use `BigInt`.
- UI text in Indonesian, exactly as in the spec. Code and comments in English.
- Material comes from `package:material_ui/material_ui.dart`. Design v3 widgets and `AppColors` only; body width
  limited by `ContentWidth` (`SheetPage` does that).
- Repositories and the photo source throw `AppFailure` only.
- The photo lives in memory only. Files are deleted only inside the app's cache folders, never a gallery original.
- Text at 200% never cuts off an amount. A mark is always icon and text, never colour alone. Text contrast at
  least 4.5:1.
- After changing a freezed class: `dart run build_runner build --delete-conflicting-outputs`.
- No commits while working: the user tries the app first and then says when to commit. Branch `development`.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec (§7.2, §7.3, §10) in Task 1.

1. **Narrow receipts stay wider.** The spec shrinks the longest side to 1600 px. A long receipt cut out at 1:4 would
   then be 400 px wide, about 10 px per letter. So the short side is never shrunk below 800 px.
2. **A save waits at most 30 seconds**, then says there is no connection. Saving again is safe. ✕ and back do
   nothing while a save runs.
3. **Total but no items:** the one item is worth the total, and tax, service, discount and rounding start at 0, so
   the numbers match.
4. **The yellow mark of the whole item list** goes away after any item was opened and closed.

## Review Focus

1. A long, narrow receipt must stay readable after shrinking. → Task 5 `a narrow receipt keeps 800 px`.
2. The session has expired and the gateway answers 401 with `{"code": "UNAUTHORIZED_ASYMMETRIC_JWT",
   "message": "Invalid JWT"}` (seen on 2026-12-23), or with a number as the code: say "Sesi berakhir…", do not crash. → Task 4 `401 from the gateway`.
3. The save reply never comes: after 30 s the form is open again with every correction, and the second save sends
   the same id. → Task 7 `a save without an answer can be repeated`.
4. The price of an item is emptied while editing: it counts as Rp0, needs no category and is not saved. → Task 3
   `an item without a price`, Task 6 `emptying a price`.
5. Two quick taps on "Foto struk" must open one camera. → Task 7 `a second tap opens nothing`.

## File Structure

```
app/lib/core/
  theme/app_colors.dart                       + warning, warningFill
  widgets/warning_note.dart                   new: icon + text on the warning colour
  widgets/signed_rupiah_field.dart            new: RupiahField with a minus switch
  widgets/date_time_field.dart                + onClosed
  widgets/glass/sheet_page.dart               + bottomBar; saveLabel null hides the button
app/lib/features/transactions/
  application/transactions.dart               + runAndReload
  presentation/form_parts.dart                new: moved out of transaction_form.dart
app/lib/features/scan/
  domain/allocation.dart                      allocate()
  domain/quantity.dart                        parse and show quantities
  domain/scan_result.dart                     what the server answers
  domain/receipt_draft.dart                   the review screen's state and rules
  data/scan_repository.dart, supabase_scan_repository.dart, scan_errors.dart
  data/receipt_photo_source.dart, device_photo_source.dart
  presentation/scan_screen.dart               the four states
  presentation/receipt_review.dart            Periksa struk
  presentation/receipt_item_sheet.dart        Ubah barang / Tambah barang
  presentation/receipt_amount_sheets.dart     Total; Pajak & potongan
app/lib/features/home/scan_gate.dart, app/lib/app/router.dart, app/lib/main.dart    wiring
app/android/app/src/main/AndroidManifest.xml, app/ios/Runner/Info.plist
app/test/helpers/fake_scan_repository.dart, fake_photo_source.dart, app_harness.dart
app/test/features/scan/…                      one test file per file above
```

---

### Task 1: Packages, permissions, and proof that it still builds

**Files:** `app/pubspec.yaml`, `app/pubspec.lock`, `AndroidManifest.xml` (main), `Info.plist`

- [ ] **Step 1: Write the four choices above into the spec**, then add the packages: `flutter pub add
  google_mlkit_document_scanner image_picker flutter_image_compress path_provider dev:fake_async`. Expected: the versions above or newer minor versions; report anything else.
- [ ] **Step 2: Android:** `<uses-permission android:name="android.permission.INTERNET"/>` in the main manifest. Do
  **not** add `CAMERA`: neither plugin needs it, and declaring it would force a permission question.
- [ ] **Step 3: iOS:** `NSCameraUsageDescription` "DanaSense memakai kamera untuk memotret struk." and
  `NSPhotoLibraryUsageDescription` "DanaSense membuka foto struk yang kamu pilih."
- [ ] **Step 4: Build:** `flutter build apk --debug` and `flutter build ios --debug --no-codesign`. Expected: both
  succeed. A failure here (for example Android Gradle versions) is solved before any other task.
- [ ] **Step 5: Run** `flutter analyze && flutter test`. Expected: no issues; 571 tests pass.

---

### Task 2: Shared pieces

**Files:**
- Create: `core/widgets/warning_note.dart`, `core/widgets/signed_rupiah_field.dart`,
  `features/transactions/presentation/form_parts.dart`
- Modify: `app_colors.dart`, `date_time_field.dart`, `sheet_page.dart`, `transaction_form.dart`, `transactions.dart`
- Test: the matching test files

**Interfaces (Produces):**

```dart
// AppColors: light warning 0xFF805300 on warningFill 0xFFFFF3D1; dark 0xFFFFD466 on 0xFF453A16.
class WarningNote extends StatelessWidget { const WarningNote(this.text, {super.key}); }
class SignedRupiahField extends StatelessWidget {
  const SignedRupiahField({super.key, required this.controller, required this.label,
    required this.negative, required this.onChanged});
  /// The digits are in [controller]; the sign is separate.
  final bool negative;
  final void Function(bool negative) onChanged; // also called after typing
}
// DateTimeField: final VoidCallback? onClosed;   after the pickers close, picked or not
// SheetPage:     final Widget? bottomBar;        under the scrolling body, above the keyboard
//                final String? saveLabel;        null: no button
// TransactionActions:
/// Runs a write made by another feature, then reloads what is shown. A rejected write reloads nothing.
Future<void> runAndReload(Future<void> Function() write);
// form_parts.dart, moved from TransactionForm without changes in behaviour:
List<Choice<String>> walletChoices(List<Wallet> all, {String? keepId, String? exceptId});
List<Choice<String>> categoryChoices(List<Category> all, CategoryType type, {Set<String> keepIds = const {}});
class CategoryDot extends StatelessWidget { const CategoryDot(this.category, {super.key}); final Category? category; }
class BalanceNotice extends StatelessWidget { const BalanceNotice(this.wallets, {super.key}); final List<Wallet> wallets; }
```

- [ ] **Step 1: Write the failing tests:** `warning` on `warningFill`, on `sheet` and on `sheetCell` ≥ 4.5:1 in both
  modes (extend the contrast test); `WarningNote` shows `Icons.warning_amber_rounded` and its text;
  `SignedRupiahField`: tapping "Minus" calls `onChanged(true)` and shows `-Rp`, and its toggle is announced as a
  switch; `onClosed` is called once when a date is picked and once when the picker is cancelled; `SheetPage` with
  `bottomBar`: the bar stays visible after scrolling a long body and sits above a 300 px keyboard inset; with
  `saveLabel: null` there is no `FilledButton`; `runAndReload` reloads wallets, month total and Riwayat, and
  reloads nothing when the write throws.
- [ ] **Step 2: Run** those tests. Expected: FAIL (names do not exist).
- [ ] **Step 3: Implement.** Move the four form parts and let `TransactionForm` use them; `_write` in
  `TransactionActions` calls `runAndReload`.
- [ ] **Step 4: Run** `flutter analyze && flutter test`. Expected: all pass, and no existing transaction test had to
  change.

---

### Task 3: Allocation, quantities, and `ReceiptDraft`

**Files:** `features/scan/domain/*.dart` and their tests. No Flutter imports.

**Interfaces (Produces):**

```dart
/// Splits [total] over [prices] (spec §9). Same length and order; 0 for every price ≤ 0. Needs total > 0 and at
/// least one price > 0. The result always adds up to exactly [total].
List<int> allocate(int total, List<int> prices);

/// "0,375" → 375, "2" → 2000. Null when empty, 0, more than 3 decimals, or above 999.999.
int? parseQuantity(String text);
String formatQuantity(int thousandths); // 375 → "0,375", 2000 → "2"

enum DocumentKind { receipt, bcaTransfer, qrisPayment, unknown }

class ScanResult {
  factory ScanResult.fromJson(Map<String, Object?> json); // {extraction_id, draft, warnings}
  final String extractionId;
  final DocumentKind kind;
  final String? merchant;
  final DateTime? occurredAt;
  final int? total;
  final int tax, service, discount, rounding;
  final List<ScannedItem> items; // name, quantity (thousandths), unitPrice?, amount
  final Set<String> warnings;
  /// The §8.3 text for a document that is not a receipt; null for a receipt.
  String? get unsupportedMessage;
}

enum Doubt { total, date, items }
enum ReceiptStatus { noTotal, matches, differs, accepted }

@freezed ReceiptItem({required int key, required String name, required int quantity, int? unitPrice,
  required int amount, String? categoryId, bool doubtful = false}) {
  /// "2 × 25.000" when that is exactly [amount], "2 ×" when it is not, null for a quantity of 1.
  String? get quantityLabel;
  bool get needsCategory; // amount > 0
}

@freezed ReceiptDraft({required String merchant, required DateTime occurredAt, String? walletId,
  required List<ReceiptItem> items, int tax, int service, int discount, int rounding, int? total,
  String note, int? acceptedDifference, Set<Doubt> doubts, bool possibleDuplicate}) {
  factory ReceiptDraft.fromScan(ScanResult scan, {required DateTime now, required String? walletId});
  int get computed;            // Σ items + tax + service + rounding − discount
  int get difference;          // total − computed
  ReceiptStatus get status;    // tolerance 100; accepted only while acceptedDifference == difference
  String? get problem;         // the first reason Simpan is locked, null when it can be saved
  ReceiptDraft acceptTotal();  // and undoAccept()
  ReceiptDraft withCategory(Set<int> itemKeys, String categoryId); // empty set: every item that needs one
  ReceiptDraft putItem(ReceiptItem item); // replaces by key, else adds at the end; also removeItem(int key)
  int get nextKey;
  TransactionDraft toTransaction();        // an expense with the allocated lines, without Rp0 lines
  Map<String, Object?> toSaveParams(String id, String extractionId); // the 8 arguments of the RPC
  Map<String, Object?> toFinalJson();      // FinalReceipt of Part 1
}
```

  Texts of `problem`, in this order: `Isi total yang kamu bayar.`; `Barang + pajak Rp92.000, kurang Rp900` (or
  `lebih Rp…`; only `Barang Rp…` when tax, service, discount and rounding are all 0); `Tambah minimal satu barang
  yang harganya lebih dari Rp0.`; `3 barang belum punya kategori`; `Pilih dompet.`

- [ ] **Step 1: Write the failing tests for `allocate`:**

```dart
test('spec examples', () {
  expect(allocate(110000, [80000, 20000]), [88000, 22000]);
  expect(allocate(92900, [50000, 32000]), [56646, 36254]);
  expect(allocate(90000, [60000, 40000]), [54000, 36000]);
  expect(allocate(82900, [50000, 32900]), [50000, 32900]);
});
test('equal remainders: the upper item gets the rupiah', () {
  expect(allocate(100, [1, 1, 1]), [34, 33, 33]);
});
test('free and returned items get nothing', () {
  expect(allocate(30000, [40000, 0, -10000]), [30000, 0, 0]);
});
test('fewer rupiah than items', () => expect(allocate(2, [5, 5, 5]), [1, 1, 0]));
test('15-digit amounts do not overflow', () {
  const big = 999999999999999;
  expect(allocate(big, [big, big]), [500000000000000, 499999999999999]);
});
test('always adds up to the total', () {
  final random = Random(1);
  for (var i = 0; i < 500; i++) {
    final prices = List.generate(1 + random.nextInt(40), (_) => random.nextInt(200000) - 20000)..add(1000);
    final total = 1 + random.nextInt(3000000);
    expect(allocate(total, prices).reduce((a, b) => a + b), total);
  }
});
```

- [ ] **Step 2: Write the failing tests for the rest.** The basic receipt is Warung Sari from the spec's sketch: 2 ×
  Nasi ayam 50.000 (unit price 25.000), Shampo 32.000, tax 10.000, total 92.900.

| Group | Assertions |
| --- | --- |
| quantity | `0,375` ↔ 375; `0.375` → 375; `2` ↔ 2000; `1,2345`, `0`, empty, `abc` → null; `1,50` → 1500 → `1,5` |
| quantity label | `2 × 25.000`; `2 ×` for 2 × 25.000 = 49.000; `0,375 × 40.000` for 15.000; null for 1 |
| status | total null or 0 → `noTotal`; difference 100 and −100 → `matches`; 101 and −101 → `differs` |
| accept | `acceptTotal()` → `accepted`; then Shampo to 32.500 → `differs` again; back to 32.000 → `accepted`; `undoAccept()` → `differs` |
| problem | each text above, in that order, on a draft where everything after it is wrong too; `1 barang belum punya kategori`; null when complete |
| an item without a price | amount 0: `needsCategory` false, not counted in `problem`, not in the lines |
| a returned item | −10.000: lowers `computed`, needs no category, not in the lines |
| lines | accepted Warung Sari → amounts 56.646 and 36.254, descriptions `Nasi ayam` and `Shampo`, total 92.900 |
| categories in bulk | empty set → both items; `{key of Shampo}` → only that one; a Rp0 item stays without |
| defaults (§7.3) | no date → `now` and `Doubt.date`; total null → null; name of 100 letters → 80; `T00:00:00+07:00` → 00.00 WIB; no items with total 50.000 and tax 5.000 → one item `Warung Sari` 50.000, tax 0, `matches`; no store name → `Belanja` |
| marks | `LOW_CONFIDENCE:total`, `:occurred_at`, `:items`, `DATE_SUSPICIOUS`, `ITEM_MISMATCH:1` (second item only), `POSSIBLE_DUPLICATE`; `LOW_CONFIDENCE:reference_no` and `TOTAL_MISMATCH` mark nothing |
| other documents | `unknown`, `bca_transfer`, `qris_payment` → the two texts of §8.3 |

```dart
test('what is sent and stored', () {
  final draft = complete.acceptTotal(); // Warung Sari, 23 Dec 2026 05:40 UTC, wallet w1, categories c1 and c2
  expect(draft.toSaveParams('t1', 'e1'), {
    'p_id': 't1', 'p_extraction_id': 'e1', 'p_wallet_id': 'w1',
    'p_occurred_at': '2026-12-23T05:40:00.000Z',
    'p_lines': [
      {'category_id': 'c1', 'amount': 56646, 'description': 'Nasi ayam'},
      {'category_id': 'c2', 'amount': 36254, 'description': 'Shampo'},
    ],
    'p_merchant_or_party': 'Warung Sari', 'p_note': null, 'p_final': draft.toFinalJson(),
  });
  expect(draft.toFinalJson(), {
    'doc_type': 'receipt', 'merchant_or_party': 'Warung Sari',
    'occurred_at': '2026-12-23T12:40', // WIB, whatever the phone's time zone
    'total': 92900,
    'items': [{'name': 'Nasi ayam', 'amount': 50000}, {'name': 'Shampo', 'amount': 32000}],
    'tax': 10000, 'service_charge': 0, 'discount': 0, 'rounding': 0, 'accepted_difference': 900,
  });
});
```

- [ ] **Step 3: Run** `flutter test test/features/scan`. Expected: FAIL.
- [ ] **Step 4: Implement** the four files. `accepted_difference` is 0 unless `status` is `accepted`.
- [ ] **Step 5: Run** `flutter test test/features/scan && flutter analyze`. Expected: PASS.

---

### Task 4: `ScanRepository`

**Files:** `data/scan_repository.dart`, `supabase_scan_repository.dart`, `scan_errors.dart`;
`test/helpers/fake_scan_repository.dart`; tests in `test/features/scan/scan_repository_test.dart`

**Interfaces (Produces):**

```dart
abstract class ScanRepository {
  /// Reads a photo. Completing [cancel] stops the request; the answer is then ignored by the caller.
  Future<ScanResult> read(Uint8List jpeg, {Future<void>? cancel});
  /// Safe to repeat with the same [id].
  Future<void> save(String id, String extractionId, ReceiptDraft receipt);
}
final scanRepositoryProvider = Provider<ScanRepository>(…); // throws until overridden, like the others
/// §8.3: by `details['code']` when it is a known text, else by status 401, else by kind of error.
AppFailure scanFailure(Object error);
// FakeScanRepository: result, failNext, hold, loseNextReply, hang (never answers), calls, lastReceipt
```

- [ ] **Step 1: Write the failing tests** on `MockClient`, as in `supabase_repositories_test.dart`: `read` sends
  `POST /functions/v1/extract-document` with exactly `{image_base64, mime_type: 'image/jpeg', doc_type_hint:
  'receipt'}`; `save` sends `POST /rest/v1/rpc/save_receipt_transaction` with exactly the 8 keys. Then one table test
  over all ten codes of §8.3 with their texts, plus:

| Answer | Text |
| --- | --- |
| `401 from the gateway`: `{"code": "UNAUTHORIZED_ASYMMETRIC_JWT", "message": "Invalid JWT"}`, and the same with `"code": 401` | Sesi berakhir. Keluar lalu masuk lagi. |
| 500 with an HTML body; 200 with a body that is not a draft | Terjadi kesalahan. Coba lagi. |
| `http.ClientException` | Tidak ada koneksi internet. Coba lagi. |
| no answer to `read` for 60 s (`fakeAsync`) | Pembaca struk terlalu lama menjawab. Coba lagi. |
| no answer to `save` for 30 s | Tidak ada koneksi internet. Coba lagi. |
| `save` fails with `DS202` | the existing text for `DS202` |
| `save` fails with `23505` (the scan is already recorded under another id) | Struk ini sudah dicatat. Cek di Riwayat. |

- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.** `read` passes one `abortSignal` that completes on `cancel` or after 60 s.
- [ ] **Step 4: Run** `flutter test test/features/scan && flutter analyze`. Expected: PASS.

---

### Task 5: `ReceiptPhotoSource`

**Files:** `data/receipt_photo_source.dart`, `device_photo_source.dart`; `test/helpers/fake_photo_source.dart`;
`test/features/scan/device_photo_source_test.dart`

**Interfaces (Produces):**

```dart
enum PhotoOrigin { camera, gallery }
abstract class ReceiptPhotoSource {
  /// A JPEG that is upright, small and without metadata. Null when the user cancels.
  Future<Uint8List?> take(PhotoOrigin origin);
}
final receiptPhotoSourceProvider = Provider<ReceiptPhotoSource>(…);
/// What to pass as both minWidth and minHeight of the compressor for a [width] × [height] photo.
int shrinkSide(int width, int height);
class DevicePhotoSource implements ReceiptPhotoSource {
  /// Every plugin call can be replaced in a test; the defaults call the real ones.
  DevicePhotoSource({bool? useDocumentScanner, Future<String?> Function()? scanDocument,
    Future<String?> Function(ImageSource)? pickImage, Future<Uint8List> Function(String path)? shrink,
    Future<List<Directory>> Function()? cacheFolders});
}
```

- [ ] **Step 1: Write the failing tests.**

```dart
test('the longest side becomes 1600', () {
  expect(shrinkSide(4000, 3000), 1200); // 1600 × 1200
  expect(shrinkSide(3000, 4000), 1200); // the same for a turned photo
});
test('a narrow receipt keeps 800 px', () => expect(shrinkSide(1500, 6000), 800)); // 800 × 3200, not 400 × 1600
test('a small photo is not enlarged', () => expect(shrinkSide(700, 1200), 700));
```

| Case | Expected |
| --- | --- |
| camera on Android | the document scanner is used, the camera is not |
| the scanner throws `PlatformException('DocumentScanner', 'Operation cancelled')` | null, no camera |
| the scanner throws another `PlatformException`, or `MissingPluginException` | the plain camera is used |
| iOS (`useDocumentScanner: false`) | the plain camera |
| gallery | the gallery, never the scanner |
| picker returns null | null, `shrink` not called |
| result file inside a cache folder | deleted after shrinking, also when shrinking fails |
| result file outside the cache folders, or next to it (`/cache-other/x.jpg`), or `/cache/../x.jpg` | still there |
| shrinking gives an empty list or throws | `AppFailure` "Foto tidak bisa dibaca. Coba foto lain." |

- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.** The compressor scales by the smaller of the two ratios, so one value for both sides gives
  the right size whichever way the photo is turned; the size comes from `ui.ImageDescriptor`. Quality 80, JPEG,
  `keepExif: false`. Scanner: 1 page, JPEG, `ScannerMode.filter`, no gallery import, always `close()`.
  `pickImage(…, requestFullMetadata: false)`. Cache folders: `getTemporaryDirectory()` and `Directory.systemTemp`;
  compare paths after `resolveSymbolicLinks()`.
- [ ] **Step 4: Run** `flutter test test/features/scan && flutter analyze`. Expected: PASS.

---

### Task 6: "Periksa struk"

**Files:** `presentation/receipt_review.dart`, `receipt_item_sheet.dart`, `receipt_amount_sheets.dart`; tests
`receipt_review_test.dart`, `receipt_item_sheet_test.dart`

**Interfaces:**
- Consumes: Tasks 2 and 3.
- Produces:

```dart
class ReceiptReview extends StatefulWidget {
  const ReceiptReview({super.key, required this.initial, required this.photo, required this.wallets,
    required this.categories, required this.now, required this.busy, required this.onSubmit, this.pickDateTime});
  final Future<void> Function(ReceiptDraft receipt) onSubmit; // may throw AppFailure
}
/// Null when closed without "Selesai".
sealed class ItemEdit {} // ItemSaved(ReceiptItem item), ItemDeleted()
Future<ItemEdit?> editItem(BuildContext context, {ReceiptItem? item, required int key,
  required List<Category> categories});
Future<int?> editTotal(BuildContext context, int? total);
Future<Extras?> editExtras(BuildContext context, Extras extras); // ({int tax, int service, int discount, int rounding})
```

  Layout and texts are spec §7.2. The sub-sheets are `SheetPage`s with "Selesai", opened with `sheetRoute`. The item
  price and Pembulatan use `SignedRupiahField`; quantity uses `parseQuantity`. A row shows its amount beside the name
  and moves it under the name when it does not fit (as `Wallet` rows do with `TrailingAmount.widthOf`).

- [ ] **Step 1: Write the failing widget tests:**

| Test | What it checks |
| --- | --- |
| the sketch from the spec | total, `Barang + pajak Rp92.000, kurang Rp900`, `Pakai total Rp92.900`, both items, `2 × 25.000`, `Belum ada kategori` twice, `Pajak` Rp10.000; Simpan disabled |
| use this total | tap → `Selisih Rp900 dibagi ke tiap barang` and `Batalkan`; change Shampo's price → the question is back |
| all items at once | `Kategori untuk semua barang` → Makan → both rows show Makan, Simpan enabled |
| chosen items | tap Shampo's circle → `1 barang dipilih`, `Pilih kategori` → only Shampo changes, nothing chosen afterwards |
| edit an item | name, quantity, price, category change the row; `Hapus barang` removes it; ✕ changes nothing |
| emptying a price | the item becomes Rp0, `Belum ada kategori` disappears, no error |
| add an item | an empty sheet; the new row is last; "Selesai" is disabled without a name |
| no extras | `Pajak & diskon: tidak ada`; entering a discount shows only that row; Pembulatan −50 is kept |
| marks | a doubtful total, date, list and item each show a `WarningNote`; opening and closing (also cancelling) removes only that one; Simpan never depends on them |
| maybe recorded already | `Struk ini mungkin sudah dicatat.`; Simpan stays enabled |
| before the opening balance | the notice from the manual form, for the chosen wallet |
| photo | `Lihat foto struk` opens it, zoomable, and closes again |
| submit once | two quick taps on Simpan call `onSubmit` once with the draft on screen |
| rejected save | the message shows and is scrolled into view; every correction is still there |
| 200% text and a 320 px screen | no overflow, no ellipsis in any amount, for 15-digit amounts too |
| dark mode, high contrast | builds, marks keep icon and text |
| 60 items | scrolls to the last row; the category bar stays visible |
| screen reader | the circle is a checkbox named after the item; the status line is a live region |

- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement** the three files.
- [ ] **Step 4: Run** `flutter test && flutter analyze`. Expected: PASS.

---

### Task 7: "Scan struk" and wiring

**Files:** `presentation/scan_screen.dart`, `router.dart` (`static const scan = '/scan'`, a `sheetPage` above the
shell), `scan_gate.dart` (`context.push(Routes.scan)`), `main.dart` (two overrides), `test/helpers/app_harness.dart`
(`FakeScanRepository? scans`, `FakePhotoSource? photos`), tests `scan_screen_test.dart`, `scan_gate_test.dart`

**Interfaces:**
- Consumes: `receiptPhotoSourceProvider`, `scanRepositoryProvider`, `ReceiptReview`, `runAndReload`.
- Produces: `class ScanScreen extends ConsumerStatefulWidget`. Its states are a private sealed class:
  choosing, reading(photo), failed(photo, message), reviewing(photo, scan). The transaction id is made once per scan.

- [ ] **Step 1: Write the failing tests** with `pumpApp`, starting from Beranda. In `scan_gate_test.dart`, replace
  `complete: Scan says it is coming` with `complete: Scan opens the scan screen`.

| Test | What it checks |
| --- | --- |
| choose | "Foto struk", "Pilih dari galeri", the privacy text; no Simpan button |
| cancelled camera | still choosing, no message |
| a second tap opens nothing | two quick taps → the photo source is asked once |
| an unreadable photo | the message in a SnackBar, still choosing |
| reading | the photo, `Membaca struk…`; ✕ and back return to choosing, and the late answer changes nothing |
| failed | the message, `Coba lagi` sends the same bytes again, `Foto ulang` returns to choosing, `Catat manual` replaces this screen with Tambah transaksi |
| not a receipt, transfer proof | the §8.3 text on the failed screen |
| the whole way | scan → category for all → use this total → Simpan → `Transaksi disimpan`, back on Beranda with the new month total |
| leaving | ✕ and system back ask `Buang hasil scan?`; `Batal` keeps every correction; `Buang` goes to Beranda and sends nothing |
| a rejected save | the form is open with the message; the next save sends the same id |
| a save without an answer can be repeated | after 30 s: `Tidak ada koneksi internet. Coba lagi.`, corrections intact, same id again |
| leaving during a save | ✕ and back do nothing until it ends |
| primary wallet | is chosen at the start |

- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.** Follow `TransactionFormScreen` for the busy flag and for closing after a save.
- [ ] **Step 4: Run** `flutter analyze && flutter test && dart format --output=none --set-exit-if-changed lib/features/scan
  test/features/scan`. Expected: all pass.

---

### Task 8: On screen, with fake data

- [ ] **Step 1: Ask the user to allow the emulator**, then start it.
- [ ] **Step 2: Write `app/test/scan_on_screen.dart`** (no `_test` suffix, so `flutter test` skips it): the real app
  on in-memory fakes that walks the whole way slowly enough to watch, light then dark, then at 200% text. Run
  `flutter run -d emulator-5554 -t test/scan_on_screen.dart`.
- [ ] **Step 3: Look at screenshots** of every state against spec §7 and design v3. Fix what differs, each with a test.
- [ ] **Step 4: Delete the file.** Update `CLAUDE.md` (folder `features/scan`, the new widgets) and `PLAN.md` §7B
  where it differs from what was built.
- [ ] **Step 5: Ask the user to try it.** They run the real app; the photo screen, the scanner and one real receipt.
  Commit when they ask for it.

---

### Task 9: Real receipts and D7

- [ ] **Step 1: The user records at least 10 real receipts** that are not in `tools/eval/dataset/`. On the emulator:
  photos through "Pilih dari galeri". The camera and the cutting need a real Android phone.
- [ ] **Step 2: Ask permission to read the saved scans.** They are personal data and will be visible in this session.
  Export `id, raw_json, warnings, final_json` of the user's rows with `status = 'saved'` and `doc_type = 'receipt'`
  to `tools/eval/out/scans.json` (git-ignored).
- [ ] **Step 3: Run** `deno task score-scans`. Go through every id under "diperiksa manual" with the user: there the
  right item prices are not known.
- [ ] **Step 4: Check that every total in Riwayat is what the user paid.**
- [ ] **Step 5: Write the figures** (no receipt contents) to `tools/eval/RESULTS.md` and compare with D7: total ≥ 98%,
  item F1 ≥ 90%. If one is missed, the user decides: another model through `EXTRACT_MODEL`, or more examples.
- [ ] **Step 6: Delete** `tools/eval/out/scans.json`.

## Final checks

- [ ] `cd app && flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`
- [ ] `flutter build apk --debug` and `flutter build ios --debug --no-codesign` — Expected: both succeed.
- [ ] `deno task test` — Expected: all pass.
- [ ] `grep -rn "package:flutter/material.dart" app/lib app/test` — Expected: no output.
- [ ] `grep -rnw "double" app/lib/features/scan` — Expected: layout values only.
- [ ] `grep -rn "Segera hadir" app/lib` — Expected: no output.
- [ ] `git status --short tools/eval` — Expected: no receipt, photo or export.
- [ ] Docker and the emulator are off.
- [ ] Review the whole diff against this plan and the spec, point by point (§14).
- [ ] Phase 4 is done when the user confirms it (CLAUDE.md rule 1). Before Phase 5, ask D2, D6 and D8.

## Not in this part

BCA and QRIS, sharing into the app, automatic categories, several photos per scan, scanning offline (spec §4). A scan
that Android closes in the background (for example, too little memory while the camera is open) is lost and starts
again; nothing is saved by then.
