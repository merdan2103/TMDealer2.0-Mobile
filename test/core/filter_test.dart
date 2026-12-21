import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/features/history/data/history_models.dart';
import 'package:tmdealer_mobile/features/products/data/product_models.dart';
import 'package:tmdealer_mobile/features/transfers/data/transfer_models.dart';

void main() {
  test('history presentation hides technical values behind human labels', () {
    expect(historyOperationKey('package_transfer'), 'package_transfer');
    expect(historyOperationKey('confirm_purchase'), 'confirm_purchase');
    expect(historyOperationKey('internal_event'), 'unknown');
    expect(historyStatusKey('awaiting_confirmation'), 'pending');
    expect(historyStatusKey('mystery'), 'unknown');
    expect(formatHistoryDate('2026-12-21T11:26:16.679408Z'), matches(RegExp(r'^\d{2}\.\d{2}\.2026, \d{2}:\d{2}$')));
  });

  test('history filtering includes the complete requested end date', () {
    final rows = <Map<String, dynamic>>[
      {'created_at': '2025-03-10T00:00:00Z', 'action': 'transfer', 'product': 'Tea', 'status': 'accepted'},
      {'created_at': '2025-03-10T18:59:59.999999Z', 'action': 'sale', 'product': 'Tea', 'status': 'completed'},
      {'created_at': '2025-03-10T19:00:00Z', 'action': 'sale', 'product': 'Tea', 'status': 'completed'},
    ];

    final result = filterHistory(rows, const HistoryFilter(from: '2025-03-10', to: '2025-03-10', operation: 'sale'));

    expect(result, hasLength(1));
    expect(result.single['action'], 'sale');
  });

  test('product and transfer filters select existing server rows', () {
    final products = <Map<String, dynamic>>[
      {'name': 'Green Tea', 'sku': 'TEA-1', 'category': {'name': 'Drinks'}, 'locked': false},
      {'name': 'Soap', 'sku': 'SOAP-1', 'category': {'name': 'Household'}, 'locked': true},
    ];
    final transfers = <Map<String, dynamic>>[
      {'product': 'Green Tea', 'source': 'Factory', 'target': 'Dealer', 'status': 'accepted'},
      {'product': 'Soap', 'source': 'Factory', 'target': 'Shop', 'status': 'accepted'},
    ];

    expect(filterProducts(products, const ProductFilter(query: 'tea', category: 'Drinks')), hasLength(1));
    expect(filterTransfers(transfers, const TransferFilter(source: 'Factory', product: 'Green Tea')), hasLength(1));
  });
}
