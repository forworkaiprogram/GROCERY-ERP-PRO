import 'package:flutter/material.dart';
import '../core/rbac.dart';
import '../models/cart_item.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/backup_service.dart';
import '../services/contact_service.dart';
import '../services/database_service.dart';
import '../services/debt_service.dart';
import '../services/export_service.dart';
import '../services/license_service.dart';
import '../services/pos_service.dart';
import '../services/print_service.dart';
import '../services/product_service.dart';
import '../services/purchase_service.dart';
import '../services/report_service.dart';
import '../services/return_service.dart';
import '../services/settings_service.dart';
import '../services/shift_service.dart';
import '../services/stocktake_service.dart';
import '../services/whatsapp_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider(this.db) {
    auth = AuthService(db);
    license = LicenseService(db);
    products = ProductService(db);
    contacts = ContactService(db);
    pos = PosService(db, products);
    purchases = PurchaseService(db, products);
    debts = DebtService(db);
    returns = ReturnService(db, products);
    reports = ReportService(db);
    exports = ExportService();
    backup = BackupService(db);
    printing = PrintService();
    whatsapp = WhatsappService();
    settings = SettingsService(db);
    shifts = ShiftService(db);
    stocktake = StocktakeService(db, products);
  }
  final DatabaseService db;
  late final AuthService auth;
  late final LicenseService license;
  late final ProductService products;
  late final ContactService contacts;
  late final PosService pos;
  late final PurchaseService purchases;
  late final DebtService debts;
  late final ReturnService returns;
  late final ReportService reports;
  late final ExportService exports;
  late final BackupService backup;
  late final PrintService printing;
  late final WhatsappService whatsapp;
  late final SettingsService settings;
  late final ShiftService shifts;
  late final StocktakeService stocktake;
  AppUser? currentUser;
  final List<CartItem> cart = [];
  ThemeMode themeMode = ThemeMode.light;
  Map<String, String> shop = const {};
  bool initialized = false;
  Future<void> initialize() async {
    await db.database;
    shop = await settings.shop();
    final mode = await settings.all();
    themeMode = mode['theme_mode'] == 'dark' ? ThemeMode.dark : ThemeMode.light;
    initialized = true;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    final user = await auth.login(username, password);
    if (user == null) return false;
    currentUser = user;
    await license.startTrialIfNeeded(user.username);
    notifyListeners();
    return true;
  }

  void logout() {
    currentUser = null;
    cart.clear();
    notifyListeners();
  }

  bool can(String permission) => Rbac.can(currentUser?.role, permission);
  void refreshLicense() => notifyListeners();
  void addToCart(CartItem item) {
    final index =
        cart.indexWhere((element) => element.mergeKey == item.mergeKey);
    if (index >= 0)
      cart[index] =
          cart[index].copyWith(quantity: cart[index].quantity + item.quantity);
    else
      cart.add(item);
    notifyListeners();
  }

  void updateCartItem(int index, {double? quantity, double? price}) {
    if (index >= 0 && index < cart.length) {
      cart[index] = cart[index].copyWith(quantity: quantity, unitPrice: price);
      notifyListeners();
    }
  }

  void removeCartItem(int index) {
    if (index >= 0 && index < cart.length) {
      cart.removeAt(index);
      notifyListeners();
    }
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  double get cartTotal =>
      cart.fold<double>(0, (sum, item) => sum + item.totalPrice);
  Future<void> changeTheme(ThemeMode mode) async {
    themeMode = mode;
    await settings.set('theme_mode', mode == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> reloadShop() async {
    shop = await settings.shop();
    notifyListeners();
  }
}
