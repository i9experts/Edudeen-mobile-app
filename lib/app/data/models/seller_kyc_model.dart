/// Seller identity verification (GET /api/seller/kyc). Numbers arrive masked.
class SellerKyc {
  const SellerKyc({
    required this.status,
    required this.editable,
    this.sellerType,
    this.country,
    this.state,
    this.city,
    this.line,
    this.idType,
    this.fullName,
    this.idNumberMasked,
    this.taxNumberMasked,
    this.legalBusinessName,
    this.registrationNumber,
    this.bankAccountHolder,
    this.bankName,
    this.documents = const [],
    this.rejectionReason,
    this.missing = const [],
  });

  /// not_started | pending (in review) | approved | rejected.
  final String status;
  final bool editable;
  final String? sellerType;
  final String? country;
  final String? state;
  final String? city;
  final String? line;
  final String? idType;
  final String? fullName;
  final String? idNumberMasked;
  final String? taxNumberMasked;
  final String? legalBusinessName;
  final String? registrationNumber;
  final String? bankAccountHolder;
  final String? bankName;
  final List<KycDocument> documents;
  final String? rejectionReason;
  final List<String> missing;

  bool get isCompany => sellerType == 'company';
  bool hasDocument(String type) => documents.any((d) => d.type == type);

  factory SellerKyc.fromJson(Map<String, dynamic> j) {
    String? s(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    final a = j['address'] is Map ? Map<String, dynamic>.from(j['address'] as Map) : const <String, dynamic>{};
    return SellerKyc(
      status: s(j['status']) ?? 'not_started',
      editable: j['editable'] != false,
      sellerType: s(j['sellerType']),
      country: s(a['country']),
      state: s(a['state']),
      city: s(a['city']),
      line: s(a['line']),
      idType: s(j['idType']),
      fullName: s(j['fullName']),
      idNumberMasked: s(j['idNumberMasked']),
      taxNumberMasked: s(j['taxNumberMasked']),
      legalBusinessName: s(j['legalBusinessName']),
      registrationNumber: s(j['registrationNumber']),
      bankAccountHolder: s(j['bankAccountHolder']),
      bankName: s(j['bankName']),
      documents: [
        for (final d in (j['documents'] as List? ?? const []))
          if (d is Map) KycDocument(type: d['type']?.toString() ?? '', fileName: d['fileName']?.toString() ?? ''),
      ],
      rejectionReason: s(j['rejectionReason']),
      missing: [for (final m in (j['missing'] as List? ?? const [])) m.toString()],
    );
  }
}

class KycDocument {
  const KycDocument({required this.type, required this.fileName});
  final String type;
  final String fileName;
}
