// Settings → Column Labels, document texts: invoice title, text before the
// number and customer heading (kDocumentLabelDefaults) on the built-in PDFs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
// Comes with syncfusion_flutter_pdfviewer; only used here to read the PDF back.
// ignore: depend_on_referenced_packages
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import 'package:invoiso/common/common.dart';
import 'package:invoiso/models/company_info.dart';
import 'package:invoiso/models/customer.dart';
import 'package:invoiso/models/invoice.dart';
import 'package:invoiso/models/invoice_item.dart';
import 'package:invoiso/models/product.dart';
import 'package:invoiso/services/pdf/pdf_service.dart';
import 'package:invoiso/services/pdf/pdf_settings.dart';
import 'test_pdf_font_service.dart';

Invoice _invoice({String type = 'Invoice', String? title}) => Invoice(
      id: 'inv1',
      invoiceNumber: '1001',
      customer: Customer(
        id: 'c1',
        name: 'DUPONT',
        businessName: 'Dupont SARL',
        email: '',
        phone: '',
        address: '1 rue Exemple',
        gstin: '',
      ),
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
            quantity: 10),
      ],
      date: DateTime(2026, 12, 27),
      type: type,
      invoiceTitle: title,
      taxRate: 0.20,
      taxMode: TaxMode.global,
    );

PdfGenerationSettings _settings(
  InvoiceTemplate template,
  pw.ThemeData theme,
  Map<String, String> labels,
) {
  final pageSize = switch (template) {
    InvoiceTemplate.compact => PageSize.a6,
    InvoiceTemplate.thermal => PageSize.thermal80,
    _ => PageSize.a4,
  };
  return PdfGenerationSettings(
    company: CompanyInfo(
      name: 'ENTREPRISE EXEMPLE',
      address: '2 rue Exemple',
      phone: '0600000000',
      email: 'contact@example.com',
      website: '',
      gstin: '',
      country: 'Morocco',
    ),
    template: template,
    invoicePrefix: 'FAC-',
    showGst: false,
    showQuantity: true,
    showDiscount: false,
    showTypeTag: true,
    businessType: BusinessType.both,
    upiEntries: const [],
    showQrStr: 'false',
    showBankDetails: false,
    bankAccounts: const [],
    logoPosition: LogoPosition.right,
    logoSizePx: 80,
    logoBytes: null,
    thankYouNote: '',
    datePattern: 'dd/MM/yyyy',
    showFooterBranding: false,
    themeColor: null,
    showPreviousBalance: false,
    pageFormat: PDFService.pageSizeToFormat(pageSize),
    pageSize: pageSize,
    showTotalQuantity: false,
    pdfTheme: theme,
    showCgstSgst: false,
    showLeadingZeros: false,
    showTimeInPdf: false,
    showComputerGeneratedNote: false,
    columnLabels: labels,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late pw.ThemeData theme;
  setUpAll(() async => theme = await TestPdfFontService.loadTheme());

  // Printed text without spaces: PDF text extraction is not reliable on them.
  Future<String> printed(InvoiceTemplate template, Invoice invoice,
      {Map<String, String> labels = const {}, String? sample}) async {
    final bytes = await PDFService.generateInvoicePDFWithSettings(
            invoice, _settings(template, theme, labels))
        .save();
    // CI keeps these PDFs as an artifact, to look at them.
    final dir = Platform.environment['PDF_SAMPLE_DIR'];
    if (dir != null && sample != null) {
      File('$dir/$sample.pdf')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }
    final doc = sf.PdfDocument(inputBytes: bytes);
    final text = sf.PdfTextExtractor(doc).extractText();
    doc.dispose();
    return text.replaceAll(RegExp(r'\s+'), '');
  }

  // Templates that print a text before the number / a customer heading.
  const withNumber = {
    InvoiceTemplate.classic,
    InvoiceTemplate.modern,
    InvoiceTemplate.executive,
    InvoiceTemplate.compact,
    InvoiceTemplate.gridClassic,
  };
  const withCustomerHeading = {...withNumber, InvoiceTemplate.minimal};

  for (final template in InvoiceTemplate.values) {
    test('${template.name}: French texts by default', () async {
      final text = await printed(template, _invoice(), sample: template.name);
      expect(text, contains('FACTURE'));
      expect(text, isNot(contains('INVOICE')));
      expect(text, contains('FAC-1001'));
      if (withNumber.contains(template)) {
        expect(text, contains('Numéro:'));
        expect(text, isNot(contains('#:')));
      }
      if (withCustomerHeading.contains(template)) {
        expect(text, contains('Client:'));
        expect(text.toUpperCase(), isNot(contains('BILLTO')));
      }
    });

    test('${template.name}: texts from the settings', () async {
      final text = await printed(template, _invoice(),
          labels: {
            'docTitle': 'Note',
            'docNumber': 'Ref',
            'billTo': 'Acheteur',
          },
          sample: '${template.name}-personnalise');
      expect(text, contains('NOTE'));
      expect(text, isNot(contains('FACTURE')));
      if (withNumber.contains(template)) expect(text, contains('Ref'));
      if (withCustomerHeading.contains(template)) {
        expect(text, contains('Acheteur'));
      }
    });
  }

  test('only a plain invoice takes the renamed title', () {
    const labels = {'docTitle': 'Note'};
    expect(documentTitle(_invoice(), labels), 'NOTE');
    expect(documentTitle(_invoice(title: 'Tax Invoice'), labels), 'TAX INVOICE');
    expect(documentTitle(_invoice(type: 'Quotation'), labels), 'QUOTATION');
    expect(documentTitle(_invoice(title: ' '), const {}), 'FACTURE');
  });
}
