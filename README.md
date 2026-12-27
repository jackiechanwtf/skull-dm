# SKULL DM

Roblox-шутер. Код лежит здесь (GitHub + Rojo), карта и настройки плейса лежат в файле плейса.

## Что где

| Папка | Куда попадает в Studio |
| --- | --- |
| `src/client` | StarterPlayer → StarterPlayerScripts → SkullDM |
| `src/server` | ServerScriptService → SkullDM |
| `src/shared` | ReplicatedStorage → SkullDM |
| `place/SkullDM.rbxl` | копия всего плейса (карта, свет, настройки) для локальной работы |

`*.server.luau` это Script, `*.client.luau` это LocalScript, остальные `*.luau` это ModuleScript.
Rojo трогает только три папки SkullDM. Карту и всё остальное он не меняет.

## Установка (один раз, каждому)

1. Поставить [GitHub Desktop](https://desktop.github.com) и войти в свой GitHub.
2. File → Clone repository → выбрать этот репозиторий. Папку указать `C:\SkullDM`, **не внутри OneDrive**.
3. Запустить `setup.bat` из этой папки: он скачает Rojo и поставит плагин в Studio.
4. Перезапустить Roblox Studio.
5. По желанию: [VS Code](https://code.visualstudio.com), чтобы редактировать код.

## Обычный рабочий день

1. GitHub Desktop: **Fetch origin** → **Pull**.
2. Открыть в Studio файл `place/SkullDM.rbxl` (это твоя личная копия).
3. Запустить `serve.bat`, окно не закрывать.
4. В Studio: Plugins → Rojo → **Connect** → проверить список изменений → Accept.
5. Править файлы в `src/` (VS Code). Изменения сами появляются в Studio. Проверять кнопкой Play.
6. GitHub Desktop: написать, что сделано → **Commit to main** → **Push origin**.

## Как выложить в настоящую игру (делает один человек, владелец)

1. Pull в GitHub Desktop.
2. Открыть в Studio настоящую игру **Extraction** (из Roblox, не файл).
3. `serve.bat` → Plugins → Rojo → Connect. В списке должны быть только изменения скриптов, без удалений карты. Accept.
4. Проверить Play, потом File → Save to Roblox. Publish только когда готовы показать игрокам.

## Правила, чтобы ничего не потерять

- Код править **только в файлах**. Правки скриптов прямо в Studio Rojo затрёт.
- Вдвоём **не подключать Rojo к одному и тому же Team Create** плейсу: будете переписывать друг друга. Каждый работает в своей локальной копии.
- Не править один и тот же файл одновременно. Перед началом всегда Pull, изменения отправлять маленькими порциями.
- Карту Rojo не синхронизирует. Карту меняет кто-то один в настоящей игре, потом File → Save to File поверх `place/SkullDM.rbxl`, commit и push.

## Если что-то не так

- **Rojo не подключается или ругается на версию:** удалить `tools/` и ещё раз запустить `setup.bat`. Если стоял старый плагин Rojo из Creator Store, отключить его.
- **В локальной копии не играют звуки** (вероятно у друга): звуки загружены на аккаунт владельца игры. Ему нужно дать другу доступ к этим аудио.
- **В локальной копии не сохраняется прогресс:** это нормально, DataStore работает только в опубликованной игре.
