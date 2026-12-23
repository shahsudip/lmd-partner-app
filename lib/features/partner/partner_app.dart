// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../core/partner_draft_store.dart';
import '../../core/validators.dart';

enum _ImagePickAction {
  addCamera,
  addGallery,
  addFiles,
  replaceWithCamera,
  replaceWithGallery,
  replaceWithFiles,
}

class PartnerApp extends StatelessWidget {
  const PartnerApp({
    super.key,
    this.apiClient,
    this.draftStore,
    this.nativeOnboardingEnabled,
    this.urlLauncher,
  });

  final ApiClient? apiClient;
  final PartnerDraftStore? draftStore;
  final bool? nativeOnboardingEnabled;
  final Future<bool> Function(Uri uri, {LaunchMode mode})? urlLauncher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LMD Partner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: PartnerHome(
        apiClient: apiClient,
        draftStore: draftStore,
        nativeOnboardingEnabled: nativeOnboardingEnabled,
        urlLauncher: urlLauncher,
      ),
    );
  }
}

class RoomVariant {
  RoomVariant({
    required this.name,
    required this.occupancy,
    required this.price,
    required this.inventory,
    required this.stayDate,
  });

  final String name;
  final int occupancy;
  final double price;
  final int inventory;
  final String stayDate;
}

class PartnerHome extends StatefulWidget {
  const PartnerHome({
    super.key,
    this.apiClient,
    this.draftStore,
    this.nativeOnboardingEnabled,
    this.urlLauncher,
  });

  final ApiClient? apiClient;
  final PartnerDraftStore? draftStore;
  final bool? nativeOnboardingEnabled;
  final Future<bool> Function(Uri uri, {LaunchMode mode})? urlLauncher;

  @override
  State<PartnerHome> createState() => _PartnerHomeState();
}

class _PartnerHomeState extends State<PartnerHome> {
  late final ApiClient _api;
  late final bool _ownsApiClient;
  late final PartnerDraftStore _draftStore;
  late final bool _nativeOnboardingEnabled;
  late final Future<bool> Function(Uri uri, {LaunchMode mode}) _urlLauncher;
  Timer? _draftSaveTimer;
  final Set<Future<bool>> _pendingDraftSaves = {};
  final GoogleSignIn _google = GoogleSignIn(
    serverClientId:
        ApiConfig.googleClientId.isEmpty ? null : ApiConfig.googleClientId,
    scopes: const ['email'],
  );
  final ImagePicker _imagePicker = ImagePicker();
  final Map<String, TextEditingController> _fields = {};
  final Map<String, List<PlatformFile>> _files = {};
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  int _page = 0;
  int _step = 0;
  bool _busy = false;
  bool _accepted = false;
  bool _otpRequired = false;
  bool _otpVerified = false;
  String _verifiedPhone = '';
  bool _obscurePassword = true;
  bool _draftRestored = false;
  bool _draftAccountMismatch = false;
  bool _loggingOut = false;
  String _error = '';
  String _sessionEmail = '';
  String _status = 'draft';
  String _category = 'Hotel';
  Map<String, dynamic> _agreement = {};
  final List<RoomVariant> _rooms = [];

  static const _stepTitles = [
    'Owner details',
    'Business details',
    'Property details',
    'Room variants',
    'Documents and bank',
    'Digital MOU',
    'Review',
  ];

  static const _draftFieldKeys = {
    'firstName',
    'lastName',
    'userName',
    'phone',
    'legalName',
    'store_name',
    'store_description',
    'address',
    'city',
    'state',
    'pincode',
    'latitude',
    'longitude',
    'pan_number',
    'tax_number',
    'accountHolder',
    'accountNumber',
    'ifsc',
    'amenities',
    'policies',
  };

  static const _propertyCategories = {
    'Hotel',
    'Resort',
    'Villa',
    'Luxury Villa',
    'Camping',
    'Homestay',
    'BnB',
    'Motel',
  };

  TextEditingController _field(String key) =>
      _fields.putIfAbsent(key, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    _ownsApiClient = widget.apiClient == null;
    _api = widget.apiClient ?? ApiClient();
    _draftStore = widget.draftStore ?? PartnerDraftStore();
    _nativeOnboardingEnabled =
        widget.nativeOnboardingEnabled ?? ApiConfig.nativeOnboardingEnabled;
    _urlLauncher = widget.urlLauncher ?? launchUrl;
    _initialize();
  }

  Future<void> _initialize() async {
    if (!_nativeOnboardingEnabled) return;
    await _restore();
    await _recoverLostPickerData();
  }

  Future<void> _restore() async {
    try {
      await _api.restoreSession();
      if (_api.token.isNotEmpty) {
        await _refreshSession();
      }
    } on ApiConfigurationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _api.clearSession();
      }
      if (mounted) {
        setState(() {
          _error = error.message;
          if (error.statusCode == 401) _page = 0;
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The saved Partner App session could not be restored.',
        );
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await action();
    } on ApiConfigurationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _api.clearSession();
      }
      if (mounted) {
        setState(() {
          _error = error.message;
          if (error.statusCode == 401) {
            _page = 0;
            _status = 'draft';
          }
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The requested device feature could not be opened.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshSession() async {
    final session = await _api.get('session');
    if (!mounted) return;
    final statusValue = session['status'];
    final emailValue = session['email'];
    final otpRequired = session['otpRequired'];
    const validStatuses = {'draft', 'pending', 'approved', 'rejected'};
    if (statusValue is! String ||
        !validStatuses.contains(statusValue) ||
        emailValue is! String ||
        emailValue.trim().isEmpty ||
        otpRequired is! bool) {
      throw const ApiException(
        'The server returned an invalid session response.',
      );
    }
    final status = statusValue;
    final email = emailValue.trim().toLowerCase();
    if (!mounted) return;
    final agreement = session['agreement'] is Map
        ? Map<String, dynamic>.from(session['agreement'] as Map)
        : <String, dynamic>{};
    setState(() {
      if (_agreement['version']?.toString() !=
          agreement['version']?.toString()) {
        _accepted = false;
      }
      _status = status;
      _sessionEmail = email;
      _otpRequired = otpRequired;
      _agreement = agreement;
      if (_status == 'approved') {
        _page = 4;
      } else if (_status == 'pending') {
        _page = 3;
      } else if (_status == 'rejected') {
        _page = 5;
      } else {
        _page = 2;
      }
    });
    if (status == 'draft') {
      if (!_draftRestored) await _restoreDraft(email);
    } else {
      _draftSaveTimer?.cancel();
      await _clearDraftForEmail(email);
      _draftRestored = true;
    }
  }

  Future<void> _restoreDraft(String email) async {
    _draftRestored = true;
    try {
      final draft = await _draftStore.read();
      if (draft == null) return;
      final ownerEmail = draft['email'];
      if (ownerEmail is! String || ownerEmail.trim().isEmpty) {
        throw const FormatException('Draft account is missing.');
      }
      if (ownerEmail.trim().toLowerCase() != email) {
        if (mounted) {
          setState(() {
            _draftAccountMismatch = true;
            _error = '';
          });
        }
        return;
      }

      final fields = draft['fields'];
      final rooms = draft['rooms'];
      final category = draft['category'];
      final step = draft['step'];
      if (fields is! Map<String, dynamic> ||
          rooms is! List ||
          category is! String ||
          !_propertyCategories.contains(category) ||
          step is! int ||
          step < 0 ||
          step >= _stepTitles.length) {
        throw const FormatException('Draft fields are invalid.');
      }

      final restoredFields = <String, String>{};
      for (final key in _draftFieldKeys) {
        final value = fields[key];
        if (value != null && value is! String) {
          throw const FormatException('Draft field value is invalid.');
        }
        if (value is String) restoredFields[key] = value;
      }
      final restoredRooms = <RoomVariant>[];
      for (final value in rooms) {
        if (value is! Map<String, dynamic> ||
            value['name'] is! String ||
            value['occupancy'] is! int ||
            value['price'] is! num ||
            value['inventory'] is! int ||
            value['stayDate'] is! String) {
          throw const FormatException('Draft room data is invalid.');
        }
        final price = value['price'] as num;
        if ((value['occupancy'] as int) < 1 ||
            !price.isFinite ||
            price <= 0 ||
            (value['inventory'] as int) < 1) {
          throw const FormatException('Draft room values are invalid.');
        }
        restoredRooms.add(
          RoomVariant(
            name: (value['name'] as String).trim(),
            occupancy: value['occupancy'] as int,
            price: price.toDouble(),
            inventory: value['inventory'] as int,
            stayDate: value['stayDate'] as String,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        for (final entry in restoredFields.entries) {
          _field(entry.key).text = entry.value;
        }
        _rooms
          ..clear()
          ..addAll(restoredRooms);
        _category = category;
        _step = step < 4 ? step : 4;
        _accepted = false;
        _otpVerified = false;
        _verifiedPhone = '';
        _draftAccountMismatch = false;
        _error = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            step >= 4
                ? 'Secure draft restored. Re-select documents and property images to continue.'
                : 'Secure local draft restored.',
          ),
        ),
      );
    } on FormatException {
      try {
        await _draftStore.clear();
      } on PlatformException {
        if (mounted) {
          setState(
            () => _error = 'The invalid encrypted draft could not be cleared.',
          );
        }
        return;
      }
      if (mounted) {
        setState(() {
          _draftAccountMismatch = false;
          _error = 'The saved draft was invalid and has been cleared.';
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The encrypted local draft could not be restored.',
        );
      }
    }
  }

  Future<void> _clearDraftForEmail(String email) async {
    try {
      final draft = await _draftStore.read();
      if (draft == null) return;
      final ownerEmail = draft['email'];
      if (ownerEmail is! String || ownerEmail.trim().toLowerCase() == email) {
        await _draftStore.clear();
      }
    } on FormatException {
      try {
        await _draftStore.clear();
      } on PlatformException {
        if (mounted) {
          setState(
            () => _error = 'The unreadable local draft could not be cleared.',
          );
        }
        return;
      }
      if (mounted) {
        setState(() => _error = 'An unreadable local draft was cleared.');
      }
    } on PlatformException {
      if (mounted) {
        setState(() => _error = 'The local draft could not be cleared.');
      }
    }
  }

  void _scheduleDraftSave() {
    if (_loggingOut ||
        _draftAccountMismatch ||
        _page != 2 ||
        _status != 'draft' ||
        _sessionEmail.isEmpty) {
      return;
    }
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(_saveDraft());
    });
  }

  Future<bool> _saveDraft() {
    if (!mounted ||
        _loggingOut ||
        _draftAccountMismatch ||
        _page != 2 ||
        _status != 'draft' ||
        _sessionEmail.isEmpty) {
      return Future.value(true);
    }
    final save = _writeDraft();
    _pendingDraftSaves.add(save);
    return save.whenComplete(() => _pendingDraftSaves.remove(save));
  }

  Future<bool> _writeDraft() async {
    try {
      await _draftStore.write({
        'version': 1,
        'email': _sessionEmail,
        'category': _category,
        'step': _step,
        'fields': {
          for (final key in _draftFieldKeys)
            if (_fields.containsKey(key)) key: _field(key).text,
        },
        'rooms': [
          for (final room in _rooms)
            {
              'name': room.name,
              'occupancy': room.occupancy,
              'price': room.price,
              'inventory': room.inventory,
              'stayDate': room.stayDate,
            },
        ],
      });
      return true;
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The encrypted local draft could not be saved.',
        );
      }
      return false;
    }
  }

  Future<void> _discardMismatchedDraft() async {
    try {
      await _draftStore.clear();
      if (mounted) {
        setState(() {
          _draftAccountMismatch = false;
          _draftRestored = true;
          _error = '';
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(() => _error = 'The local draft could not be discarded.');
      }
    }
  }

  Future<void> _openWebPartnerEntry({required bool register}) => _run(() async {
        final uri = ApiConfig.sellerPortalEntry(register: register);
        if (!await _urlLauncher(uri, mode: LaunchMode.externalApplication)) {
          throw const ApiException('The Seller Portal could not be opened.');
        }
      });

  Future<void> _googleSignIn() async {
    await _run(() async {
      final account = await _google.signIn();
      if (account == null) {
        return;
      }
      final authentication = await account.authentication;
      final idToken = authentication.idToken;
      if (idToken == null) {
        throw const ApiException('Google identity token unavailable.');
      }
      final response = await _api.post('mobile-google', {'idToken': idToken});
      final token = response['token'];
      if (token is! String || token.isEmpty) {
        throw const ApiException(
            'The server did not return an authorized session.');
      }
      await _api.setToken(token);
      await _refreshSession();
    });
  }

  Future<void> _passwordLogin() async {
    await _run(() async {
      if (!(_formKey.currentState?.validate() ?? false)) return;
      final response = await _api.post('password-login', {
        'email': _field('email').text.trim(),
        'password': _field('password').text,
      });
      final user = response['user'];
      if (user is! Map ||
          user['role'] != 'SELLER' ||
          user['token'] is! String ||
          (user['token'] as String).isEmpty) {
        throw const ApiException(
            'Active seller authorization was not returned.');
      }
      await _api.setToken(user['token'] as String);
      await _refreshSession();
    });
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    _loggingOut = true;
    _draftSaveTimer?.cancel();
    final pendingSaves = _pendingDraftSaves.toList();
    if (pendingSaves.isNotEmpty) {
      await Future.wait(pendingSaves);
    }
    final draftCleared = await _draftStore.clearForLogout();
    await _api.clearSession();
    var signOutFailed = false;
    try {
      await _google.signOut();
    } on PlatformException {
      signOutFailed = true;
    }
    if (!mounted) return;
    for (final controller in _fields.values) {
      controller.clear();
    }
    setState(() {
      _files.clear();
      _rooms.clear();
      _accepted = false;
      _otpVerified = false;
      _verifiedPhone = '';
      _step = 0;
      _status = 'draft';
      _page = 0;
      _error = [
        if (!draftCleared)
          'Your session was cleared, but sensitive local registration data could not be deleted.',
        if (signOutFailed)
          'Your Partner App session was cleared, but Google sign-out did not complete.',
      ].join(' ');
      _draftRestored = false;
      _draftAccountMismatch = false;
      _sessionEmail = '';
    });
    _loggingOut = false;
  }

  void _phoneChanged(String value) {
    if (_otpVerified && value.trim() != _verifiedPhone) {
      setState(() {
        _otpVerified = false;
        _verifiedPhone = '';
      });
    }
  }

  Future<void> _recoverLostPickerData() async {
    try {
      final response = await _imagePicker.retrieveLostData();
      if (response.isEmpty) return;
      if (response.exception != null) {
        if (mounted) {
          setState(
            () =>
                _error = 'The previous image selection could not be restored.',
          );
        }
        return;
      }
      final lostFiles = response.files ??
          (response.file == null ? <XFile>[] : <XFile>[response.file!]);
      if (lostFiles.isEmpty) return;
      if (lostFiles.length + (_files['images']?.length ?? 0) > 10) {
        if (mounted) {
          setState(() => _error = 'Choose no more than 10 property images.');
        }
        return;
      }
      final files = <PlatformFile>[];
      for (final image in lostFiles) {
        final bytes = await image.readAsBytes();
        files.add(
          PlatformFile(name: image.name, size: bytes.length, bytes: bytes),
        );
      }
      if (mounted) _applyImages(files);
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'The previous image selection could not be restored.',
        );
      }
    }
  }

  Future<void> _pickFiles(
    String key, {
    bool allowMultiple = false,
    bool replace = false,
  }) async {
    await _run(() async {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        type: FileType.custom,
        allowedExtensions: key == 'images'
            ? ['jpg', 'jpeg', 'png']
            : ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || !mounted) return;
      if (key == 'images') {
        _applyImages(result.files, replace: replace);
        return;
      }
      if (result.files.any((file) =>
          file.size > 10 * 1024 * 1024 ||
          file.bytes == null ||
          !const {'pdf', 'jpg', 'jpeg', 'png'}
              .contains(file.extension?.toLowerCase()))) {
        throw const ApiException(
          'Files must use an allowed format, be readable, and be no larger than 10 MB each.',
        );
      }
      setState(() {
        _error = '';
        _files[key] = result.files;
      });
    });
  }

  void _applyImages(List<PlatformFile> selected, {bool replace = false}) {
    final existing = replace ? <PlatformFile>[] : _files['images'] ?? [];
    if (existing.length + selected.length > 10) {
      setState(() => _error = 'Choose no more than 10 property images.');
      return;
    }
    if (selected.any((file) =>
        file.size > 10 * 1024 * 1024 ||
        file.bytes == null ||
        !const {'jpg', 'jpeg', 'png'}
            .contains(file.extension?.toLowerCase()))) {
      setState(() => _error =
          'Images must be readable JPG or PNG files no larger than 10 MB each.');
      return;
    }
    setState(() {
      _error = '';
      _files['images'] = [...existing, ...selected];
    });
  }

  Future<void> _pickCameraImage({bool replace = false}) async {
    await _run(() async {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      _applyImages(
        [PlatformFile(name: image.name, size: bytes.length, bytes: bytes)],
        replace: replace,
      );
    });
  }

  Future<void> _pickGalleryImages({bool replace = false}) async {
    await _run(() async {
      final images = await _imagePicker.pickMultiImage(
        maxWidth: 2048,
        imageQuality: 85,
      );
      if (images.isEmpty || !mounted) return;
      final existingCount = replace ? 0 : _files['images']?.length ?? 0;
      if (existingCount + images.length > 10) {
        setState(() => _error = 'Choose no more than 10 property images.');
        return;
      }
      final files = <PlatformFile>[];
      for (final image in images) {
        final bytes = await image.readAsBytes();
        files.add(
          PlatformFile(name: image.name, size: bytes.length, bytes: bytes),
        );
      }
      _applyImages(files, replace: replace);
    });
  }

  Future<void> _chooseImageAction(_ImagePickAction action) async {
    switch (action) {
      case _ImagePickAction.addCamera:
        await _pickCameraImage();
        return;
      case _ImagePickAction.addGallery:
        await _pickGalleryImages();
        return;
      case _ImagePickAction.addFiles:
        await _pickFiles('images', allowMultiple: true);
        return;
      case _ImagePickAction.replaceWithCamera:
        await _pickCameraImage(replace: true);
        return;
      case _ImagePickAction.replaceWithGallery:
        await _pickGalleryImages(replace: true);
        return;
      case _ImagePickAction.replaceWithFiles:
        await _pickFiles('images', allowMultiple: true, replace: true);
        return;
    }
  }

  Future<void> _sendOtp() async {
    await _run(() async {
      final phone = _field('phone').text.trim();
      if (AppValidators.phone(phone) != null) {
        throw const ApiException(
            'Enter the mobile number in +91 format first.');
      }
      setState(() {
        _otpVerified = false;
        _verifiedPhone = '';
      });
      await _api.post('otp/send', {'phone': phone}, formEncoded: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('OTP request sent by the configured backend.')),
      );
    });
  }

  Future<void> _verifyOtp() async {
    await _run(() async {
      final phone = _field('phone').text.trim();
      if (AppValidators.phone(phone) != null) {
        throw const ApiException(
          'Enter a valid phone number before verifying the OTP.',
        );
      }
      final code = _field('code').text.trim();
      if (code.isEmpty) {
        throw const ApiException('Enter the OTP sent to your phone.');
      }
      await _api.post(
          'otp/verify',
          {
            'phone': phone,
            'code': code,
          },
          formEncoded: true);
      if (!mounted) return;
      setState(() {
        _verifiedPhone = phone;
        _otpVerified = _field('phone').text.trim() == phone;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backend confirmed OTP verification.')),
      );
    });
  }

  Future<void> _submit() async {
    await _run(() async {
      final phone = _field('phone').text.trim();
      if (_otpRequired && (!_otpVerified || phone != _verifiedPhone)) {
        throw const ApiException(
          'Verify the current phone number before submitting.',
        );
      }
      final signer = _field('signer').text.trim();
      final version = _agreement['version']?.toString().trim() ?? '';
      final agreementText = _agreement['text']?.toString().trim() ?? '';
      if (!_accepted ||
          signer.length < 2 ||
          signer.length > 150 ||
          version.isEmpty ||
          agreementText.isEmpty) {
        throw const ApiException(
            'Accept the current agreement before submission.');
      }
      if (_rooms.length != 1) {
        throw const ApiException(
          'The live contract supports one initial room. Multiple-room submission is blocked until the backend adds an approved rooms payload.',
        );
      }
      if (!['identity', 'business', 'bank', 'images']
          .every((key) => _files[key]?.isNotEmpty == true)) {
        throw const ApiException(
            'Identity, business, bank documents and property images are required.');
      }
      final fields = <String, String>{};
      for (final key in const [
        'firstName',
        'lastName',
        'userName',
        'phone',
        'legalName',
        'store_name',
        'store_description',
        'address',
        'city',
        'state',
        'pincode',
        'latitude',
        'longitude',
        'amenities',
        'policies',
        'pan_number',
        'tax_number',
        'accountHolder',
        'accountNumber',
        'ifsc',
      ]) {
        final value = _field(key).text.trim();
        fields[key] = const {'pan_number', 'tax_number', 'ifsc'}.contains(key)
            ? value.toUpperCase()
            : value;
      }
      final room = _rooms.single;
      fields.addAll({
        'roomName': room.name,
        'occupancy': room.occupancy.toString(),
        'price': room.price.toString(),
        'inventory': room.inventory.toString(),
        'stayDate': room.stayDate,
        'propertyType': _category,
        'accepted': 'true',
        'signer': signer,
        'agreementVersion': version,
      });
      final multipartFiles = <String, List<http.MultipartFile>>{};
      for (final entry in _files.entries) {
        multipartFiles[entry.key] = [];
        for (final file in entry.value) {
          if (file.bytes == null || file.size > 10 * 1024 * 1024) {
            throw const ApiException('Each file must be 10 MB or smaller.');
          }
          multipartFiles[entry.key]!.add(
            http.MultipartFile.fromBytes(
              entry.key,
              file.bytes!,
              filename: file.name,
            ),
          );
        }
      }
      final response = await _api.multipart('submit', fields, multipartFiles);
      final String responseBody;
      try {
        responseBody = await response.stream
            .bytesToString()
            .timeout(const Duration(seconds: 60));
      } on http.ClientException {
        throw const ApiException(
          'Submission response was interrupted. Refresh status before retrying.',
        );
      } on TimeoutException {
        throw const ApiException(
          'Submission response timed out. Refresh status before retrying.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'Submission failed (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      final Object? decodedResponse;
      try {
        decodedResponse = jsonDecode(responseBody);
      } on FormatException {
        throw const ApiException(
          'The submission returned an invalid response.',
        );
      }
      if (decodedResponse is! Map<String, dynamic> ||
          decodedResponse['status'] != 'pending') {
        throw const ApiException(
          'The server did not confirm that the application is pending review.',
        );
      }
      await _refreshSession();
      if (_status != 'pending') {
        throw const ApiException(
          'The submission response and saved application status do not match.',
        );
      }
    });
  }

  Widget _fieldWidget(
    String key,
    String label, {
    bool obscure = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _field(key),
        obscureText: obscure ? _obscurePassword : false,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        onChanged: (value) {
          onChanged?.call(value);
          _scheduleDraftSave();
        },
        validator: validator ?? AppValidators.required,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: obscure
              ? IconButton(
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF172033),
          ),
    );
  }

  Future<void> _addRoom({RoomVariant? existingRoom}) async {
    final name = TextEditingController();
    final occupancy = TextEditingController();
    final price = TextEditingController();
    final inventory = TextEditingController();
    final stayDate = TextEditingController();
    final formKey = GlobalKey<FormState>();
    if (existingRoom != null) {
      name.text = existingRoom.name;
      occupancy.text = existingRoom.occupancy.toString();
      price.text = existingRoom.price.toString();
      inventory.text = existingRoom.inventory.toString();
      stayDate.text = existingRoom.stayDate;
    }

    RoomVariant? updatedRoom;
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(existingRoom == null
                ? 'Add room variant'
                : 'Edit room variant'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Room name'),
                      validator: AppValidators.required,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: occupancy,
                      decoration:
                          const InputDecoration(labelText: 'Maximum guests'),
                      keyboardType: TextInputType.number,
                      validator: AppValidators.positiveInteger,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: price,
                      decoration: const InputDecoration(
                        labelText: 'Price (INR)',
                        prefixText: '₹ ',
                      ),
                      keyboardType: TextInputType.number,
                      validator: AppValidators.positiveNumber,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: inventory,
                      decoration:
                          const InputDecoration(labelText: 'Available rooms'),
                      keyboardType: TextInputType.number,
                      validator: AppValidators.positiveInteger,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: stayDate,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Stay date',
                        suffixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      validator: AppValidators.stayDate,
                      onTap: () async {
                        final date = await showDatePicker(
                          context: dialogContext,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                          initialDate: DateTime.now(),
                        );
                        if (date != null) {
                          stayDate.text =
                              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: Text(existingRoom == null ? 'Add' : 'Save'),
              ),
            ],
          );
        },
      );
      if (saved == true) {
        updatedRoom = RoomVariant(
          name: name.text.trim(),
          occupancy: int.parse(occupancy.text.trim()),
          price: double.parse(price.text.trim()),
          inventory: int.parse(inventory.text.trim()),
          stayDate: stayDate.text.trim(),
        );
      }
    } finally {
      name.dispose();
      occupancy.dispose();
      price.dispose();
      inventory.dispose();
      stayDate.dispose();
    }

    final roomToSave = updatedRoom;
    if (roomToSave != null && mounted) {
      setState(() {
        if (existingRoom == null) {
          _rooms.add(roomToSave);
        } else {
          final index = _rooms.indexOf(existingRoom);
          if (index >= 0) _rooms[index] = roomToSave;
        }
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _previewImage(PlatformFile file) async {
    if (file.bytes == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: InteractiveViewer(
          child: Image.memory(file.bytes!, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _uploadTile(String key, String title) {
    final count = _files[key]?.length ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(title),
              subtitle: Text(
                  count == 0 ? 'No file selected' : '$count file(s) selected'),
              trailing: key == 'images'
                  ? PopupMenuButton<_ImagePickAction>(
                      tooltip: 'Manage property images',
                      enabled: !_busy,
                      onSelected: (action) {
                        _chooseImageAction(action);
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: _ImagePickAction.addCamera,
                          child: Text('Take photo'),
                        ),
                        const PopupMenuItem(
                          value: _ImagePickAction.addGallery,
                          child: Text('Choose from gallery'),
                        ),
                        const PopupMenuItem(
                          value: _ImagePickAction.addFiles,
                          child: Text('Choose files'),
                        ),
                        if (count > 0) ...[
                          const PopupMenuDivider(),
                          const PopupMenuItem(
                            value: _ImagePickAction.replaceWithCamera,
                            child: Text('Replace all with camera photo'),
                          ),
                          const PopupMenuItem(
                            value: _ImagePickAction.replaceWithGallery,
                            child: Text('Replace all from gallery'),
                          ),
                          const PopupMenuItem(
                            value: _ImagePickAction.replaceWithFiles,
                            child: Text('Replace all from files'),
                          ),
                        ],
                      ],
                    )
                  : TextButton(
                      onPressed: _busy ? null : () => _pickFiles(key),
                      child: Text(count == 0 ? 'Select' : 'Replace'),
                    ),
            ),
            if (key == 'images' && count > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var index = 0; index < _files[key]!.length; index++)
                      SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                InkWell(
                                  onTap: () =>
                                      _previewImage(_files[key]![index]),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: _files[key]![index].bytes == null
                                        ? const SizedBox(
                                            width: 84,
                                            height: 72,
                                            child: Icon(Icons.image_outlined),
                                          )
                                        : Image.memory(
                                            _files[key]![index].bytes!,
                                            width: 84,
                                            height: 72,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: IconButton(
                                    tooltip: 'Remove image',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                              _files[key]!.removeAt(index);
                                            }),
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      shadows: [Shadow(blurRadius: 4)],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _files[key]![index].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _homePage() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (_nativeOnboardingEnabled && !ApiConfig.isConfigured)
          Card(
            color: const Color(0xFFFFF4E5),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Live API configuration is unavailable. Frontend setup and validation remain usable.',
              ),
            ),
          ),
        if (_busy) const LinearProgressIndicator(),
        if (_error.isNotEmpty)
          Card(
            color: const Color(0xFFFDECEC),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child:
                  Text(_error, style: const TextStyle(color: AppTheme.error)),
            ),
          ),
        const SizedBox(height: 12),
        _heading('Unlock the potential of your property'),
        const SizedBox(height: 10),
        const Text(
          'Complete your partner onboarding and submit your property for authorized review.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy
              ? null
              : _nativeOnboardingEnabled
                  ? _googleSignIn
                  : () => _openWebPartnerEntry(register: true),
          child: const Text('Register with Google'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _busy
              ? null
              : _nativeOnboardingEnabled
                  ? () => setState(() {
                        _error = '';
                        _page = 1;
                      })
                  : () => _openWebPartnerEntry(register: false),
          child: const Text('Partner login'),
        ),
        const SizedBox(height: 28),
        for (final benefit in const [
          'Secure partner onboarding',
          'Complete property information',
          'Document review workflow',
          'Authorized seller portal access',
        ])
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(benefit),
            ),
          ),
        const SizedBox(height: 12),
        _heading('Every stay matters'),
        const SizedBox(height: 8),
        const Text(
          'Contribute to better hospitality resource utilisation through the partner onboarding process.',
        ),
      ],
    );
  }

  Widget _loginPage() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error.isNotEmpty)
            Card(
              color: const Color(0xFFFDECEC),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child:
                    Text(_error, style: const TextStyle(color: AppTheme.error)),
              ),
            ),
          _heading('Partner Account Login'),
          const SizedBox(height: 20),
          _fieldWidget(
            'email',
            'Email',
            keyboardType: TextInputType.emailAddress,
            validator: AppValidators.email,
          ),
          _fieldWidget(
            'password',
            'Password',
            obscure: true,
          ),
          FilledButton(
            onPressed: _busy ? null : _passwordLogin,
            child: const Text('Sign in'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _busy ? null : _googleSignIn,
            child: const Text('Continue with Google'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed:
                _busy ? null : () => _openWebPartnerEntry(register: false),
            child: const Text('Open Seller Portal in browser'),
          ),
          TextButton(
            onPressed: () => setState(() {
              _error = '';
              _page = 0;
            }),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  Widget _stepContent() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fieldWidget('firstName', 'First name'),
            _fieldWidget('lastName', 'Last name'),
            _fieldWidget('userName', 'Username'),
            _fieldWidget(
              'phone',
              'Mobile (+91...)',
              keyboardType: TextInputType.phone,
              onChanged: _phoneChanged,
              validator: AppValidators.phone,
            ),
            _fieldWidget('legalName', 'Legal business name'),
            if (_otpRequired) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : _sendOtp,
                child: const Text('Send OTP'),
              ),
              _fieldWidget(
                'code',
                'OTP',
                keyboardType: TextInputType.number,
                validator: (value) =>
                    _otpVerified ? null : AppValidators.required(value),
              ),
              FilledButton(
                onPressed: _otpVerified || _busy ? null : _verifyOtp,
                child: Text(_otpVerified ? 'OTP verified' : 'Verify OTP'),
              ),
            ],
          ],
        );
      case 1:
        return Column(
          children: [
            _fieldWidget('store_name', 'Property name'),
            _fieldWidget('store_description', 'Property description'),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Property category'),
              items: _propertyCategories
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _category = value);
                _scheduleDraftSave();
              },
            ),
            const SizedBox(height: 14),
          ],
        );
      case 2:
        return Column(
          children: [
            _fieldWidget('address', 'Full address'),
            _fieldWidget('city', 'City'),
            _fieldWidget('state', 'State'),
            _fieldWidget(
              'pincode',
              'PIN code',
              keyboardType: TextInputType.number,
              validator: AppValidators.pinCode,
            ),
            _fieldWidget(
              'latitude',
              'Latitude',
              keyboardType: TextInputType.number,
              validator: AppValidators.latitude,
            ),
            _fieldWidget(
              'longitude',
              'Longitude',
              keyboardType: TextInputType.number,
              validator: AppValidators.longitude,
            ),
            _fieldWidget('amenities', 'Amenities'),
            _fieldWidget('policies', 'Property policies'),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final room in _rooms)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bed_outlined),
                  title: Text(room.name),
                  subtitle: Text(
                    '${room.occupancy} guests • ₹${room.price.toStringAsFixed(0)} • ${room.inventory} rooms • ${room.stayDate}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit room',
                        onPressed: () => _addRoom(existingRoom: room),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Remove room',
                        onPressed: () {
                          setState(() => _rooms.remove(room));
                          _scheduleDraftSave();
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: _addRoom,
              icon: const Icon(Icons.add),
              label: const Text('Add room variant'),
            ),
            if (_rooms.length > 1)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Multiple-room live submission is blocked: the supplied backend contract supports only one initial room.',
                  style: TextStyle(color: AppTheme.error),
                ),
              ),
          ],
        );
      case 4:
        return Column(
          children: [
            _fieldWidget(
              'pan_number',
              'PAN',
              textCapitalization: TextCapitalization.characters,
              validator: AppValidators.pan,
            ),
            _fieldWidget(
              'tax_number',
              'GSTIN or NOT_APPLICABLE',
              textCapitalization: TextCapitalization.characters,
              validator: AppValidators.gstOrNotApplicable,
            ),
            _fieldWidget('accountHolder', 'Account holder'),
            _fieldWidget(
              'accountNumber',
              'Bank account number',
              keyboardType: TextInputType.number,
              validator: AppValidators.accountNumber,
            ),
            _fieldWidget(
              'ifsc',
              'IFSC',
              textCapitalization: TextCapitalization.characters,
              validator: AppValidators.ifsc,
            ),
            _uploadTile('identity', 'Identity document'),
            _uploadTile('business', 'Business document'),
            _uploadTile('bank', 'Bank document'),
            _uploadTile('images', 'Property images'),
          ],
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading('Digital MOU'),
            const SizedBox(height: 12),
            Text(
              _agreement['text']?.toString() ??
                  'Agreement unavailable. Do not submit until the backend provides the current approved agreement.',
            ),
            const SizedBox(height: 12),
            Text(
                'Version: ${_agreement['version']?.toString() ?? 'Unavailable'}'),
            _fieldWidget('signer', 'Authorised signer’s full name',
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  final name = value?.trim() ?? '';
                  return name.length >= 2 && name.length <= 150
                      ? null
                      : 'Enter the authorised signer’s full name.';
                },
                onChanged: (_) => setState(() => _accepted = false)),
            CheckboxListTile(
              value: _accepted,
              onChanged: _agreement['version'] == null ||
                      (_agreement['text']?.toString().trim().isEmpty ?? true)
                  ? null
                  : (value) => setState(() => _accepted = value ?? false),
              title: const Text('I accept the displayed agreement'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading('Final review'),
            const SizedBox(height: 12),
            for (final key in const [
              'firstName',
              'lastName',
              'userName',
              'phone',
              'legalName',
              'store_name',
              'store_description',
              'address',
              'city',
              'state',
              'pincode',
              'pan_number',
              'tax_number',
              'accountHolder',
              'accountNumber',
              'ifsc',
            ])
              ListTile(
                dense: true,
                title: Text(key),
                subtitle: Text(
                  key == 'accountNumber'
                      ? _field(key).text.isEmpty
                          ? ''
                          : '****${_field(key).text.trim().length > 4 ? _field(key).text.trim().substring(_field(key).text.trim().length - 4) : _field(key).text.trim()}'
                      : _field(key).text.trim(),
                ),
              ),
            const Divider(),
            Text('Category: $_category'),
            Text('Rooms: ${_rooms.length}'),
            Text('Images: ${_files['images']?.length ?? 0}'),
            Text(
                'Agreement: ${_agreement['version']?.toString() ?? 'Unavailable'}'),
            if (_rooms.length != 1)
              const Text(
                'Submission unavailable until exactly one initial room matches the supplied backend contract.',
                style: TextStyle(color: AppTheme.error),
              ),
          ],
        );
    }
  }

  Widget _onboardingPage() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error.isNotEmpty)
            Card(
              color: const Color(0xFFFDECEC),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child:
                    Text(_error, style: const TextStyle(color: AppTheme.error)),
              ),
            ),
          if (_draftAccountMismatch)
            Card(
              color: const Color(0xFFFFF4E5),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'A saved registration belongs to another partner account. Discard it before starting a new registration on this device.',
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _discardMismatchedDraft,
                      child: const Text('Discard local draft'),
                    ),
                  ],
                ),
              ),
            ),
          _heading('List your property'),
          const SizedBox(height: 8),
          Text(
              'Step ${_step + 1} of ${_stepTitles.length}: ${_stepTitles[_step]}'),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: (_step + 1) / _stepTitles.length),
          const SizedBox(height: 20),
          _stepContent(),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || _draftAccountMismatch
                ? null
                : () {
                    if (_step == 6) {
                      _submit();
                      return;
                    }
                    if (_step == 0 &&
                        _otpRequired &&
                        (!_otpVerified ||
                            _field('phone').text.trim() != _verifiedPhone)) {
                      setState(() => _error =
                          'Verify the current phone number with OTP before continuing.');
                      return;
                    }
                    if (_step == 3 && _rooms.length != 1) {
                      setState(() => _error =
                          'Add exactly one initial room for the supplied backend contract.');
                      return;
                    }
                    if (_step == 4) {
                      final missing = ['identity', 'business', 'bank', 'images']
                          .where((key) => _files[key]?.isNotEmpty != true)
                          .toList();
                      if (missing.isNotEmpty) {
                        setState(() => _error =
                            'Select identity, business, bank and property image files.');
                        return;
                      }
                    }
                    if (_step == 5 && !_accepted) {
                      setState(() => _error =
                          'Accept the backend-provided agreement before review.');
                      return;
                    }
                    if (_formKey.currentState?.validate() ?? false) {
                      setState(() {
                        _error = '';
                        _step++;
                      });
                      _scheduleDraftSave();
                    }
                  },
            child: Text(_step == 6 ? 'Submit for approval' : 'Continue'),
          ),
          if (_step > 0) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() => _step--);
                _scheduleDraftSave();
              },
              child: const Text('Back'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pendingPage() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.pending_actions_outlined, size: 64),
        const SizedBox(height: 16),
        _heading('Application submitted'),
        const SizedBox(height: 10),
        const Text(
          'Backend-confirmed status: pending. The authorized review process has not approved or rejected this application.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : () => _run(_refreshSession),
          child: const Text('Refresh status'),
        ),
      ],
    );
  }

  Widget _rejectedPage() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(
          Icons.error_outline,
          size: 64,
          color: AppTheme.error,
        ),
        const SizedBox(height: 16),
        _heading('Application needs review'),
        const SizedBox(height: 10),
        const Text(
          'The backend reported a rejected application. Correction and resubmission require an approved backend contract and authorized workflow.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : () => _run(_refreshSession),
          child: const Text('Refresh status'),
        ),
      ],
    );
  }

  Widget _approvedPage() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.verified_outlined, size: 64, color: AppTheme.success),
        const SizedBox(height: 16),
        _heading('Approved partner'),
        const SizedBox(height: 10),
        const Text(
          'Open the existing authorized Seller Portal. Seller functionality remains subject to backend role and tenant checks.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    if (!ApiConfig.isSellerPortalConfigured) {
                      throw const ApiConfigurationException(
                        'SELLER_PORTAL is not configured with an HTTPS URL.',
                      );
                    }
                    final uri = Uri.parse(ApiConfig.sellerPortal);
                    if (!await _urlLauncher(uri,
                        mode: LaunchMode.externalApplication)) {
                      throw const ApiException(
                        'The Seller Portal could not be opened.',
                      );
                    }
                  }),
          child: const Text('Open Seller Portal'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    for (final controller in _fields.values) {
      controller.dispose();
    }
    if (_ownsApiClient) {
      _api.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_page) {
      case 1:
        body = _loginPage();
        break;
      case 2:
        body = _onboardingPage();
        break;
      case 3:
        body = _pendingPage();
        break;
      case 4:
        body = _approvedPage();
        break;
      case 5:
        body = _rejectedPage();
        break;
      default:
        body = _homePage();
    }

    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          'assets/logo.png',
          height: 38,
          errorBuilder: (_, __, ___) => const Text('Last Minutes Deal'),
        ),
        actions: [
          if (_page == 1)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _error = '';
                        _page = 0;
                      }),
              child: const Text('Home'),
            )
          else if (_page > 1)
            TextButton(
              onPressed: _busy ? null : _logout,
              child: const Text('Log out'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: body,
          ),
        ),
      ),
    );
  }
}
