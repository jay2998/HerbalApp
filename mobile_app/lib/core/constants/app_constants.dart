// The deployed backend lives on its own host. `ecommerce-herbel.vercel.app`
// serves the web SPA and rewrites every path to index.html, so calling /api on
// it returns HTML instead of JSON and the catalog renders empty.
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.medishop.zeescents.com/api',
);

const String kGuestCartStorageKey = 'zeescents_guest_cart';
const String kAuthTokenStorageKey = 'zeescents_token';
const String kAppDeepLinkScheme = 'medishop';
const String kPaymentReturnDeepLink = 'medishop://payment-return';
const String kStorefrontUrl = 'https://ecommerce-herbel.vercel.app';
