import 'package:flutter_test/flutter_test.dart';
import 'package:dune_billing/models/offer.dart';

void main() {
  final offer = Offer(
      name: 'Buy 5kg get 0.5kg free',
      type: OfferType.freeWeight,
      buyKg: 5,
      value: 0.5);

  test('5.5 kg on the scale gives 0.5 kg free', () {
    final r = offer.evaluate(5.5, 899);
    expect(r.freeKg, 0.5);
    expect(r.discount, closeTo(449.5, 0.001));
  });

  test('5 kg alone gives no free weight yet', () {
    expect(offer.evaluate(5, 899).discount, 0);
  });
}
