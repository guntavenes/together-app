# together.

“Aşkımız, dünyamız.” / “Our love, our world.”

Together is a bilingual Flutter MVP for couples. It uses Material 3, Riverpod,
GoRouter and a feature-first structure. It currently starts in clearly labelled
**Demo Mode** so every screen can be evaluated without an external account.

## Included

- TR/EN onboarding, passwordless-email-ready sign in and partner pairing
- Home dashboard, day counter, next event and daily question
- Memory list/detail/create, shared calendar/create, answer privacy flow
- Profile, language and light/dark settings
- Loading, empty and error states plus form validation
- Repository boundary and a Supabase production adapter placeholder
- PostgreSQL schema, RLS, private Storage and atomic/rate-limited invite RPC

## Run demo

```sh
flutter pub get
flutter run
```

Choose **Demo ile devam et** and **Demo çiftiyle devam et**. Demo data is
in-memory and resets when the app restarts.

## Connect Supabase

1. Create a Supabase project and apply `supabase/migrations` in order.
2. In Auth, enable Email OTP/magic link and add redirect URLs:
   `together://login-callback` for mobile plus your development URL.
3. Start with public client values (never the service-role key):

```sh
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

For local development, copy `config/supabase.example.json` to the ignored
`config/supabase.json`, fill in the public values, then run:

```sh
flutter run --dart-define-from-file=config/supabase.json
```

4. Implement `SupabaseCoupleRepository`, switch `repositoryProvider` to it,
and add an auth-state redirect to the router. Scope reads through RLS; never
accept a client-provided `couple_id` as authorization.
5. Upload media only to the private `couple-media` bucket with paths shaped
`{couple_id}/{random_uuid}.{ext}` and use short-lived signed URLs.

The service-role key belongs only in a protected Edge Function secret. For
additional distributed rate limiting, put invite creation/consumption behind an
Edge Function with CAPTCHA/IP limits; the database RPC still performs the final
atomic membership check and consumption.

## Deep links

The custom scheme `together://login-callback` is registered for Android/iOS.
Add the same URL to Supabase Auth redirect allow-list. For verified HTTPS links,
host `apple-app-site-association` and `assetlinks.json`, then add iOS Associated
Domains and Android `autoVerify` intent filters for the production domain.

## Verification

```sh
flutter analyze
flutter test
flutter build apk --debug
```

## Production checklist

- Implement the live repository/auth redirect and generated ARB localization
- Add image picker/compression, upload progress, offline/retry and deletion UX
- Add push notifications, analytics/crash reporting with consent
- Review RLS in Supabase with two-user integration/adversarial tests
- Replace placeholder app icons/splash, configure signing and CI
