class ApiConfig {
  static const baseUrl = String.fromEnvironment('API_BASE');
  static const sellerPortal = String.fromEnvironment(
    'SELLER_PORTAL',
    defaultValue: 'https://partner.lastminutessdeal.com',
  );
  static const nativeOnboardingEnabled =
      bool.fromEnvironment('LMD_NATIVE_PARTNER_ONBOARDING');

  static Uri sellerPortalEntry({required bool register}) {
    if (!isSellerPortalConfigured) {
      throw const ApiConfigurationException(
        'SELLER_PORTAL is not configured with an HTTPS URL.',
      );
    }
    return Uri.parse(sellerPortal).replace(
      path: register ? '/partner-with-us' : '/partner-with-us/login',
    );
  }

  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  static bool get isConfigured => isSecureUrl(baseUrl);

  static bool get isSellerPortalConfigured => isSecureUrl(sellerPortal);

  static bool isSecureUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri?.scheme == 'https' &&
        (uri?.host.isNotEmpty ?? false) &&
        (uri?.userInfo.isEmpty ?? false) &&
        !(uri?.hasQuery ?? true) &&
        !(uri?.hasFragment ?? true);
  }

  static Uri endpoint(String path, {String? configuredBaseUrl}) {
    final url = configuredBaseUrl ?? baseUrl;
    if (!isSecureUrl(url)) {
      throw const ApiConfigurationException(
        'API_BASE is not configured with an HTTPS URL.',
      );
    }
    final base = Uri.parse(url);
    final baseSegments =
        base.pathSegments.where((segment) => segment.isNotEmpty).toList();
    final hasApiPrefix = baseSegments.length >= 3 &&
        baseSegments[baseSegments.length - 3] == 'lmd' &&
        baseSegments[baseSegments.length - 2] == 'api' &&
        baseSegments.last == 'v1';
    final pathSegments = <String>[
      ...baseSegments,
      if (!hasApiPrefix) 'lmd',
      if (!hasApiPrefix) 'api',
      if (!hasApiPrefix) 'v1',
      'partner-onboarding',
      ...path.split('/').where((segment) => segment.isNotEmpty),
    ];
    return base.replace(
      pathSegments: pathSegments,
      query: null,
      fragment: null,
    );
  }
}

class ApiConfigurationException implements Exception {
  const ApiConfigurationException(this.message);
  final String message;

  @override
  String toString() => message;
}
