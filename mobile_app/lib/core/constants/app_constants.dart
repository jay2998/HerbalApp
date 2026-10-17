const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://ecommerce-herbel.vercel.app/api',
);

const String kGuestCartStorageKey = 'zeescents_guest_cart';
const String kAuthTokenStorageKey = 'zeescents_token';
const String kAppDeepLinkScheme = 'medishop';
const String kPaymentReturnDeepLink = 'medishop://payment-return';
const String kStorefrontUrl = 'https://ecommerce-herbel.vercel.app';
