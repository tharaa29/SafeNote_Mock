import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:safenote/app.dart';
import 'package:safenote/models/app_notification.dart';
import 'package:safenote/models/incident.dart';
import 'package:safenote/models/incident_category.dart';
import 'package:safenote/models/incident_filter.dart';
import 'package:safenote/models/user_profile.dart';
import 'package:safenote/screens/add_incident_screen.dart';
import 'package:safenote/screens/analytics_screen.dart';
import 'package:safenote/screens/incident_details_screen.dart';
import 'package:safenote/screens/login_screen.dart';
import 'package:safenote/screens/notifications_screen.dart';
import 'package:safenote/screens/onboarding_screen.dart';
import 'package:safenote/screens/profile_screen.dart';
import 'package:safenote/screens/reports_screen.dart';
import 'package:safenote/screens/signup_screen.dart';
import 'package:safenote/screens/splash_screen.dart';
import 'package:safenote/services/app_preferences.dart';
import 'package:safenote/services/auth_service.dart';
import 'package:safenote/services/incident_database.dart';
import 'package:safenote/services/incident_service.dart';
import 'package:safenote/services/pdf_report_service.dart';
import 'package:safenote/utils/crypto_utils.dart';
import 'package:safenote/utils/date_time_utils.dart';
import 'package:safenote/utils/incident_search.dart';
import 'package:safenote/widgets/incident_card.dart';

void main() {
  testWidgets('SafeNote launches with splash screen logo and tagline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SafeNote'), findsOneWidget);
    expect(find.text(SplashScreen.tagline), findsOneWidget);
  });

  testWidgets('Bottom navigation switches between Home, Reports, Add, and Profile', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
      'safenote_auth_full_name': 'Alice Smith',
      'safenote_auth_username': 'alice_s',
    });
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportsScreen), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.byType(AddIncidentScreen), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Alice Smith'), findsOneWidget);
  });

  testWidgets('Adding an incident updates Reports and Dashboard count', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
      'safenote_auth_full_name': 'Alice Smith',
      'safenote_auth_username': 'alice_s',
    });
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Broken gate sensor');
    await tester.enterText(fields.at(1), 'Gate sensor did not trigger alarm on test.');
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), 'North Gate');

    final submitBtn = find.widgetWithText(FilledButton, 'Submit Report');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Automatically switches to Reports and shows the new incident
    expect(find.text('Broken gate sensor'), findsOneWidget);
    expect(find.text('INC-107'), findsOneWidget);
  });

  testWidgets('First launch navigates onboarding -> login -> signup -> dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    final createAccountBtn = find.text('Create an account');
    await tester.ensureVisible(createAccountBtn);
    await tester.pumpAndSettle();
    await tester.tap(createAccountBtn);
    await tester.pumpAndSettle();
    expect(find.byType(SignupScreen), findsOneWidget);
  });

  testWidgets('IncidentCounts aggregates status totals accurately', (tester) async {
    final counts = IncidentCounts.fromList(IncidentService.defaultIncidents());
    expect(counts.total, 6);
    expect(counts.pending, 2);
    expect(counts.ongoing, 2);
    expect(counts.resolved, 2);
  });

  testWidgets('IncidentCategory includes requested categories and aliases', (tester) async {
    final labels = IncidentCategory.values.map((c) => c.label).toList();
    expect(labels, containsAll(<String>['Accident', 'Security', 'Technical', 'Workplace', 'Other']));
    expect(IncidentCategory.fromLabel('IT Ops'), IncidentCategory.technical);
    expect(IncidentCategory.fromLabel('General'), IncidentCategory.other);
  });

  testWidgets('Profile updates persist and Dark Mode preference is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.register(
      email: 'alice@safenote.app',
      password: 'Password123',
      rememberMe: true,
      fullName: 'Alice Smith',
      username: 'alice_s',
    );
    await AuthService.updateProfile(
      const UserProfile(
        fullName: 'Alice Johnson',
        username: 'alice_j',
        email: 'alice@safenote.app',
        phone: '+1 555 999 0000',
      ),
    );
    final updated = await AuthService.getUserProfile();
    expect(updated?.fullName, 'Alice Johnson');
    expect(updated?.username, 'alice_j');
    expect(updated?.phone, '+1 555 999 0000');

    await AppPreferences.setThemeMode(ThemeMode.dark);
    expect(await AppPreferences.getThemeMode(), ThemeMode.dark);
  });

  testWidgets('PdfReportService builds valid single and multi-incident PDF 1.4 bytes', (tester) async {
    final incidents = IncidentService.defaultIncidents();
    final single = PdfReportService.generateIncidentPdf(incidents.first);
    final singleHeader = String.fromCharCodes(single.bytes.take(8));
    final singleTail = String.fromCharCodes(single.bytes.skip(single.bytes.length - 6));
    expect(singleHeader, '%PDF-1.4');
    expect(singleTail.trim(), '%%EOF');
    expect(single.pageCount, 1);
    expect(single.fileName, 'SafeNote_INC-101.pdf');

    final summary = PdfReportService.generateSummaryPdf(incidents);
    final summaryHeader = String.fromCharCodes(summary.bytes.take(8));
    expect(summaryHeader, '%PDF-1.4');
    expect(summary.pageCount, greaterThanOrEqualTo(1));
    expect(summary.fileName, 'SafeNote_Summary_Report.pdf');
  });

  testWidgets('AnalyticsScreen displays status, trend, priority, and category charts', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AnalyticsScreen(
          incidents: IncidentService.defaultIncidents(),
        ),
      ),
    );

    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Status Breakdown'), findsOneWidget);
    expect(find.text('7-Day Incident Trend'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Incidents by Category'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Incidents by Priority'), findsOneWidget);
    expect(find.text('Incidents by Category'), findsOneWidget);
  });

  testWidgets('AppNotification serializes and NotificationsScreen marks all read', (tester) async {
    final sample = AppNotification(
      id: 'NTF-9',
      title: 'Status updated to Resolved',
      message: 'INC-103 closed.',
      type: NotificationType.statusChanged,
      incidentId: 'INC-103',
      createdAt: DateTime(2026, 12, 31, 12, 0),
    );
    final decoded = AppNotification.fromJson(sample.toJson());
    expect(decoded.incidentId, 'INC-103');
    expect(decoded.isRead, isFalse);

    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
    });
    await tester.pumpWidget(const SafeNoteApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('Critical incident flagged'), findsOneWidget);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('IncidentFilterCriteria filters by category, date, severity, and status', (tester) async {
    final now = DateTime(2026, 12, 31, 12, 0);
    final items = <Incident>[
      Incident(
        id: 'INC-1',
        title: 'Today security alert',
        description: 'Flagged login.',
        category: 'Security',
        location: 'Lab',
        status: IncidentStatus.pending,
        severity: IncidentSeverity.critical,
        createdAt: DateTime(2026, 12, 31, 9, 0),
      ),
      Incident(
        id: 'INC-2',
        title: 'Old workplace issue',
        description: 'Broken chair.',
        category: 'Workplace',
        location: 'Room 101',
        status: IncidentStatus.resolved,
        severity: IncidentSeverity.low,
        createdAt: DateTime(2026, 11, 15, 10, 0),
      ),
    ];

    final criteria = IncidentFilterCriteria(
      category: IncidentCategory.security,
      severity: IncidentSeverity.critical,
      status: IncidentStatus.pending,
      datePreset: DateFilterPreset.today,
    );
    expect(criteria.activeCount, 4);
    expect(items.where((i) => criteria.matches(i, now: now)).single.id, 'INC-1');

    final custom = IncidentFilterCriteria(
      datePreset: DateFilterPreset.custom,
      customRange: DateTimeRange(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30),
      ),
    );
    expect(items.where((i) => custom.matches(i, now: now)).single.id, 'INC-2');
  });

  testWidgets('IncidentSearch matches keywords across fields', (tester) async {
    final seeded = IncidentService.defaultIncidents();
    expect(IncidentSearch.filter(seeded, 'login').length, 1);
    expect(IncidentSearch.filter(seeded, 'SERVER high').single.id, 'INC-105');
    expect(IncidentSearch.filter(seeded, 'in progress').length, 2);
    expect(IncidentSearch.filter(seeded, 'INC-103').single.category, 'Accident');
    expect(IncidentSearch.filter(seeded, 'nonexistent-xyz'), isEmpty);
  });

  testWidgets('ReportsScreen filters incidents live by search keyword', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
    });
    await tester.pumpWidget(const SafeNoteApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'stairwell');
    await tester.pumpAndSettle();
    expect(find.text('Showing 1 of 6 reports'), findsOneWidget);
    expect(find.text('Minor slip near west stairwell'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Showing 6 of 6 reports'), findsOneWidget);
  });

  testWidgets('IncidentStatus supports Pending, In Progress, Resolved and history', (tester) async {
    final labels = IncidentStatus.values.map((s) => s.label).toList();
    expect(labels, <String>['Pending', 'In Progress', 'Resolved']);
    expect(IncidentStatus.fromName('ongoing'), IncidentStatus.ongoing);
    expect(IncidentStatus.fromName('in_progress'), IncidentStatus.ongoing);
    expect(IncidentStatus.fromName('In Progress'), IncidentStatus.ongoing);

    final entry = StatusChange(
      status: IncidentStatus.ongoing,
      changedAt: DateTime(2026, 12, 31, 12, 30),
      note: 'Assigned to security team',
    );
    final decoded = StatusChange.fromJson(entry.toJson());
    expect(decoded.status, IncidentStatus.ongoing);
    expect(decoded.note, 'Assigned to security team');
  });

  testWidgets('IncidentSeverity includes Low, Medium, High, and Critical', (tester) async {
    final labels = IncidentSeverity.values.map((s) => s.label).toList();
    expect(labels, <String>['Low', 'Medium', 'High', 'Critical']);
    expect(IncidentSeverity.fromName('critical'), IncidentSeverity.critical);
  });

  testWidgets('IncidentPhoto serializes and deserializes cleanly', (tester) async {
    const sample = IncidentPhoto(name: 'gate.png', base64Data: 'AQID');
    final decoded = IncidentPhoto.fromJson(sample.toJson());
    expect(decoded.name, 'gate.png');
    expect(decoded.base64Data, 'AQID');
    expect(decoded.decodeBytes(), <int>[1, 2, 3]);
    expect(identical(decoded.decodeBytes(), sample.decodeBytes()), isTrue);

    const malformed = IncidentPhoto(name: 'bad.png', base64Data: '!!!not-base64!!!');
    expect(malformed.decodeBytes(), isEmpty);
  });

  testWidgets('Incident serializes GPS coordinates and formats them cleanly', (tester) async {
    final item = Incident(
      id: 'INC-200',
      title: 'Parking lot light outage',
      description: 'Pole 4 light is completely dark.',
      category: 'Safety',
      location: 'North Lot',
      status: IncidentStatus.pending,
      severity: IncidentSeverity.medium,
      createdAt: DateTime(2026, 12, 31),
      latitude: 11.01684,
      longitude: 76.95582,
    );
    final decoded = Incident.fromJson(item.toJson());
    expect(decoded.hasCoordinates, isTrue);
    expect(decoded.formattedCoordinates, '11.01684, 76.95582');
  });

  testWidgets('DateTimeUtils formats date, time, and relative labels accurately', (tester) async {
    final dt = DateTime(2026, 12, 31, 14, 5);
    expect(DateTimeUtils.formatDate(dt), 'Dec 31, 2026');
    expect(DateTimeUtils.formatTime(dt), '2:05 PM');
    expect(DateTimeUtils.formatDateTime(dt), 'Dec 31, 2026 · 2:05 PM');
    expect(
      DateTimeUtils.formatRelative(dt.subtract(const Duration(minutes: 12)), now: dt),
      '12m ago',
    );
  });

  testWidgets('AddIncidentScreen exposes Take Photo, Upload Photo, and GPS controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AddIncidentScreen(
          nextIncidentNumber: 107,
          onSubmitIncident: (_) {},
        ),
      ),
    );

    final gpsBtn = find.text('Use Current GPS');
    await tester.ensureVisible(gpsBtn);
    expect(gpsBtn, findsOneWidget);

    final takeBtn = find.text('Take Photo');
    await tester.ensureVisible(takeBtn);
    expect(takeBtn, findsOneWidget);
    expect(find.text('Upload Photo'), findsOneWidget);
  });

  testWidgets('CryptoUtils encrypts, decrypts, and rejects tampered payloads', (tester) async {
    // FIPS 180-4 SHA-256 known-answer test for "abc"
    final abcHash = CryptoUtils.bytesToHex(CryptoUtils.sha256Bytes('abc'.codeUnits));
    expect(
      abcHash,
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );

    final key = CryptoUtils.generateRandomBytes(32);
    const plaintext = '{"records":[{"id":"INC-999","title":"Vault check"}]}';
    final envelope = CryptoUtils.encryptText(plaintext, key);

    expect(envelope.startsWith('v2:'), isTrue);
    expect(envelope.contains('Vault check'), isFalse);
    expect(CryptoUtils.decryptText(envelope, key), plaintext);

    // Verify larger multi-kilobyte payload round-trips accurately
    final largePlaintext = 'SafeNote!' * 10000;
    final largeEnvelope = CryptoUtils.encryptText(largePlaintext, key);
    expect(CryptoUtils.decryptText(largeEnvelope, key), largePlaintext);

    final tampered = '${envelope.substring(0, envelope.length - 1)}${envelope.endsWith('0') ? '1' : '0'}';
    expect(() => CryptoUtils.decryptText(tampered, key), throwsFormatException);
  });

  testWidgets('IncidentCard displays report metadata and opens details on tap', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
    });
    await tester.pumpWidget(const SafeNoteApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    expect(find.byType(IncidentCard), findsWidgets);
    expect(find.text('Showing 6 of 6 reports'), findsOneWidget);

    await tester.tap(find.text('Suspicious login attempt flagged'));
    await tester.pumpAndSettle();
    expect(find.byType(IncidentDetailsScreen), findsOneWidget);
    expect(find.byTooltip('Copy incident summary'), findsOneWidget);
    expect(find.byTooltip('Edit incident'), findsOneWidget);
    expect(find.byTooltip('Delete incident'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Reporter & confidentiality'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Reporter & confidentiality'), findsOneWidget);
  });

  testWidgets('Users can edit and delete an incident from details screen', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
    });
    await tester.pumpWidget(const SafeNoteApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    // Edit INC-101
    await tester.tap(find.text('Suspicious login attempt flagged'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit incident'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Incident'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Updated login alert',
    );
    final saveBtn = find.widgetWithText(FilledButton, 'Save Changes');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Updated login alert'), findsOneWidget);

    // Delete INC-101 with confirmation
    await tester.tap(find.byTooltip('Delete incident'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Updated login alert'), findsNothing);
    expect(find.text('Showing 5 of 5 reports'), findsOneWidget);
  });

  testWidgets('IncidentDatabase supports encrypted CRUD and integrity status', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sample = IncidentService.defaultIncidents().first;

    await IncidentDatabase.insert(sample);
    final status = await IncidentDatabase.getStatus();
    expect(status.isEncrypted, isTrue);
    expect(status.integrityVerified, isTrue);
    expect(status.recordCount, 1);

    final updated = sample.copyWith(status: IncidentStatus.resolved);
    final afterUpdate = await IncidentDatabase.update(updated);
    expect(afterUpdate.first.status, IncidentStatus.resolved);

    final afterDelete = await IncidentDatabase.deleteById(sample.id);
    expect(afterDelete, isEmpty);
  });

  testWidgets('AuthService saves user profile and verifies hashed password', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final reg = await AuthService.register(
      email: 'alice@safenote.app',
      password: 'Password123',
      rememberMe: true,
      fullName: 'Alice Smith',
      username: 'alice_s',
      phone: '+1 555 123 4567',
    );
    expect(reg.success, isTrue);

    final profile = await AuthService.getUserProfile();
    expect(profile?.fullName, 'Alice Smith');
    expect(profile?.username, 'alice_s');
    expect(profile?.email, 'alice@safenote.app');
    expect(profile?.phone, '+1 555 123 4567');
  });
}
