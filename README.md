# Dune Billing (Flutter + Firebase)

## Flutter Web Deployment

Hosted using GitHub Pages.

## Setup
1. `flutter create .`        (adds android/ios/web/windows folders)
2. `flutter pub get`
3. Firebase console -> create project -> enable Cloud Firestore.
4. `dart pub global activate flutterfire_cli` then `flutterfire configure`
   (generates lib/firebase_options.dart)
5. In VS Code, launch **Dune Billing (Chrome - WebAssembly)** to run Chrome
   with Flutter's WebAssembly renderer. From a terminal use
   `flutter run -d chrome --wasm` (or run on an Android device).

## Publish as a GitHub Pages website
This project includes a GitHub Actions workflow that builds the Flutter web
app with the correct GitHub Pages URL path on pushes to `main` or `master`.

1. Create a GitHub repository and push this project to its `main` or `master`
   branch. This workspace currently has no Git repository or remote configured.
2. Before making the site public, enable Firebase Authentication and add
   restrictive Firestore security rules. The current billing app has no staff
   sign-in, and Firebase test-mode rules are not safe for a public website.
   Do not enable public deployment until access to customer and billing data
   is protected.
3. Add the GitHub Pages hostname (for example, `your-account.github.io`) to
   Firebase Authentication's authorized domains.
4. In GitHub, open **Settings > Pages** and set the source to **GitHub Actions**.
5. After Firebase access is secured, add the repository variable
   `PUBLIC_SITE_READY` with value `true` under **Settings > Secrets and
   variables > Actions > Variables**. This explicitly enables the deploy job.
   Until then, Actions only builds the site artifact and does not publish it.

The site URL is `https://your-account.github.io/repository-name/` for a project
repository, or `https://your-account.github.io/` for an account site.

## Sending invoices
In the web app, choose **Open WhatsApp Web & download PDF** or **Open WhatsApp
Web & download image** to open the chat for the customer's saved number and
download the invoice. Attach the downloaded file in the WhatsApp Web chat and
tap Send. WhatsApp Web does not allow an app to attach a local file through a
chat URL. On Android, the app opens WhatsApp with the PDF attached; select the
customer and tap Send.

Use **Share invoice as image** to render and share the first invoice page as a
PNG image instead of the PDF.

Android release builds: make sure android/app/src/main/AndroidManifest.xml has
`<uses-permission android:name="android.permission.INTERNET"/>`.

Windows + CMake 4 error: `set CMAKE_POLICY_VERSION_MINIMUM=3.5` (PowerShell:
`$env:CMAKE_POLICY_VERSION_MINIMUM="3.5"`), run `flutter clean`, then run again.

## Firestore layout
customers/{phone}                  name, nameLower, totalSpent, totalWeight, due, visits, lastVisit
customers/{phone}/bills/{INV-00001} full bill (items, offer, GST, payment ...)
offers/{id}
settings/shop      shop details, rate per kg, WhatsApp number, GST %
settings/counter   lastInvoice

## First History query
History without a phone filter uses a collection-group query. The first time it
shows an error with a link: open it and create the index (one click, ~1-2 minutes).
(or Firestore console -> Indexes -> Single field -> exemptions -> collection group
 "bills", field "createdAt", enable Ascending+Descending for Collection group.)

## Security rules (starter - add Firebase Auth before going live)
Test mode expires after 30 days. Add login and restrict to signed-in users.
"# dune_billing" 
