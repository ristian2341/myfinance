import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/database_service.dart';

class AuditLogItem {
  final int id;
  final String userId;
  final String activity;
  final String module;
  final String? transactionId;
  final String? documentNumber;
  final String? beforeData;
  final String? afterData;
  final String timestamp;
  final String? reason;

  AuditLogItem({
    required this.id,
    required this.userId,
    required this.activity,
    required this.module,
    this.transactionId,
    this.documentNumber,
    this.beforeData,
    this.afterData,
    required this.timestamp,
    this.reason,
  });

  factory AuditLogItem.fromMap(Map<String, dynamic> map) {
    return AuditLogItem(
      id: map['id'] ?? 0,
      userId: map['user_id'] ?? 'SYSTEM',
      activity: map['activity'] ?? '',
      module: map['module'] ?? '',
      transactionId: map['transaction_id'],
      documentNumber: map['document_number'],
      beforeData: map['before_data'],
      afterData: map['after_data'],
      timestamp: map['timestamp'] ?? '',
      reason: map['reason'],
    );
  }
}

class AuditLogController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;

  var logList = <AuditLogItem>[].obs;
  var isLoading = false.obs;
  var searchQuery = ''.obs;
  var selectedModule = 'SEMUA'.obs;

  @override
  void onInit() {
    super.onInit();
    loadAuditLogs();
  }

  Future<void> loadAuditLogs() async {
    try {
      isLoading.value = true;
      final q = searchQuery.value.trim();
      final mod = selectedModule.value;

      String whereClause = '1=1';
      List<dynamic> args = [];

      if (mod != 'SEMUA') {
        whereClause += ' AND module = ?';
        args.add(mod);
      }

      if (q.isNotEmpty) {
        whereClause += ' AND (document_number LIKE ? OR activity LIKE ? OR user_id LIKE ? OR reason LIKE ?)';
        final match = '%$q%';
        args.addAll([match, match, match, match]);
      }

      final sql = '''
        SELECT * FROM (
          SELECT id, user_id, activity, module, transaction_id, document_number, before_data, after_data, timestamp, reason
          FROM audit_accounting
          UNION ALL
          SELECT id, user_id, activity, module, transaction_id, document_number, before_data, after_data, timestamp, reason
          FROM audit_finance
        ) WHERE $whereClause
        ORDER BY timestamp DESC
        LIMIT 200
      ''';

      final rows = await db.rawQuery(sql, args);
      logList.assignAll(rows.map((e) => AuditLogItem.fromMap(e)).toList());
    } catch (e) {
      // Ignored
    } finally {
      isLoading.value = false;
    }
  }
}
