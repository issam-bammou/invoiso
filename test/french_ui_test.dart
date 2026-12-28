// With the app in French, the main screens show no English text that the app
// knows how to translate (language file or lib/l10n/french_texts.dart).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:invoiso/common/common.dart';
import 'package:invoiso/database/database_helper.dart';
import 'package:invoiso/database/invoice_service.dart';
import 'package:invoiso/l10n/app_localizations.dart';
import 'package:invoiso/l10n/french_texts.dart';
import 'package:invoiso/models/additional_cost.dart';
import 'package:invoiso/models/customer.dart';
import 'package:invoiso/models/invoice.dart';
import 'package:invoiso/models/invoice_item.dart';
import 'package:invoiso/models/product.dart';
import 'package:invoiso/models/user.dart';
import 'package:invoiso/providers/sqlite_repository_overrides.dart';
import 'package:invoiso/repositories/sqlite/sqlite_company_info_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_company_registry_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_installation_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_invoice_attachment_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_invoice_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_payment_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_return_repository.dart';
import 'package:invoiso/repositories/sqlite/sqlite_settings_repository.dart';
import 'package:invoiso/screens/auth/change_password_screen.dart';
import 'package:invoiso/screens/auth/login_screen.dart';
import 'package:invoiso/screens/create_invoice_screen_v2.dart';
import 'package:invoiso/screens/customer_management_screen_v2.dart';
import 'package:invoiso/screens/dashboard_screen.dart';
import 'package:invoiso/screens/help/help_search_screen.dart';
import 'package:invoiso/screens/invoice_management_screen_v2.dart';
import 'package:invoiso/screens/product_management_screen_v2.dart';
import 'package:invoiso/screens/purchase_bill_management_screen.dart';
import 'package:invoiso/screens/reports_screen.dart';
import 'package:invoiso/screens/settings/accessibility_screen.dart';
import 'package:invoiso/screens/settings/app_info_screen.dart';
import 'package:invoiso/screens/settings/backup_management_screen.dart';
import 'package:invoiso/screens/settings/column_labels_settings_screen.dart';
import 'package:invoiso/screens/settings/company_info_screen.dart';
import 'package:invoiso/screens/settings/invoice_settings_screen_v2.dart';
import 'package:invoiso/screens/settings/pdf_settings_screen_v2.dart';
import 'package:invoiso/screens/settings/user_management_screen_v2.dart';
import 'package:invoiso/screens/supplier_management_screen.dart';
import 'package:invoiso/services/backend_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late Set<String> english;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tmp = Directory.systemTemp.createTempSync('invoiso_french_ui_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => tmp.path);
    await DatabaseHelper().switchToFile('french_ui_test.db');
    BackendServices.configure(
      settings: SqliteSettingsRepository(),
      companyInfo: SqliteCompanyInfoRepository(),
      invoices: SqliteInvoiceRepository(),
      payments: SqlitePaymentRepository(),
      installation: SqliteInstallationRepository(),
      attachments: SqliteInvoiceAttachmentRepository(),
      returns: SqliteReturnRepository(),
      companyRegistry: SqliteCompanyRegistryRepository(),
    );
    await initializeDateFormatting('fr');
    SharedPreferences.setMockInitialValues({});
    // The default test font draws every letter as a wide square: with a real
    // one, a layout overflow below is a French text that does not fit.
    final font = FontLoader('Roboto')
      ..addFont(File('assets/fonts/Inter-Regular.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)));
    await font.load();

    Map<String, dynamic> arb(String lang) =>
        jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync());
    final en = arb('en'), fr = arb('fr');
    // "Total:" and "Total :" are the same word: compare without punctuation.
    String word(String s) => s.replaceAll(RegExp(r'[\s:.*]+'), '');
    final french = {
      for (final s in [...frenchTexts.values, ...fr.values.whereType<String>()])
        word(s),
    };
    english = {
      ...frenchTexts.keys,
      for (final e in en.entries)
        if (!e.key.startsWith('@')) e.value as String,
    }.where((s) => !french.contains(word(s))).toSet();
  });

  setUp(() => Intl.defaultLocale = 'fr');
  tearDown(() => Intl.defaultLocale = null);
  tearDownAll(() async {
    await DatabaseHelper().close();
    tmp.deleteSync(recursive: true);
  });

  Invoice doc(String type) => Invoice(
        id: 'doc-$type',
        invoiceNumber: '00001001',
        customer: Customer(
            id: 'c1',
            name: 'Dupont',
            email: '',
            phone: '',
            address: '',
            gstin: ''),
        items: [
          InvoiceItem(
              product: Product(
                  id: 'p1',
                  name: 'Corniche',
                  description: '',
                  price: 120,
                  stock: 10,
                  hsncode: '',
                  tax_rate: 20),
              quantity: 2,
              unitPrice: 110,
              discount: 5),
        ],
        additionalCosts: const [AdditionalCost(label: 'Transport', amount: 50)],
        date: DateTime(2026, 12, 27),
        type: type,
      );

  /// Every text on screen: labels, hints, tooltips.
  Set<String> shown(WidgetTester tester) {
    final out = <String>{};
    for (final w in tester.allWidgets) {
      if (w is Text) out.add(w.data ?? w.textSpan!.toPlainText());
      if (w is Tooltip && w.message != null) out.add(w.message!);
      if (w is InputDecorator) {
        final d = w.decoration;
        out.addAll([d.labelText, d.hintText, d.helperText].whereType<String>());
      }
    }
    return out;
  }

  Future<Set<String>> pump(WidgetTester tester, String name, Widget screen,
      {Size size = const Size(1500, 1000)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: sqliteRepositoryOverrides,
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: screen),
      ),
    ));
    for (var i = 0; i < 40; i++) {
      await tester
          .runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    final texts = shown(tester);
    final dir = Platform.environment['PDF_SAMPLE_DIR'];
    if (dir != null) {
      File('$dir/ecran-$name.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync(texts.join('\n'));
    }
    expect(texts.intersection(english), isEmpty);
    return texts;
  }

  final admin =
      User(id: 'u1', username: 'admin', password: '', userType: 'admin');

  for (final (type, title) in [
    ('Invoice', 'Gestion des factures'),
    ('Quotation', 'Gestion des devis'),
    ('Receipt', 'Gestion des reçus'),
  ]) {
    testWidgets('$type list', (tester) async {
      await tester.runAsync(() => InvoiceService.insertInvoice(doc(type)));
      final texts = await pump(
          tester,
          'liste-$type',
          InvoiceManagementScreenV2(
            filterType: type,
            onEditInvoice: (_) {},
            onCloneInvoice: (_, __) {},
            onConvertToInvoice: (_) {},
            user: admin,
          ));
      expect(texts, containsAll([title, 'Client']));
    });
  }

  testWidgets('new invoice', (tester) async {
    final texts = await pump(tester, 'nouvelle-facture', CreateInvoiceScreenV2(user: admin));
    expect(texts, containsAll(['INFORMATIONS CLIENT', 'ARTICLES']));
    expect(texts, contains(startsWith('Facture n° ')));
    expect(texts, contains(startsWith('Créer la facture')));
  });

  for (final type in ['Invoice', 'Quotation', 'Delivery Note']) {
    testWidgets('$type form with an item', (tester) async {
      await pump(tester, 'formulaire-$type',
          CreateInvoiceScreenV2(cloneFrom: doc(type), user: admin));
    });
  }

  testWidgets('the ICE is a company setting', (tester) async {
    final texts = await pump(tester, 'entreprise-ice', const CompanyInfoScreen(),
        size: const Size(1500, 1800));
    expect(texts, contains('ICE'));
    final field =
        find.ancestor(of: find.text('ICE'), matching: find.byType(TextField));
    await tester.enterText(field, '00-1234');
    await tester.pump();
    expect(find.text('Un ICE comporte 15 chiffres (6 saisis)'), findsOneWidget);
    await tester.enterText(field, '001234567000089');
    await tester.pump();
    expect(find.textContaining('Un ICE comporte'), findsNothing);

    await tester.tap(find.text('Enregistrer'));
    for (var i = 0; i < 20; i++) {
      await tester
          .runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    final saved = await tester.runAsync(
        () => BackendServices.settings.getSetting(SettingKey.companyIce));
    expect(saved, '001234567000089');
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  for (final (name, screen) in <(String, Widget)>[
    ('tableau-de-bord', DashboardScreen(admin)),
    ('clients', CustomerManagementScreenV2(user: admin)),
    ('produits', ProductManagementScreenV2(user: admin)),
    ('achats', PurchaseBillManagementScreen(user: admin)),
    ('fournisseurs', SupplierManagementScreen(user: admin)),
    ('rapports', const ReportsScreen()),
    ('parametres-facture', const InvoiceSettingsScreenV2()),
    ('parametres-pdf', const PdfSettingsScreenV2()),
    ('entreprise', const CompanyInfoScreen()),
    ('utilisateurs', UserManagementScreenV2(currentUser: admin)),
    ('sauvegarde', const BackupManagementScreen()),
    ('accessibilite', const AccessibilityScreen()),
    ('noms-des-colonnes', const ColumnLabelsSettingsScreen()),
    ('mot-de-passe', ChangePasswordScreen(user: admin)),
    ('connexion', const LoginScreen()),
    ('aide', const HelpSearchScreen()),
    (
      'a-propos',
      AppInfoScreen(
          updateInfo: null,
          isCheckingUpdate: false,
          updateCheckFailed: false,
          onCheckForUpdates: () {})
    ),
  ]) {
    testWidgets('$name screen', (tester) async {
      await pump(tester, name, screen, size: const Size(1500, 1800));
    });
  }
}
