# NULL RUNNER: SHIFT

Мобильный 3D action-runner на **Godot 4.3 (GDScript, Mobile Renderer)** для Android (горизонтальная ориентация).

## Архитектура проекта

Проект разделён на независимые модули (в соответствии с этапами Stage 1–6):

- `scripts/core/game_constants.gd` — общие метрики коридора, enum'ы поверхностей/биомов/препятствий, каталог обликов.
- `scripts/core/gravity_system.gd` — физическая система переключения гравитации (Пол / Правая стена / Потолок / Левая стена + поддержка наклонных нормалей). Перемещает игрока по плавной дуге, а не просто вращает камеру.
- `scripts/player/player_controller.gd` — футуристический герой с энергетическим ядром, крыльями, процедурной анимацией бега/смены гравитации, частицами следа и энергетическим импульсом (`NULL BREAKER`).
- `scripts/camera/camera_controller.gd` — 3D chase-камера с плавным выравниванием вверх, динамическим FOV от скорости и camera shake.
- `scripts/enemy/the_null_ai.gd` — активный преследователь **THE NULL**: тёмная геометрическая структура с фиолетовыми трещинами, вращающимися фрагментами, телеграфируемыми атаками и разрушением чанков позади игрока.
- `scripts/world/biome_manager.gd` — 5 биомов (`FRACTURE CITY`, `VOID SPACE`, `NEON LABYRINTH`, `COLLAPSE ZONE`, `THE CORE`).
- `scripts/world/obstacle_system.gd` — 9 типов препятствий (разрушающиеся платформы, вращающиеся балки, лазерные барьеры, энергетические стены, движущиеся блоки, пространственные разрывы, ловушки с задержкой, исчезающие мосты, энергетические волны).
- `scripts/world/collectible_system.gd` — энергетические кристаллы, редкие артефакты и `NULL BREAKER`.
- `scripts/world/level_generator.gd` — процедурный генератор чанков с **валидатором проходимости (`validate_chunk_passability`)**: гарантирует минимум 1 свободный маршрут не далее 1 сдвига гравитации от предыдущего выхода.
- `scripts/systems/scoring_system.gd` — очки, комбо, множитель до `x8`, Near Miss и бонусы.
- `scripts/systems/save_system.gd` — локальное сохранение JSON (`user://null_runner_shift_save.json`): рекорды, облики, достижения, ежедневные задания и настройки качества.
- `scripts/systems/audio_manager.gd` — процедурный синтез SFX (работает сразу без внешних файлов) с поддержкой замены на реальные `.ogg` в `res://audio/`.
- `scripts/systems/game_manager.gd` — машина состояний и корректная пауза при сворачивании на Android.
- `scripts/ui/hud_controller.gd` и `scripts/ui/menu_controller.gd` — главное меню поверх живой 3D-сцены и мобильный Landscape HUD.
- `shaders/` — `null_void.gdshader`, `neon_surface.gdshader`, `energy_core.gdshader`.
- `tests/test_suite.gd` — headless-тесты физики гравитации, проходимости 500 чанков и циклов биомов.
- `.github/workflows/android_build.yml` — CI/CD GitHub Actions для проверки и экспорта APK / AAB.

## Управление

- **Android / Touch:** `< SHIFT` (влево), `SHIFT >` (вправо), `PULSE / BREAKER`.
- **Клавиатура (ПК):** `A` / `Left` — влево, `D` / `Right` — вправо, `Space` — импульс / `NULL BREAKER`, `Esc` — пауза.

## Локальный запуск и сборка Android

1. Установите **Godot 4.3 Stable** и **Export Templates**.
2. Откройте `project.godot` в Godot Editor.
3. Установите **Android SDK (API 34)** и **OpenJDK 17**, укажите пути в `Editor Settings → Export → Android`.
4. Запустите тесты в терминале:
   ```bash
   python3 scripts/ci/validate_project.py
   godot4 --headless --path . --script res://tests/test_suite.gd
   ```
5. Экспорт APK / AAB:
   ```bash
   godot4 --headless --export-debug "Android Debug APK" build/android/null_runner_shift_debug.apk
   godot4 --headless --export-release "Android Release AAB" build/android/null_runner_shift_release.aab
   ```

## GitHub Secrets для подписанного Release AAB

Секреты **не хранятся** в репозитории. В настройках GitHub (`Settings → Secrets and variables → Actions`) добавьте:
- `ANDROID_KEYSTORE_BASE64` — keystore в формате Base64.
- `ANDROID_KEYSTORE_ALIAS` — alias ключа.
- `ANDROID_KEYSTORE_PASSWORD` — пароль хранилища/ключа.

## Честный отчёт о проверке

- **Реализовано и проверено в среде:** полная модульная структура Godot 4.3 (Stage 1–6), проверка всех `res://` ссылок, баланс синтаксиса GDScript, проверка отсутствия ключей, чистая история Git-коммитов по этапам (`Stage 1` … `Stage 6`).
- **Требует локального запуска / GitHub Actions:** в данной песочнице не установлены бинарник `godot4` и `Android SDK`, поэтому непосредственная компиляция APK/AAB, прогон headless `test_suite.gd` в движке и замер реальных 60 FPS на физическом Android-устройстве должны выполняться через локальный Godot 4.3 или приложенный workflow GitHub Actions.
- **Ограничения первой версии:** 3D-геометрия героя, THE NULL и биомов собрана процедурно из оптимизированных примитивов и кастомных шейдеров (без внешних `.glb`-моделей), а звук использует процедурный WAV-синтезатор до добавления авторских `.ogg` треков.
