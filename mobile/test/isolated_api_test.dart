import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sterling_ro/core/network/api_client.dart';
import 'package:sterling_ro/core/storage/secure_storage_service.dart';
import 'package:sterling_ro/features/auth/data/auth_repository.dart';
import 'package:sterling_ro/features/customers/data/customers_repository.dart';
import 'package:sterling_ro/features/customers/models/customer_model.dart';
import 'package:sterling_ro/features/ro_units/data/ro_units_repository.dart';
import 'package:sterling_ro/features/ro_units/models/ro_unit_model.dart';
import 'package:sterling_ro/features/jobs/data/jobs_repository.dart';
import 'package:sterling_ro/features/jobs/models/job_model.dart';
import 'package:sterling_ro/features/billing/data/billing_repository.dart';
import 'package:sterling_ro/features/billing/models/invoice_model.dart';
import 'package:sterling_ro/features/billing/presentation/widgets/pdf_receipt_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'isolated API rotation, customer, machine, job, receipt and refund',
    () async {
      HttpOverrides.global = null;
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      final client = ApiClient();
      await client.ready;
      client.updateBaseUrl('http://127.0.0.1:35483/api/v1');
      final auth = AuthRepository(apiClient: client);
      final id = DateTime.now().microsecondsSinceEpoch;
      final token = await auth.register(
        name: 'Ravi',
        email: 'qa$id@example.org',
        password: 'Qa!${Random.secure().nextInt(1000000000)}zZ9',
        businessName: 'Water',
      );
      await StorageService.saveTokens(
        accessToken: 'expired',
        refreshToken: token.refreshToken,
      );
      final profiles = await Future.wait(
        List.generate(6, (_) => auth.getProfile()),
      );
      expect(
        profiles.every((p) => p.businessId == token.user.businessId),
        true,
      );
      final customers = CustomersRepository(apiClient: client);
      final c = CustomerModel(
        id: '',
        name: 'Ravi',
        phone: '9876543210',
        city: 'Surat',
        pincode: '395001',
      );
      final customer = await customers.createCustomer(c);
      expect((await customers.createCustomer(c)).duplicatePhoneWarning, true);
      expect((await customers.getCustomers(search: 'Ravi')).length, 2);
      final units = ROUnitsRepository(apiClient: client);
      final u = await units.createROUnit(
        ROUnitModel(
          id: '',
          customerId: customer.id,
          brand: 'Water',
          serialNumber: 'X1',
          address: 'Kitchen',
        ),
      );
      final edited = await units.updateROUnit(
        u.id,
        ROUnitModel(id: u.id, customerId: customer.id, brand: 'Spring'),
      );
      expect(edited.serialNumber, isNull);
      expect(edited.brand, 'Spring');
      final jobs = JobsRepository(apiClient: client);
      final scheduled = DateTime(2027, 3, 12, 10, 30);
      final j = await jobs.createJob(
        JobModel(
          id: '',
          customerId: customer.id,
          roUnitId: u.id,
          status: 'SCHEDULED',
          priority: 'MEDIUM',
          description: 'Filter change',
          scheduledAt: scheduled,
        ),
      );
      expect(j.description, 'Filter change');
      expect(j.scheduledAt, scheduled);
      final billing = BillingRepository(apiClient: client);
      final bill = await billing.createInvoice(
        customerId: customer.id,
        taxPaise: 500,
        items: [
          InvoiceItemModel(
            description: 'Filter',
            quantity: 2,
            unitRatePaise: '10000',
            totalPaise: '20000',
          ),
        ],
      );
      await Future.wait(
        List.generate(
          2,
          (_) => billing.recordPayment(
            bill.id,
            amountPaise: 20500,
            paymentMethod: 'UPI',
          ),
        ),
      );
      final paid = await billing.getInvoiceById(bill.id);
      expect(paid.balancePaise, 0);
      await billing.recordPayment(
        bill.id,
        amountPaise: -5500,
        paymentMethod: 'UPI',
        referencePaymentId: paid.payments.single.id,
      );
      final receipt = await billing.getInvoiceById(bill.id);
      expect(receipt.subtotalPaise, 20000);
      expect(receipt.balancePaise, 5500);
      expect(receipt.payments.length, 2);
      File('build/verified.pdf').writeAsBytesSync(
        await PdfReceiptGenerator.generate(
          invoice: receipt,
          businessName: token.user.businessName,
        ),
      );
      final first = client.get('/reports/summary');
      final repeat = client.get('/reports/summary');
      expect(identical(first, repeat), isTrue);
      await first;
      final later = client.get('/reports/summary');
      expect(identical(first, later), isFalse);
      await later;
      await customers.archiveCustomer(customer.id);
      expect((await customers.getCustomerById(customer.id)).isArchived, isTrue);
      expect(
        (await customers.getCustomers(isArchived: true)).map((item) => item.id),
        contains(customer.id),
      );
      await customers.restoreCustomer(customer.id);
      expect(
        (await customers.getCustomerById(customer.id)).isArchived,
        isFalse,
      );
      expect((await billing.getInvoiceById(bill.id)).balancePaise, 5500);
      await auth.logout();
      expect(await StorageService.getAccessToken(), isNull);
    },
    skip: !const bool.fromEnvironment('ISOLATED_QA'),
  );
}
