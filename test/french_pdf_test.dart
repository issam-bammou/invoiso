// With the app in French, no built-in PDF template prints an English text that
// lib/l10n/french_texts.dart translates.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
// Comes with syncfusion_flutter_pdfviewer; only used here to read the PDF back.
// ignore: depend_on_referenced_packages
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import 'package:invoiso/common/common.dart';
import 'package:invoiso/l10n/french_texts.dart';
import 'package:invoiso/models/additional_cost.dart';
import 'package:invoiso/models/company_info.dart';
import 'package:invoiso/models/customer.dart';
import 'package:invoiso/models/customer_field_settings.dart';
import 'package:invoiso/models/invoice.dart';
import 'package:invoiso/models/invoice_item.dart';
import 'package:invoiso/models/invoice_payment.dart';
import 'package:invoiso/models/product.dart';
import 'package:invoiso/services/pdf/pdf_service.dart';
import 'package:invoiso/services/pdf/pdf_settings.dart';
import 'package:invoiso/services/pdf/pdf_widgets.dart';
import 'test_pdf_font_service.dart';

String _squeeze(String s) => s.replaceAll(RegExp(r'\s+'), '');

/// English texts of the French list that [printed] still shows.
List<String> englishIn(String printed) {
  final text = _squeeze(printed);
  final french = frenchTexts.values.map(_squeeze).toSet();
  return [
    for (final e in frenchTexts.entries)
      if (e.key != e.value && !french.any((f) => f.contains(_squeeze(e.key))))
        for (final part in e.key.split(RegExp(r'\{\d+\}')).map(_squeeze))
          if (part.replaceAll(RegExp('[^A-Za-z]'), '').length >= 5 &&
              text.contains(part))
            e.key,
  ];
}

Invoice _invoice(String type, {int lines = 2}) => Invoice(
      id: 'inv1',
      invoiceNumber: '1001',
      customer: Customer(
        id: 'c1',
        name: 'DUPONT',
        businessName: 'Dupont SARL',
        email: 'dupont@exemple.ma',
        phone: '0611111111',
        address: '1 rue Exemple',
        gstin: '001234567',
        shippingSameAsBilling: false,
        shippingName: 'Chantier Dupont',
        shippingPhone: '0622222222',
        shippingAddress: '5 avenue Exemple',
        dob: '1990-06-15',
        gender: 'female',
      ),
      items: [
        for (final (name, type, price, discount) in [
          ('Corniche', 'product', 120.0, 10.0),
          ('Pose', 'service', 300.0, 0.0),
          for (var i = 2; i < lines; i++) ('Plaque $i', 'product', 80.0, 0.0),
        ])
          InvoiceItem(
            product: Product(
                id: name,
                name: name,
                description: '',
                price: price,
                stock: 10,
                hsncode: '6809',
                tax_rate: 20,
                type: type),
            quantity: 10,
            discount: discount,
            metadata: ProductMetadata(productId: name)
              ..batchNumber = 'L-1'
              ..expiryDate = '2027-12-31',
          ),
      ],
      date: DateTime(2026, 12, 27, 10, 30),
      dueDate: DateTime(2027, 1, 27),
      type: type,
      taxMode: TaxMode.perItem,
      currencyCode: 'MAD',
      currencySymbol: 'DH',
      invoiceDiscountValue: 2,
      additionalCosts: const [AdditionalCost(label: '', amount: 50)],
      notes: 'Merci de votre confiance.',
      returnReason: type == 'Credit Note' ? 'Goods returned' : null,
      originalInvoiceNumber: type == 'Credit Note' ? '900' : null,
      originalInvoiceDate: DateTime(2026, 11, 3),
      creditSettlement: type == 'Credit Note' ? CreditSettlement.refund : null,
      payments: [
        if (type == 'Invoice')
          InvoicePayment(
              id: 'p1',
              invoiceId: 'inv1',
              invoiceNumber: '1001',
              receiptNumber: 'R-1',
              amountPaid: 500,
              taxAmountPaid: 0,
              previouslyPaid: 0,
              balanceAfter: 0,
              datePaid: DateTime(2026, 12, 27)),
      ],
    );

PdfGenerationSettings _settings(
    InvoiceTemplate template, PageSize pageSize, pw.ThemeData theme,
    {bool challan = false,
    String company = 'ENTREPRISE EXEMPLE',
    String? ice,
    bool branding = true}) {
  return PdfGenerationSettings(
    company: CompanyInfo(
      name: company,
      address: '2 rue Exemple',
      phone: '0600000000',
      email: 'contact@exemple.ma',
      website: 'www.exemple.ma',
      gstin: '009876543',
      country: 'Morocco',
    ),
    template: template,
    invoicePrefix: 'FAC-',
    showGst: true,
    showQuantity: true,
    showDiscount: true,
    showTypeTag: true,
    businessType: BusinessType.both,
    upiEntries: const [],
    showQrStr: 'false',
    showBankDetails: true,
    bankAccounts: const [
      BankAccount(
          label: 'Compte principal',
          bankName: 'Banque Exemple',
          accountNumber: '123456789',
          ifscCode: '',
          isDefault: true),
    ],
    logoPosition: LogoPosition.right,
    logoSizePx: 80,
    logoBytes: null,
    thankYouNote: '',
    datePattern: 'dd MMM yyyy',
    showFooterBranding: branding,
    companyRegistrations: CompanyRegistration.printed(ice, const []),
    themeColor: null,
    showPreviousBalance: true,
    pageFormat: PDFService.pageSizeToFormat(pageSize),
    pageSize: pageSize,
    showTotalQuantity: true,
    pdfTheme: theme,
    showCgstSgst: false,
    showRoundOff: true,
    showLeadingZeros: false,
    deliveryNoteSimpleChallan: challan,
    metadataColumns: const {'batchNumber': true, 'expiryDate': true},
    customerFields: const CustomerFieldSettings(
        age: true, dob: true, gender: true, shipping: true),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late pw.ThemeData theme;
  setUpAll(() async {
    theme = await TestPdfFontService.loadTheme();
    await initializeDateFormatting('fr');
    Intl.defaultLocale = 'fr';
  });
  tearDownAll(() => Intl.defaultLocale = null);

  Future<String> printed(Invoice invoice, PdfGenerationSettings settings,
      String sample) async {
    final bytes = await PDFService.generateInvoicePDFWithSettings(
            invoice, settings,
            previousBalanceDue: 150)
        .save();
    // CI keeps these PDFs as an artifact, to look at them.
    final dir = Platform.environment['PDF_SAMPLE_DIR'];
    if (dir != null) {
      File('$dir/fr-$sample.pdf')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }
    final doc = sf.PdfDocument(inputBytes: bytes);
    final text = sf.PdfTextExtractor(doc).extractText();
    doc.dispose();
    return text;
  }

  for (final (template, pageSize) in const [
    (InvoiceTemplate.classic, PageSize.a4),
    (InvoiceTemplate.modern, PageSize.a4),
    (InvoiceTemplate.minimal, PageSize.a4),
    (InvoiceTemplate.executive, PageSize.a4),
    (InvoiceTemplate.gridClassic, PageSize.a4),
    (InvoiceTemplate.compact, PageSize.a6),
    (InvoiceTemplate.thermal, PageSize.thermal80),
    (InvoiceTemplate.thermal, PageSize.thermal58),
  ]) {
    for (final type in ['Invoice', 'Quotation', 'Credit Note']) {
      final name = '${template.name}-${pageSize.name}-$type';
      test('$name: no English left', () async {
        final text = await printed(
            _invoice(type), _settings(template, pageSize, theme), name);
        expect(_squeeze(text), contains(frenchTexts[type]!.toUpperCase()));
        expect(englishIn(text), isEmpty);
      });
    }
  }

  test('simple delivery note: no English left', () async {
    final text = await printed(
        _invoice('Delivery Note'),
        _settings(InvoiceTemplate.classic, PageSize.a4, theme, challan: true),
        'bon-de-livraison');
    expect(_squeeze(text), contains('BONDELIVRAISON'));
    expect(englishIn(text), isEmpty);
  });

  // Rule, then "company · ICE number" centred, on every page.
  group('company footer', () {
    const ice = '001234567000089';
    const line = 'ENTREPRISE EXEMPLE · ICE $ice';

    /// Pages of the PDF, as squeezed text.
    Future<List<String>> pages(Invoice invoice, PdfGenerationSettings settings,
        String sample) async {
      final bytes =
          await PDFService.generateInvoicePDFWithSettings(invoice, settings)
              .save();
      final dir = Platform.environment['PDF_SAMPLE_DIR'];
      if (dir != null) {
        File('$dir/pied-$sample.pdf')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);
      }
      final doc = sf.PdfDocument(inputBytes: bytes);
      final out = [
        for (var i = 0; i < doc.pages.count; i++)
          _squeeze(sf.PdfTextExtractor(doc).extractText(startPageIndex: i)),
      ];
      doc.dispose();
      return out;
    }

    for (final (template, pageSize) in const [
      (InvoiceTemplate.classic, PageSize.a4),
      (InvoiceTemplate.modern, PageSize.a4),
      (InvoiceTemplate.minimal, PageSize.a4),
      (InvoiceTemplate.executive, PageSize.a4),
      (InvoiceTemplate.gridClassic, PageSize.a4),
      (InvoiceTemplate.gridClassic, PageSize.a5),
      (InvoiceTemplate.compact, PageSize.a6),
    ]) {
      final name = '${template.name}-${pageSize.name}';
      for (final type in ['Invoice', 'Quotation']) {
        test('$name $type', () async {
          final long = await pages(
              _invoice(type, lines: 70),
              _settings(template, pageSize, theme, ice: ice, branding: false),
              '$name-$type-long');
          expect(long.length, greaterThan(1));
          for (final page in long) {
            expect(page, contains(_squeeze(line)));
          }
          expect(long.join(), isNot(contains('Invoiso')));
        });
      }

      test('$name: the footer adds no page', () async {
        Future<int> count(String? ice, String company) async => (await pages(
                _invoice('Invoice'),
                _settings(template, pageSize, theme,
                    ice: ice, company: company, branding: false),
                '$name-court-${ice == null ? 'sans' : 'avec'}'))
            .length;
        expect(await count(ice, 'ENTREPRISE EXEMPLE'), await count(null, ''));
      });
    }

    test('delivery note', () async {
      final note = await pages(
          _invoice('Delivery Note'),
          _settings(InvoiceTemplate.classic, PageSize.a4, theme,
              challan: true, ice: ice, branding: false),
          'bon-de-livraison');
      expect(note.first, contains(_squeeze(line)));
    });

    test('without an ICE: the company name alone', () {
      final settings =
          _settings(InvoiceTemplate.classic, PageSize.a4, theme, ice: ' ');
      expect(companyFooterText(settings.company, settings.companyRegistrations),
          'ENTREPRISE EXEMPLE');
      expect(companyFooterText(null, const []), '');
    });
  });

  test('month names follow the language', () {
    expect(formatPdfDate(DateTime(2026, 2, 3), 'dd MMM yyyy'), '03 févr. 2026');
  });
}
