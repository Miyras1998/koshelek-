# Бир миллион ҳәмиян

Кирим ҳәм шығынды есапқа алыў қосымшасы (Flutter, Android биринши).
Дерек телефонның ишинде (SQLite) сақланады, интернет ҳәм регистрация керек емес.

## Папкалар

- `lib/core` — түслер, форматлаў, календарь есаплаўлары
- `lib/domain` — `Entry`, қалдық/айлық есаплаўлар, үлги дерек (debug)
- `lib/data` — `EntryRepository` интерфейси ҳәм SQLite иске асырыўы
- `lib/ui` — экранлар (`screens`), ортақ виджетлер (`widgets`), Riverpod providerлер

## Биринши рет иске түсириў

Бул папкада Android папкасы жоқ, оны Flutter өзи жаратады:

```bash
flutter create --platforms=android,ios --org uz.hamiyan --project-name bir_million_hamiyan .
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter create .` бар файллардың үстине жазбайды (`lib/`, `test/`, `pubspec.yaml` сақланады).
Егер ол `test/widget_test.dart` жаратса, оны өширип таслаң.

Қосымша атын өзгертиў: `android/app/src/main/AndroidManifest.xml` ишинде
`android:label="Бир миллион ҳәмиян"`.

## APK шығарыў

```bash
flutter build apk --release
```

Файл: `build/app/outputs/flutter-apk/app-release.apk`

## Debug үлги дерек

Debug режиминде басты бет төменинде «Үлги дерек қосыў (debug)» тийкси шығады
(Ноябрь 2026 макети). Release нусқада бул тийкс жоқ.

## Кейин резерв нусқа қосыў

Дерекке барлық қатнаў `EntryRepository` арқалы. Firebase яки Supabase ушын
жаңа класс жазып, `lib/main.dart` ишинде `SqliteEntryRepository` орнына қойсаңыз болады.
