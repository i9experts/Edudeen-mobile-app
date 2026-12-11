import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';

/// One movement of the buyer's wallet.
class WalletTxn {
  const WalletTxn({required this.type, required this.currency, required this.amount, this.balanceAfter = 0, this.note, this.createdAt});

  /// admin_credit | admin_debit | order_payment | order_refund
  final String type;
  final String currency;

  /// Signed: + credit, - debit.
  final double amount;
  final double balanceAfter;
  final String? note;
  final DateTime? createdAt;

  factory WalletTxn.fromJson(Map<String, dynamic> j) => WalletTxn(
        type: '${j['type'] ?? ''}',
        currency: '${j['currency'] ?? 'PKR'}',
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        balanceAfter: (j['balanceAfter'] as num?)?.toDouble() ?? 0,
        note: j['note']?.toString(),
        createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}'),
      );
}

class WalletSummary {
  const WalletSummary({this.balances = const {}, this.transactions = const [], this.hasMore = false});

  /// Balance per currency code (PKR, USD).
  final Map<String, double> balances;
  final List<WalletTxn> transactions;
  final bool hasMore;
}

class WalletRepository {
  WalletRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  static List<WalletTxn> _txns(dynamic list) =>
      (list as List? ?? []).whereType<Map>().map((e) => WalletTxn.fromJson(Map<String, dynamic>.from(e))).toList();

  /// GET /api/wallet. Throws so the screen can offer Retry.
  Future<WalletSummary> fetch() async {
    final r = await _client.get(ApiConstants.wallet, requiresAuth: true);
    final data = r.data['data'] as Map;
    return WalletSummary(
      balances: {
        for (final b in (data['balances'] as List? ?? []).whereType<Map>()) '${b['currency']}': (b['balance'] as num?)?.toDouble() ?? 0,
      },
      transactions: _txns(data['recent']),
      hasMore: data['hasMore'] == true,
    );
  }

  /// GET /api/wallet/transactions?page=
  Future<({List<WalletTxn> items, bool hasMore})> fetchPage(int page) async {
    final r = await _client.get(ApiConstants.walletTransactions, requiresAuth: true, queryParameters: {'page': page, 'limit': 20});
    final data = r.data['data'] as Map;
    return (items: _txns(data['transactions']), hasMore: data['hasMore'] == true);
  }
}
