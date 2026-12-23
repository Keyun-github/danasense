/// Splits [total] over [prices] in proportion (spec §9): one share per price,
/// in the same order. Prices of 0 or less get 0. The shares always add up to
/// exactly [total].
///
/// [total] must be above 0, and at least one price too.
List<int> allocate(int total, List<int> prices) {
  // A product of two 15-digit amounts does not fit an int.
  final sum = BigInt.from(
    prices.fold<int>(0, (sum, price) => price > 0 ? sum + price : sum),
  );
  final shares = List.filled(prices.length, 0);
  final rests = <({int index, BigInt rest})>[];
  var left = total;
  for (final (index, price) in prices.indexed) {
    if (price <= 0) continue;
    final product = BigInt.from(total) * BigInt.from(price);
    shares[index] = (product ~/ sum).toInt();
    left -= shares[index];
    rests.add((index: index, rest: product % sum));
  }
  // The rupiah lost by rounding down: the largest remainder first, the upper
  // item when they are equal.
  rests.sort((a, b) {
    final byRest = b.rest.compareTo(a.rest);
    return byRest != 0 ? byRest : a.index.compareTo(b.index);
  });
  for (final (:index, rest: _) in rests.take(left)) {
    shares[index]++;
  }
  return shares;
}
