# Authentication UI

Implemented the Figma authentication screens (A01-A06), splitting password recovery and the reset-code form into separate steps. The existing email/password authentication remains connected to `AuthBloc`. Session initialization shows the branded splash; session invalidation presents the re-authentication form. Secure storage and network behavior are unchanged.

Registration is student-only. The registration and password recovery forms have local validation; API operations will be connected in the API phase. Submit shows an explicit notice while these operations are unconnected, never a simulated server success. The forgot-password form offers an existing-code route to the reset screen without claiming an email was sent. Google sign-in is omitted until provider configuration is verified. The access-denied screen is available to future protected routes; it does not grant or change permissions.

## Run and verify

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Review the actual app from the splash/login screen. Open registration from the login page, or open forgot password and enter a valid email, then choose **I already have a reset code**. The reset form uses a single six-digit input with paste/autofill support. No preview entry point or role bypass is shipped. Testing uses actual app routes and mock secure storage without sending live requests. Login with documented demo accounts to reach the role shell.
