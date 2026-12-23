import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lmd_partner/core/api_client.dart';
import 'package:lmd_partner/core/partner_draft_store.dart';
import 'package:lmd_partner/features/partner/partner_app.dart';
import 'package:url_launcher/url_launcher.dart';

class _MemoryTokenStorage implements SessionTokenStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> delete() async {
    value = null;
  }
}

class _MemoryDraftStorage implements DraftStorageAdapter {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }

  @override
  Future<void> delete(String key) async {
    value = null;
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      handler(request);
}

http.StreamedResponse _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return http.StreamedResponse(
    Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
    statusCode,
  );
}

void main() {
  testWidgets('Partner home renders primary actions', (tester) async {
    await tester.pumpWidget(const PartnerApp());
    await tester.pump();

    expect(find.text('Register with Google'), findsOneWidget);
    expect(find.text('Partner login'), findsOneWidget);
  });

  testWidgets('Default web-first mode opens Seller Portal URLs', (
    tester,
  ) async {
    final launched = <Uri>[];
    await tester.pumpWidget(
      PartnerApp(
        nativeOnboardingEnabled: false,
        urlLauncher: (uri, {mode = LaunchMode.platformDefault}) async {
          launched.add(uri);
          return true;
        },
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Register with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partner login'));
    await tester.pumpAndSettle();

    expect(
      launched,
      [
        Uri.parse('https://partner.lastminutessdeal.com/partner-with-us'),
        Uri.parse('https://partner.lastminutessdeal.com/partner-with-us/login'),
      ],
    );
  });

  testWidgets('Native mode opens Partner Account Login screen', (tester) async {
    final api = ApiClient(
      client: _FakeHttpClient((_) async => _jsonResponse(200, {})),
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: 'https://partner-api.example.test',
    );
    await tester.pumpWidget(
      PartnerApp(
        apiClient: api,
        draftStore: PartnerDraftStore(storage: _MemoryDraftStorage()),
        nativeOnboardingEnabled: true,
      ),
    );
    await tester.tap(find.text('Partner login'));
    await tester.pump();

    expect(find.text('Partner Account Login'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Login validation remains usable with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    final api = ApiClient(
      client: _FakeHttpClient((_) async => _jsonResponse(200, {})),
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: 'https://partner-api.example.test',
    );
    await tester.pumpWidget(
      PartnerApp(
        apiClient: api,
        draftStore: PartnerDraftStore(storage: _MemoryDraftStorage()),
        nativeOnboardingEnabled: true,
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Partner login'),
      240,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text('Partner login'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Required'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final viewport in const [
    Size(320, 568),
    Size(360, 800),
    Size(375, 812),
    Size(393, 852),
    Size(412, 915),
    Size(430, 932),
    Size(800, 360),
    Size(800, 1280),
  ]) {
    testWidgets(
      'Partner home and login fit ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = ApiClient(
          client: _FakeHttpClient((_) async => _jsonResponse(200, {})),
          tokenStorage: _MemoryTokenStorage(),
          baseUrl: 'https://partner-api.example.test',
        );
        await tester.pumpWidget(
          PartnerApp(
            apiClient: api,
            draftStore: PartnerDraftStore(storage: _MemoryDraftStorage()),
            nativeOnboardingEnabled: true,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.text('Partner login'),
          300,
          scrollable: find.byType(Scrollable),
        );
        await tester.tap(find.text('Partner login'));
        await tester.pump();
        expect(find.text('Partner Account Login'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Password login enters onboarding and restores status pages', (
    tester,
  ) async {
    final tokenStorage = _MemoryTokenStorage();
    final draftStorage = _MemoryDraftStorage();
    var currentStatus = 'draft';
    final api = ApiClient(
      tokenStorage: tokenStorage,
      baseUrl: 'https://partner-api.example.test',
      client: _FakeHttpClient((request) async {
        if (request.url.path.endsWith('/password-login')) {
          return _jsonResponse(200, {
            'user': {'role': 'SELLER', 'token': 'test-token'},
          });
        }
        if (request.url.path.endsWith('/session')) {
          return _jsonResponse(200, {
            'status': currentStatus,
            'email': 'partner@example.test',
            'otpRequired': false,
            'agreement': {
              'version': 'v1.0',
              'text': 'Partner MOU terms.',
            },
          });
        }
        return _jsonResponse(404, {});
      }),
    );

    await tester.pumpWidget(
      PartnerApp(
        apiClient: api,
        draftStore: PartnerDraftStore(storage: draftStorage),
        nativeOnboardingEnabled: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Partner login'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'partner@example.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'Secret123!',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('List your property'), findsOneWidget);
    expect(find.text('Step 1 of 7: Owner details'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    // Fill Step 1 and advance to Step 2.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Asha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Rao',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'asha_stays',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile (+91...)'),
      '+919876543210',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Legal business name'),
      'Asha Hospitality LLP',
    );
    await tester.scrollUntilVisible(
      find.text('Continue'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('Step 2 of 7: Business details'), findsOneWidget);
    expect(draftStorage.value, isNotNull);

    // Verify pending status screen on fresh cold start session restore.
    currentStatus = 'pending';
    await tester.pumpWidget(
      PartnerApp(
        key: const ValueKey('pending'),
        apiClient: api,
        draftStore: PartnerDraftStore(storage: draftStorage),
        nativeOnboardingEnabled: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Application submitted'), findsOneWidget);

    // Verify approved status screen opens Seller Portal.
    currentStatus = 'approved';
    final launched = <Uri>[];
    await tester.pumpWidget(
      PartnerApp(
        key: const ValueKey('approved'),
        apiClient: api,
        draftStore: PartnerDraftStore(storage: draftStorage),
        nativeOnboardingEnabled: true,
        urlLauncher: (uri, {mode = LaunchMode.platformDefault}) async {
          launched.add(uri);
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Approved partner'), findsOneWidget);
    await tester.tap(find.text('Open Seller Portal'));
    await tester.pumpAndSettle();
    expect(
      launched,
      [Uri.parse('https://partner.lastminutessdeal.com')],
    );

    // Verify rejected status screen.
    currentStatus = 'rejected';
    await tester.pumpWidget(
      PartnerApp(
        key: const ValueKey('rejected'),
        apiClient: api,
        draftStore: PartnerDraftStore(storage: draftStorage),
        nativeOnboardingEnabled: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Application needs review'), findsOneWidget);
  });
}
