# iPhone Keyboard App - iOS er moto + Voice Typing
Latest iOS keyboard er moto dekhte, kintu extra mic button ache. Mic e chap dile voice bolle text hoye jabe.
## Ki ki ache
- QWERTY layout, iOS er moto key design, light/dark mode
- Shift / Caps Lock (double tap), Delete, Space, Return
- 123 numbers, #+= symbols
- Globe button diye keyboard change
- Haptic feedback, key press animation
- Voice Typing button - space er pashe
## Ki lagbe
1. Mac + Xcode - iPhone diye app banano jabe na, Mac lagbei
2. Xcode free, App Store e dite chaile Apple Developer account $99/year
3. Nijer iPhone e test korte free Apple ID diyei hobe
## iPhone e Keyboard Enable koro
1. Settings > General > Keyboard > Keyboards
2. Add New Keyboard > MyKeyboard
3. MyKeyboard e tap koro > Allow Full Access ON koro
4. Je kono app e keyboard kholo, globe button diye MyKeyboard e asho
5. Mic button chap dao, permission dao, kotha bolo
## Bangla Voice Typing
KeyboardViewController.swift e speechLocale = Locale(identifier: "bn-BD") koro.
