import 'package:book_store_app/app/components/report_content_sheet.dart';
import 'package:book_store_app/app/data/repositories/messaging_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('report reasons map to the backend enum', () {
    expect(ContentReportReasons.codes, ['spam', 'harassment', 'inappropriate_content', 'fraud', 'prohibited_item', 'other']);
    expect(ContentReportReasons.label('fraud'), 'Fake or misleading');
    expect(ContentReportReasons.label('inappropriate_content'), 'Offensive');
  });
  test('blocks list rows parse, a deleted user is shown as-is', () {
    final u = BlockedUser.fromJson({'targetId': 'a1', 'targetRole': 'seller', 'name': 'Deleted user', 'avatar': null, 'createdAt': '2026-12-01T10:00:00.000Z'});
    expect(u.name, 'Deleted user');
    expect(u.avatar, isNull);
    expect(u.createdAt, isNotNull);
    expect(BlockedUser.fromJson({'targetId': 'b'}).name, 'Deleted user');
  });
}
