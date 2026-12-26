import '../core/dates.dart';
import '../features/budgets/domain/budget.dart';
import '../features/categories/domain/category.dart';
import '../features/categories/domain/category_templates.dart';
import '../features/reports/domain/month_report.dart' show kTrendMonths;
import '../features/transactions/domain/transaction.dart';
import '../features/wallets/domain/wallet.dart';
import 'demo_store.dart';

const _bca = 'demo-bca';
const _gopay = 'demo-gopay';
const _cash = 'demo-tunai';
const _feeCategory = 'Lain-lain';

/// Something that happens in every month, at [day] and time.
class _Plan {
  /// [amounts] are per category name: one for every month, or one for each of
  /// the six months, oldest first. 0 is none in that month.
  const _Plan(
    this.day,
    this.hour,
    this.minute,
    this.walletId,
    this.text,
    this.amounts,
  ) : toWalletId = null,
      moved = 0,
      fee = 0;

  const _Plan.transfer(
    this.day,
    this.hour,
    this.minute,
    this.walletId,
    this.toWalletId,
    this.text,
    this.moved, {
    this.fee = 0,
  }) : amounts = const {};

  final int day;
  final int hour;
  final int minute;
  final String walletId;
  final String? toWalletId;

  /// The shop, or the note of a transfer.
  final String text;
  final Map<String, List<int>> amounts;

  /// The amount of a transfer.
  final int moved;

  /// Above 0 for a transfer that was scanned from a proof.
  final int fee;
}

const _everyMonth = [
  _Plan(1, 8, 0, _bca, 'Gaji bulanan', {
    'Gaji': [5500000],
  }),
  _Plan(2, 9, 0, _bca, 'Kos', {
    'Tagihan': [1500000],
  }),
  _Plan.transfer(2, 17, 30, _bca, _cash, 'Tarik tunai', 250000),
  _Plan.transfer(3, 10, 0, _bca, _gopay, 'Isi saldo', 250000, fee: 1000),
  _Plan(4, 8, 0, _bca, 'Internet rumah', {
    'Internet & pulsa': [350000],
  }),
  _Plan(4, 12, 30, _gopay, 'Warung Bu Tini', {
    'Makan di luar': [32000, 28000, 35000, 30000, 41000, 33000],
  }),
  _Plan(5, 19, 10, _bca, 'Token listrik', {
    'Listrik': [302000, 352000, 302000, 402000, 352000, 302000],
  }),
  _Plan(6, 10, 15, _bca, 'Swalayan Contoh', {
    'Belanja dapur': [286500, 312400, 268900, 341200, 298700, 305300],
    'Kebutuhan rumah': [96000, 84500, 112000, 78900, 131500, 89000],
    'Perawatan diri': [45000, 0, 62500, 38000, 54000, 47500],
  }),
  _Plan(7, 8, 5, _gopay, 'Ojek online', {
    'Ojol & taksi': [24000, 31500, 18000, 27500, 22000, 26000],
  }),
  _Plan(8, 16, 0, _cash, 'Jajan sore', {
    'Jajan & kopi': [18000, 24000, 15000, 28000, 21000, 19000],
  }),
  _Plan(9, 7, 40, _bca, 'Isi bensin', {
    'Bensin': [150000, 150000, 200000, 150000, 200000, 150000],
  }),
  _Plan(10, 9, 20, _bca, 'Air bulanan', {
    'Air': [84200, 91600, 79800, 88400, 93100, 86700],
  }),
  _Plan(11, 19, 30, _gopay, 'Nonton bioskop', {
    'Hiburan': [0, 110000, 0, 95000, 120000, 85000],
  }),
  _Plan(12, 6, 45, _cash, 'Pasar pagi', {
    'Belanja dapur': [87000, 64500, 92000, 71000, 83500, 78000],
  }),
  _Plan(13, 19, 0, _bca, 'Makan malam keluarga', {
    'Makan di luar': [245000, 0, 318000, 186000, 274000, 228000],
  }),
  _Plan(14, 18, 20, _gopay, 'Ojek online', {
    'Ojol & taksi': [36000, 29000, 42500, 33000, 38500, 31000],
  }),
  _Plan(15, 15, 0, _bca, 'Toko Baju Contoh', {
    'Pakaian': [0, 329000, 0, 0, 459000, 0],
  }),
  _Plan(16, 11, 0, _cash, 'Parkir dan tol', {
    'Parkir & tol': [15000, 25000, 10000, 35000, 20000, 15000],
  }),
  _Plan(17, 20, 0, _bca, 'Langganan film', {
    'Hiburan': [59000],
  }),
  _Plan(18, 13, 15, _bca, 'Apotek', {
    'Kesehatan': [0, 126500, 0, 214000, 0, 98000],
  }),
  _Plan(19, 15, 45, _gopay, 'Kedai Kopi Contoh', {
    'Jajan & kopi': [38000, 42000, 29000, 45000, 36000, 34000],
  }),
  _Plan(20, 10, 30, _bca, 'Swalayan Contoh', {
    'Belanja dapur': [198600, 224300, 176900, 251800, 207400, 215200],
  }),
  _Plan(21, 12, 10, _cash, 'Warung Bu Tini', {
    'Makan di luar': [52000, 47000, 61000, 44000, 58000, 49000],
  }),
  _Plan(22, 9, 0, _bca, 'Kursus online', {
    'Pendidikan': [0, 0, 349000, 0, 0, 199000],
  }),
  _Plan(23, 7, 50, _bca, 'Isi bensin', {
    'Bensin': [150000, 200000, 150000, 150000, 200000, 150000],
  }),
  _Plan(24, 21, 0, _gopay, 'Ojek online', {
    'Ojol & taksi': [21000, 26500, 33000, 19500, 28000, 24500],
  }),
  _Plan(25, 9, 0, _bca, 'Bonus proyek', {
    'Bonus': [0, 0, 1250000, 0, 0, 0],
  }),
  _Plan(26, 18, 45, _bca, 'Makan bersama teman', {
    'Makan di luar': [164000, 211000, 0, 238000, 152000, 187000],
  }),
  _Plan(27, 14, 0, _cash, 'Iuran RT', {
    'Lain-lain': [50000, 0, 75000, 50000, 0, 50000],
  }),
  _Plan(28, 10, 0, _bca, 'Swalayan Contoh', {
    'Belanja dapur': [142300, 118700, 166400, 129900, 154600, 138200],
  }),
];

const _everyDay = [
  _Plan(0, 7, 30, _gopay, 'Kedai Kopi Contoh', {
    'Jajan & kopi': [23000],
  }),
  _Plan(0, 12, 20, _cash, 'Warung Bu Tini', {
    'Makan di luar': [27000],
  }),
];

const _lastMonthBudgets = {
  'Makan & Minum': 1500000,
  'Transportasi': 600000,
  'Belanja': 500000,
  'Tagihan': 2400000,
  'Hiburan': 200000,
};

/// Without Hiburan, so that "Salin dari bulan lalu" has something to copy.
const _thisMonthBudgets = {
  'Makan & Minum': 1400000,
  'Transportasi': 600000,
  'Belanja': 500000,
  'Tagihan': 2400000,
};

/// Six months of invented data that end with today, so that the demo looks used
/// on any day. The same day always gives the same data.
DemoStore demoSeed(DateTime now) {
  final time = truncateToMinute(now);
  final thisMonth = monthOf(now);
  final categories = _categories();
  final byName = {for (final c in categories) c.name: c};
  final transactions = _Transactions(byName);

  for (var index = 0; index < kTrendMonths; index++) {
    final month = addMonths(thisMonth, index - kTrendMonths + 1);
    for (final plan in _everyMonth) {
      final at = month.copyWith(
        day: plan.day,
        hour: plan.hour,
        minute: plan.minute,
      );
      if (dayOf(at).isAfter(dayOf(now))) continue;
      transactions.add(plan, at.isAfter(time) ? time : at, index);
    }
  }
  for (final plan in _everyDay) {
    final at = dayOf(now).copyWith(hour: plan.hour, minute: plan.minute);
    transactions.add(plan, at.isAfter(time) ? time : at, 0);
  }

  return DemoStore(
    wallets: _wallets(addMonths(thisMonth, 1 - kTrendMonths)),
    categories: categories,
    transactions: transactions.all,
    budgets: [
      for (final (month, amounts) in [
        (addMonths(thisMonth, -1), _lastMonthBudgets),
        (thisMonth, _thisMonthBudgets),
      ])
        for (final MapEntry(key: name, value: amount) in amounts.entries)
          Budget(categoryId: byName[name]!.id, month: month, amount: amount),
    ],
    adminFeeCategoryId: byName[_feeCategory]!.id,
  );
}

List<Wallet> _wallets(DateTime openedAt) => [
  for (final (id, name, kind, opening) in const [
    (_bca, 'BCA', WalletKind.bank, 1850000),
    (_gopay, 'GoPay', WalletKind.ewallet, 120000),
    (_cash, 'Tunai', WalletKind.cash, 150000),
  ])
    Wallet(
      id: id,
      name: name,
      kind: kind,
      isPrimary: id == _bca,
      archived: false,
      openingBalance: opening,
      openingBalanceAt: openedAt,
      balance: opening,
    ),
];

/// All templates, as if the visitor had checked every one.
List<Category> _categories() {
  Category category(
    CategoryTemplate template,
    String id,
    int sortOrder, [
    String? parentId,
  ]) => Category(
    id: id,
    parentId: parentId,
    name: template.name,
    type: template.type,
    icon: template.icon,
    color: template.color,
    sortOrder: sortOrder,
    archived: false,
  );
  return [
    for (final (index, parent) in kCategoryTemplates.indexed) ...[
      category(parent, 'demo-kategori-$index', index),
      for (final (sub, child) in parent.children.indexed)
        category(
          child,
          'demo-kategori-$index-$sub',
          sub,
          'demo-kategori-$index',
        ),
    ],
  ];
}

/// Turns plans into transactions, in order.
class _Transactions {
  _Transactions(this._categories);

  /// By name.
  final Map<String, Category> _categories;
  final List<Transaction> all = [];
  final Map<String, int> _perDay = {};

  /// `demo-2026-12-06-0`, then `-1`, and so on.
  String _nextId(DateTime at) {
    final day = toDbDate(at);
    final count = _perDay.update(day, (n) => n + 1, ifAbsent: () => 0);
    return 'demo-$day-$count';
  }

  void add(_Plan plan, DateTime at, int monthIndex) {
    if (plan.toWalletId != null) return _addTransfer(plan, at);
    _addLines(plan.walletId, at, plan.text, {
      for (final MapEntry(key: name, value: amounts) in plan.amounts.entries)
        name: amounts.length == 1 ? amounts.single : amounts[monthIndex],
    });
  }

  void _addTransfer(_Plan plan, DateTime at) {
    final id = _nextId(at);
    final scanned = plan.fee > 0;
    all.add(
      Transaction(
        id: id,
        type: TransactionType.transfer,
        walletId: plan.walletId,
        toWalletId: plan.toWalletId,
        occurredAt: at,
        totalAmount: plan.moved,
        merchantOrParty: null,
        note: plan.text,
        lines: const [],
        source: scanned ? 'bca_transfer' : 'manual',
        referenceNo: scanned
            ? 'CONTOH${toDbDate(at).substring(0, 7).replaceFirst('-', '')}'
            : null,
      ),
    );
    if (!scanned) return;
    _addLines(
      plan.walletId,
      at,
      'Biaya admin transfer',
      {_feeCategory: plan.fee},
      source: 'bca_transfer',
      relatedTo: id,
    );
  }

  void _addLines(
    String walletId,
    DateTime at,
    String merchant,
    Map<String, int> amounts, {
    String source = 'manual',
    String? relatedTo,
  }) {
    final parts = [
      for (final MapEntry(key: name, value: amount) in amounts.entries)
        if (amount > 0) (name, amount),
    ];
    if (parts.isEmpty) return;
    final id = _nextId(at);
    final isIncome = _categories[parts.first.$1]!.type == CategoryType.income;
    all.add(
      Transaction(
        id: id,
        type: isIncome ? TransactionType.income : TransactionType.expense,
        walletId: walletId,
        toWalletId: null,
        occurredAt: at,
        totalAmount: parts.fold(0, (sum, part) => sum + part.$2),
        merchantOrParty: merchant,
        note: null,
        source: source,
        relatedTransactionId: relatedTo,
        lines: [
          for (final (index, (name, amount)) in parts.indexed)
            TransactionLine(
              id: '$id-$index',
              categoryId: _categories[name]!.id,
              description: null,
              amount: amount,
              sortOrder: index,
            ),
        ],
      ),
    );
  }
}
