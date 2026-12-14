import 'package:dune_billing/models/bill.dart';
import 'package:dune_billing/models/shop_settings.dart';
import 'package:dune_billing/services/invoice_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generates a branded PDF invoice', () async {
    final bill = Bill(
      invoiceNo: 'INV-00001',
      customerName: 'Test customer',
      phone: '9876543210',
      items: [BillItem('Kurti', 1.25, 1123.75)],
      totalWeight: 1.25,
      rate: 899,
      subtotal: 1123.75,
      offerName: 'Buy 1 kg get 0.1 kg free',
      offerDetails: 'Buy 1 kg, get 0.1 kg free',
      freeKg: 0.1,
      offerDiscount: 89.9,
      extraDiscount: 0,
      gstPercent: 0,
      gst: 0,
      roundOff: 0,
      total: 1034,
      paymentMode: 'Cash',
      paid: 1034,
      balance: 0,
      createdAt: DateTime(2026, 12, 14),
    );

    final bytes = await InvoiceService.invoicePdf(bill, ShopSettings());

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
