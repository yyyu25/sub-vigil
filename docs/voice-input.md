# Voice input

Use an Android phone with a speech recognition service installed. Recognition
uses the device's speech language and may need an internet connection.
SubVigil does not store audio or send it to Firebase.

1. Open **Add Item**, tap the microphone, then **Start listening**. Allow Android
   microphone permission. Opening the sheet alone does not request permission.
2. Say a short service name, such as “Amazon Fresh”. Wait for the result or tap
   **Stop and review**. Correct the text, then tap **Use this name**. Only the
   name changes; billing fields and saving remain manual.
3. Check **Dismiss**, **Type instead**, **Try again**, and leaving the app while
   listening. Recording should stop; dismissing should preserve the old name.
4. Deny microphone permission or disconnect an online speech service. The sheet
   should explain the problem and still allow typing. After a denial, permission
   can be enabled in Android Settings. Settings → Voice & Privacy can also
   disable the voice button.

Widget tests use fake speech results. Check real spoken recognition on a phone
before the class demonstration; emulator speech engines can be unavailable.
