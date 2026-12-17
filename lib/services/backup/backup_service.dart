import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/local/database/app_database.dart';

/// Resumo de um backup (mostrado antes de restaurar).
class BackupSummary {
  const BackupSummary({
    required this.createdAt,
    required this.lists,
    required this.listItems,
    required this.reminders,
    required this.orders,
    required this.products,
    required this.cartItems,
  });

  final DateTime? createdAt;
  final int lists;
  final int listItems;
  final int reminders;
  final int orders;
  final int products;
  final int cartItems;
}

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Backup e restauração de TODOS os dados locais do ShopNote: listas,
/// agenda, carrinho, pedidos, catálogo e preferências de aparência.
///
/// Exporta tabela por tabela de forma genérica, então tabelas novas que
/// forem criadas no futuro entram no backup automaticamente. A sessão e a
/// senha NÃO vão para o arquivo.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const int formatVersion = 1;
  static const String _lastBackupKey = 'backup.lastAt';

  /// Preferências (SharedPreferences) que vão junto no backup.
  static const List<String> _prefKeys = ['theme.paletteIndex', 'theme.mode'];

  // ---- Exportar -------------------------------------------------------------

  Future<Uint8List> exportBytes() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _db.allTables) {
      final name = table.actualTableName;
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = [
        for (final r in rows)
          r.data.map((k, v) => MapEntry(k, _encodeValue(v))),
      ];
    }

    final prefs = await SharedPreferences.getInstance();
    final settings = <String, Object?>{
      for (final k in _prefKeys)
        if (prefs.containsKey(k)) k: prefs.get(k),
    };

    final json = jsonEncode({
      'app': 'ShopNote',
      'format': formatVersion,
      'schemaVersion': _db.schemaVersion,
      'createdAt': DateTime.now().toIso8601String(),
      'tables': tables,
      'settings': settings,
    });
    await prefs.setString(_lastBackupKey, DateTime.now().toIso8601String());
    return Uint8List.fromList(utf8.encode(json));
  }

  Future<DateTime?> lastBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastBackupKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  // ---- Ler / validar --------------------------------------------------------

  Map<String, dynamic> _parse(Uint8List bytes) {
    Map<String, dynamic> map;
    try {
      map = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('Este arquivo não é um backup do ShopNote.');
    }
    if (map['app'] != 'ShopNote' || map['tables'] is! Map) {
      throw BackupException('Este arquivo não é um backup do ShopNote.');
    }
    final schema = (map['schemaVersion'] as num?)?.toInt() ?? 0;
    if (schema > _db.schemaVersion) {
      throw BackupException(
        'Este backup foi feito numa versão mais nova do ShopNote. '
        'Atualize o app para restaurar.',
      );
    }
    return map;
  }

  BackupSummary summarize(Uint8List bytes) {
    final map = _parse(bytes);
    final tables = Map<String, dynamic>.from(map['tables'] as Map);
    int count(String tableName) => (tables[tableName] as List?)?.length ?? 0;
    return BackupSummary(
      createdAt: DateTime.tryParse((map['createdAt'] ?? '').toString()),
      lists: count(_db.shoppingListsTable.actualTableName),
      listItems: count(_db.shoppingListItemsTable.actualTableName),
      reminders: count(_db.remindersTable.actualTableName),
      orders: count(_db.ordersTable.actualTableName),
      products: count(_db.productsTable.actualTableName),
      cartItems: count(_db.cartItemsTable.actualTableName),
    );
  }

  // ---- Restaurar ------------------------------------------------------------

  /// Substitui os dados atuais pelos do backup.
  Future<void> restore(Uint8List bytes) async {
    final map = _parse(bytes);
    final tables = Map<String, dynamic>.from(map['tables'] as Map);

    await _db.transaction(() async {
      for (final table in _db.allTables) {
        final name = table.actualTableName;
        final rows = tables[name];
        if (rows is! List) continue; // tabela não existia no backup
        final validColumns = table.$columns.map((c) => c.name).toSet();

        await _db.customStatement('DELETE FROM "$name"');
        for (final raw in rows) {
          final row = Map<String, dynamic>.from(raw as Map)
            ..removeWhere((k, _) => !validColumns.contains(k));
          if (row.isEmpty) continue;
          final columns = row.keys.toList();
          final placeholders = List.filled(columns.length, '?').join(', ');
          await _db.customStatement(
            'INSERT OR REPLACE INTO "$name" '
            '(${columns.map((c) => '"$c"').join(', ')}) '
            'VALUES ($placeholders)',
            [for (final c in columns) _decodeValue(row[c])],
          );
        }
      }
    });

    // Avisa as telas que os dados mudaram.
    _db.markTablesUpdated(_db.allTables);

    final settings = map['settings'];
    if (settings is Map) {
      final prefs = await SharedPreferences.getInstance();
      for (final entry in settings.entries) {
        final key = entry.key.toString();
        if (!_prefKeys.contains(key)) continue;
        final v = entry.value;
        if (v is int) await prefs.setInt(key, v);
        if (v is String) await prefs.setString(key, v);
        if (v is bool) await prefs.setBool(key, v);
        if (v is double) await prefs.setDouble(key, v);
      }
    }
  }

  // ---- Valores binários (BLOB) ----------------------------------------------

  static Object? _encodeValue(Object? v) {
    if (v is Uint8List) return {r'$b64': base64Encode(v)};
    return v;
  }

  static Object? _decodeValue(Object? v) {
    if (v is Map && v.containsKey(r'$b64')) {
      return base64Decode(v[r'$b64'] as String);
    }
    return v;
  }
}
