# Learnora Firebase setup

Android দিয়ে শুরু করুন। Learnora-র package name `com.faiaz.learnora`।

1. [Firebase Console](https://console.firebase.google.com/) খুলে **Add project** চাপুন। Project name দিন **Learnora**। Google Analytics এই setup-এর জন্য optional।
2. Project overview থেকে **Add app → Android** নির্বাচন করুন। **Android package name**-এ ঠিক `com.faiaz.learnora` দিন এবং **Register app** চাপুন। FCM-এর জন্য এই ধাপে SHA-1 দেওয়ার দরকার নেই।
3. **Download google-services.json** চাপুন। ফাইলটি এই repo-র `android/app/google-services.json`-এ রাখুন অথবা আমাকে client config ফাইলটি দিন। একই নাম রাখুন। এই path Git-এ ignore করা আছে।
4. **Project settings → Cloud Messaging**-এ **Firebase Cloud Messaging API (V1)** enabled আছে কি না দেখুন। Project ID লিখে রাখুন।
5. Borno Code API server-এর operator-কে ওই Firebase project-এর জন্য server-side FCM setup করতে বলুন। তাদের API docs-এ `FCM_SERVICE_ACCOUNT_FILE` চাওয়া হয়েছে। API operator-ই তাদের server/secret manager-এ matching credentials এবং Firebase Cloud Messaging permission সেট করবেন। যদি আপনি server পরিচালনা না করেন, শুধু project বানিয়ে তাদের hosted server-এর credentials পরিবর্তন করা যাবে না। Project ID দিয়ে তাদের configuration বা supported Firebase project নিশ্চিত করুন।

আমাকে জানাবেন client config কোথায় রেখেছেন এবং backend operator matching Firebase project configure করেছেন কি না। Service-account JSON, private key বা APNs key chat, Flutter app কিংবা Git-এ রাখবেন না।

### Android-এ যাচাই

- Google Play services আছে এমন ফোন বা emulator-এ নতুন build চালান। ফোনে sign in করে **Notifications → Enable push notifications** চাপুন। Android permission চাইলে Allow দিন।
- API log-এ `PUT /me/device`-এর HTTP 204 দেখুন। এটি server registration-এর প্রমাণ। End-to-end delivery যাচাই করতে একই Firebase project-এ backend থেকে একটি আসল LMS notification trigger করুন।
- App সামনে থাকলে notification list ও unread badge refresh হয় কি না দেখুন। App background ও normally closed অবস্থায় system notification দেখুন এবং tap করলে Notifications খোলে কি না দেখুন। এরপর logout ও অন্য account-এ login করে আগের account-এর push আর আসে কি না যাচাই করুন। Android Settings থেকে force stop করলে app আবার খুলতে হয়।
- Permission deny, network disconnect, এবং retry path-ও যাচাই করুন। Firebase Console থেকে test message Android delivery পরীক্ষা করতে পারে, তবে Learnora backend থেকে delivery আলাদা করে যাচাই করুন।

### iOS পরে করতে হলে

একই Firebase project-এ Apple app হিসেবে bundle ID `com.faiaz.learnora` নিবন্ধন করুন। Project operator-কে Firebase-এ APNs authentication key configure করতে হবে। বর্তমান Firebase SDK-এর জন্য iOS deployment target 15। Xcode-এ Push Notifications capability, signing এবং Background Modes-এর Remote notifications লাগবে। iOS native wiring ও physical-device verification আলাদা করে করতে হবে।

[Firebase Flutter setup](https://firebase.google.com/docs/flutter/setup) · [FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started) · [Learnora API docs](https://jobs-task-api.bornocode.com/docs)
