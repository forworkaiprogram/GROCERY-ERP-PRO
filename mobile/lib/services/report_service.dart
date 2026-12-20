import 'package:intl/intl.dart';
import '../core/utils.dart';
import 'database_service.dart';

class ReportService {
  ReportService(this.db);
  final DatabaseService db;
  Future<Map<String, double>> dashboard() async {
    final today = dayKey(DateTime.now());
    final month = DateFormat('yyyy-MM').format(DateTime.now());
    final salesToday = await db.queryOne(
        "SELECT COALESCE(SUM(final_total),0) AS value, COUNT(*) AS count FROM sales WHERE status='completed' AND date(created_at)=date(?)",
        [today]);
    final salesMonth = await db.queryOne(
        "SELECT COALESCE(SUM(final_total),0) AS value FROM sales WHERE status='completed' AND strftime('%Y-%m',created_at)=?",
        [month]);
    final profit = await db.queryOne(
        "SELECT COALESCE(SUM(s.final_total-(SELECT SUM(si.cost_price) FROM sale_items si WHERE si.sale_id=s.id)),0) AS value FROM sales s WHERE s.status='completed' AND date(s.created_at)=date(?)",
        [today]);
    final debts = await db.queryOne(
        "SELECT COALESCE(SUM(amount-paid_amount),0) AS value FROM debts WHERE status!='paid'");
    final suppliers = await db.queryOne(
        "SELECT COALESCE(SUM(total-paid_amount),0) AS value FROM purchases WHERE status!='paid'");
    final low = await db.queryOne(
        'SELECT COUNT(*) AS count FROM products WHERE is_active=1 AND total_units<=reorder_level');
    final expiry = await db.queryOne(
        "SELECT COUNT(*) AS count FROM products WHERE is_active=1 AND expiry_date IS NOT NULL AND expiry_date!='' AND date(expiry_date) BETWEEN date('now') AND date('now','+90 days')");
    return {
      'sales_today': number(salesToday?['value']),
      'invoices_today': (salesToday?['count'] as int? ?? 0).toDouble(),
      'sales_month': number(salesMonth?['value']),
      'profit_today': number(profit?['value']),
      'debts': number(debts?['value']),
      'suppliers': number(suppliers?['value']),
      'low_stock': (low?['count'] as int? ?? 0).toDouble(),
      'expiring': (expiry?['count'] as int? ?? 0).toDouble()
    };
  }

  Future<List<Map<String, dynamic>>> salesLast7Days() => db.rawQuery(
      "SELECT date(created_at) AS day, SUM(final_total) AS value FROM sales WHERE status='completed' AND date(created_at)>=date('now','-6 days') GROUP BY date(created_at) ORDER BY day");
  Future<
      List<
          Map<String, dynamic>>> topProducts({int limit = 5}) => db.rawQuery(
      "SELECT product_name AS name, SUM(quantity) AS value FROM sale_items si JOIN sales s ON s.id=si.sale_id WHERE s.status='completed' GROUP BY product_id,product_name ORDER BY value DESC LIMIT ?",
      [limit]);
  Future<List<Map<String, dynamic>>> report(String type,
      {String? from, String? to}) async {
    final start = from ?? '2000-01-01';
    final end = to ?? '2999-12-31';
    return switch (type) {
      'sales' => db.rawQuery(
          "SELECT * FROM sales WHERE status='completed' AND date(created_at) BETWEEN date(?) AND date(?) ORDER BY created_at DESC",
          [start, end]),
      'inventory' =>
        db.rawQuery('SELECT * FROM products WHERE is_active=1 ORDER BY name'),
      'low_stock' => db.rawQuery(
          'SELECT * FROM products WHERE is_active=1 AND total_units<=reorder_level ORDER BY name'),
      'expiry' => db.rawQuery(
          "SELECT * FROM products WHERE is_active=1 AND expiry_date IS NOT NULL AND expiry_date!='' AND date(expiry_date) BETWEEN date('now') AND date(?) ORDER BY expiry_date",
          [end]),
      'debtors' => db.rawQuery(
          "SELECT * FROM debts WHERE status!='paid' ORDER BY customer_name"),
      'profits' => db.rawQuery(
          "SELECT s.invoice_number,s.created_at,s.final_total,(SELECT SUM(si.cost_price) FROM sale_items si WHERE si.sale_id=s.id) AS cost FROM sales s WHERE s.status='completed' AND date(s.created_at) BETWEEN date(?) AND date(?)",
          [start, end]),
      'purchases' => db.rawQuery(
          'SELECT * FROM purchases WHERE date(created_at) BETWEEN date(?) AND date(?) ORDER BY created_at DESC',
          [start, end]),
      'returns' => db.rawQuery(
          'SELECT * FROM returns WHERE date(created_at) BETWEEN date(?) AND date(?) ORDER BY created_at DESC',
          [start, end]),
      'movement' => db.rawQuery(
          'SELECT p.name,s.invoice_number,si.sale_unit,si.quantity,si.units_equivalent,s.created_at FROM sale_items si JOIN sales s ON s.id=si.sale_id JOIN products p ON p.id=si.product_id WHERE date(s.created_at) BETWEEN date(?) AND date(?) ORDER BY si.id DESC',
          [start, end]),
      'top' => topProducts(limit: 100),
      'cashiers' => db.rawQuery(
          "SELECT username,COUNT(*) AS invoices,SUM(final_total) AS total FROM sales WHERE status='completed' AND date(created_at) BETWEEN date(?) AND date(?) GROUP BY username",
          [start, end]),
      'shifts' => db.rawQuery('SELECT * FROM shifts ORDER BY id DESC'),
      _ => throw ArgumentError('تقرير غير معروف'),
    };
  }

  Future<Map<String, double>> zakat(
      {required double sales,
      required double goldPerGram,
      required double salesRate}) async {
    final inventory = await db.queryOne(
        'SELECT COALESCE(SUM(total_units*purchase_price),0) AS value FROM products WHERE is_active=1');
    final receivables = await db.queryOne(
        "SELECT COALESCE(SUM(amount-paid_amount),0) AS value FROM debts WHERE status!='paid'");
    final assets = number(inventory?['value']) + number(receivables?['value']);
    final nisab = 85 * goldPerGram;
    return {
      'sales_zakat': sales * salesRate / 100,
      'assets': assets,
      'nisab': nisab,
      'assets_zakat': assets >= nisab ? assets * 0.025 : 0
    };
  }
}
