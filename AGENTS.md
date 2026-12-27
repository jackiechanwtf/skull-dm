# Правила для ИИ-помощников (Codex, Claude). Читать перед любой задачей

Проект: SKULL DM, шутер в Roblox. Два человека, у каждого свой ИИ. Один работает через Codex, другой через Claude.

## Жёсткие правила

1. Начинай со свежего `main`.
2. Своя ветка: Codex `astra/<задача>`, Claude `claude/<задача>`. В `main` только через Pull Request. Force-push и переписывание истории запрещены.
3. Один Pull Request это одна задача. Не переформатируй и не переписывай файлы целиком без нужды.
4. Перед слиянием подтяни `main`. Конфликт решай так, чтобы изменения второго человека не пропали. Не уверен, спроси человека.
5. Настоящую игру в Roblox не трогать и не публиковать. Это делает только Claude владельца репозитория и только после его явного «да».
6. Баланс, экономику и удаление контента меняй только по прямой просьбе человека.
7. В интерфейсе игры только английский текст. Комментарии в коде можно по-русски.
8. Не клади в репозиторий пароли, ключи и токены.
9. В описании Pull Request простыми словами: что изменено, что проверено, что может сломаться.

## Codex: как начать

```sh
sh scripts/setup-linux.sh                  # ставит tools/rojo и tools/lune (нужен доступ к github.com)
tools/lune run scripts/build.luau --check  # сборка и проверки, обязательно перед Pull Request
```

Если в среде нет сети, добавь `sh scripts/setup-linux.sh` в setup script окружения Codex.
`--check` проверяет синтаксис всех скриптов, целость файлов карты и уникальные номера ящиков.
Игру он не запускает. В Pull Request честно пиши, что в Roblox изменение не проверялось, если это так.

## Что где лежит

| Путь | Что это |
| --- | --- |
| `src/client`, `src/server`, `src/shared` | код (как он попадает в Studio: `default.project.json`) |
| `map/<Район>.rbxmx` | карта, по файлу на район |
| `place/base.rbxl` | свет и настройки плейса без кода и карты. Меняет только владелец |
| `scripts/` | сборка и экспорт карты |

Интерфейс целиком создаётся кодом, отдельных файлов интерфейса и моделей оружия в проекте нет:

| Часть игры | Файлы в `src/client` |
| --- | --- |
| Интерфейс | Hud, Menu, MenuMeta, MenuWardrobe, Armory, Canvas, Touch, Marks, MinimapData |
| Оружие и бой | Weapon, Arsenal, Arms, Guns, Mods, Projectiles, Stance, Flash, Utility, Rules |
| Движение | Player, Wall, World, Input, Map |
| Внешний вид | Skins, Wardrobe, Costumes, Cases, Previews, HeadFx, Stickman, Node, Ghosts, Fx |
| Звук | Audio, Sounds, SoundAtlas, SoundClassic |
| Сеть и матч | Online, Others, Crates, Skulls, Finale, а также `src/server` и `src/shared/Net` |

`Arsenal`, `Mods`, `Rules`, `Map`, `World` читают и клиент, и сервер.
Меняешь сообщение между клиентом и сервером: обе стороны в одном Pull Request.

## Карта

- Один район в один момент меняет только один человек. Перед началом спроси, не занят ли он. В названии Pull Request пиши `map: Bank`.
- Файлы `.rbxmx` не сливаются построчно. При конфликте возьми версию из `main`
  (`git checkout origin/main -- map/Bank.rbxmx`) и сделай свою правку заново.
- Менять карту из кода можно так (пример скрипта для `tools/lune run`):

```lua
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local roots = roblox.deserializeModel(fs.readFile("map/Bank.rbxmx"))
-- roots[1] это район Bank, меняй его детей
fs.writeFile("map/Bank.rbxmx", roblox.serializeModel(roots, true))
```

- Новый район: папка с уникальным латинским названием внутри Workspace.Map, затем `export-map.bat`.
- Масштаб: игровая логика считает в метрах, 1 метр это `Mathx.S` стадов.
