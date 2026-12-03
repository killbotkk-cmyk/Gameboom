# Сборка APK для Android

## 1. Подготовка Godot (на ПК)
- Godot 4.7-stable.
- Editor → Export → Install Android Build Template (сначала скачать Android export templates).
- Editor Settings → Export → Android: указать путь к **Java JDK 17** и **Android SDK**.
- Debug keystore можно оставить пустым — Godot создаст его сам при первом экспорте.

## 2. Что уже настроено в проекте
- `export_presets.cfg` — пресет **Android**, arm64-v8a, package `com.nucleardronesim.game`, landscape, immersive mode.
- Mobile renderer и touch-эмуляция включены в `project.godot`.

## 3. Экспорт
В редакторе: **Project → Export → Android → Export Project**, выбрать `build/NuclearDroneSim.apk`.

Или из консоли:
```
mkdir -p build
godot --headless --path . --export-debug "Android" build/NuclearDroneSim.apk
```

Для Play Store нужен release-keystore (поле Keystore / Release в пресете) и `--export-release`, плюс Gradle-сборка AAB.

## 4. Сборка APK без Godot на устройстве (облако)
В архиве есть `.github/workflows/build_android.yml`. Если залить проект на GitHub:
1. Создать репозиторий и загрузить содержимое папки `NuclearDroneSim`.
2. Зайти во вкладку **Actions** → **Build Android APK** → **Run workflow**.
3. После завершения скачать артефакт **NuclearDroneSim-APK** — внутри будет `NuclearDroneSim.apk`.

Workflow сам скачивает Godot 4.7 и шаблоны экспорта, ставит JDK 17 и Android SDK, подписывает APK debug-ключом. Сборка бесплатная для публичных репозиториев. После установки APK на телефон включи «Неизвестные источники».
