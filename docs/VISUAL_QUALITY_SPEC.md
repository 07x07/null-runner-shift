# NULL RUNNER: SHIFT — Visual Quality & Asset Requirements Specification

Данный документ фиксирует финальные художественные и технические требования к графике проекта и **честный статус** всех игровых ассетов.

## Текущий статус ассетов (честный учёт)

| Категория | Требуемый формат (Stage 4) | Текущий статус в репозитории | Целевой этап замены |
| :--- | :--- | :--- | :--- |
| Главный герой | `res://assets/models/hero.glb` (rigged + PBR) | Процедурная заглушка (примитивы в `player_controller.gd`) | Stage 4 |
| Скелетные анимации героя | `AnimationTree` / `AnimationPlayer` (8 состояний: `Idle`, `Running`, `Jumping`, `Gravity Shift`, `Falling`, `Landing`, `Collision`, `Death`) | Процедурное покачивание ног/крыльев | Stage 4 |
| THE NULL | `res://assets/models/the_null.glb` (PBR + разрушение) | Процедурная заглушка (`BoxMesh` + осколки + `null_void.gdshader`) | Stage 4 |
| Модули окружения (5 биомов) | `res://assets/env/<biome>/*.glb` (модульные мосты, башни, арки, разрывы) | Процедурные слэбы, башни и кольца (`level_generator.gd`) | Stage 4 |
| Препятствия и ловушки | `res://assets/obstacles/*.glb` (9 типов) | Процедурные примитивы (`obstacle_system.gd`) | Stage 4 |
| Энергетические объекты | `res://assets/pickups/*.glb` (кристалл, артефакт, NULL BREAKER) | Процедурные примитивы (`collectible_system.gd`) | Stage 4 |
| PBR-текстуры | Albedo, Normal, Roughness, Metallic, Emission (ETC2 / ASTC) | Процедурные шейдеры (`neon_surface.gdshader`, `null_void.gdshader`, `energy_core.gdshader`) | Stage 4–5 |
| Аудио | Лицензированные/оригинальные `.ogg` в `res://audio/` | Процедурный синтез WAV (`audio_manager.gd`) | Stage 5 |

## Правило перехода между этапами

- **Stage 1–3:** Проверка механик, физики смены гравитации, генератора проходимости и первой успешной сборки APK через GitHub Actions.
- **Stage 4:** Интеграция реальных `GLB/GLTF`, PBR-текстур, скелетной анимации и модульных биомов.
- **Stage 5:** Профилирование на Android (60 FPS, draw calls, LOD, Frustum Culling, ETC2/ASTC, профили LOW/MEDIUM/HIGH).
- **Stage 6:** Финальный QA, релизные APK и AAB.

**Переход к следующему этапу выполняется только после явного подтверждения владельца проекта.**
