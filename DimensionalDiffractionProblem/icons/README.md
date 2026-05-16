# Иконка приложения

В этой папке лежат файлы, относящиеся к иконке приложения:

| Файл | Назначение |
|---|---|
| `app_icon.svg` | Исходник иконки. Используется во время работы приложения (окна, taskbar) — подключён через Qt-ресурсы. |
| `app_icon.rc` | Windows resource script: сообщает компоновщику включить `app_icon.ico` как иконку `.exe`. |
| `app_icon.ico` | Должен быть сгенерирован вручную из `app_icon.svg` (см. ниже). В git **не коммитится** — это бинарный артефакт. |

CMake автоматически подхватит `app_icon.rc` в сборку, **только если** рядом лежит `app_icon.ico`. Без `.ico` сборка пройдёт без иконки `.exe` (runtime-иконка из SVG продолжит работать).

---

## Как сгенерировать `app_icon.ico` из `app_icon.svg`

`.ico` — мультиразмерный контейнер. Хороший формат включает изображения 16, 24, 32, 48, 64, 128, 256 px (256 — обязательно, его показывает Проводник в крупных значках).

### Вариант 1. ImageMagick (рекомендуется, локально)

Установка: <https://imagemagick.org/script/download.php#windows> (выбрать сборку с `legacy utilities`).

В PowerShell из папки `DimensionalDiffractionProblem/icons`:

```powershell
magick -background none -density 384 app_icon.svg `
    -define icon:auto-resize=256,128,64,48,32,24,16 `
    app_icon.ico
```

- `-background none` — сохраняет прозрачный фон SVG.
- `-density 384` — повышает DPI рендера, чтобы 256×256 получился чётким (Inkscape/librsvg внутри ImageMagick).
- `-define icon:auto-resize=...` — список размеров, которые попадут в `.ico`.

Если в выводе есть строки `delegate failed 'rsvg'`, доустановите librsvg или используйте Inkscape:

```powershell
magick -background none `
    "(" app_icon.svg -resize 256x256 ")" `
    "(" app_icon.svg -resize 128x128 ")" `
    "(" app_icon.svg -resize 64x64  ")" `
    "(" app_icon.svg -resize 48x48  ")" `
    "(" app_icon.svg -resize 32x32  ")" `
    "(" app_icon.svg -resize 16x16  ")" `
    app_icon.ico
```

### Вариант 2. Inkscape + ImageMagick

Если ImageMagick плохо рендерит SVG напрямую, экспортируйте PNG-ы через Inkscape, потом склейте:

```powershell
foreach ($s in 16,24,32,48,64,128,256) {
    inkscape app_icon.svg --export-type=png --export-filename="icon_$s.png" -w $s -h $s
}
magick icon_16.png icon_24.png icon_32.png icon_48.png icon_64.png icon_128.png icon_256.png app_icon.ico
Remove-Item icon_*.png
```

### Вариант 3. Онлайн-конвертер (быстро, без установки)

Если ImageMagick недоступен и иконка нужна одноразово — загрузите `app_icon.svg` в любой проверенный SVG→ICO конвертер (например, `icoconvert.com`, `realfavicongenerator.net`, `convertio.co`). Скачайте результат и положите как `app_icon.ico` в эту папку.

> ⚠ Минимальное требование: внутри `.ico` должен быть размер **256×256**, иначе Windows покажет размытый значок в крупных режимах Проводника.

---

## После генерации `.ico`

1. Положите `app_icon.ico` в эту папку (`DimensionalDiffractionProblem/icons/`).
2. Перегенерируйте CMake-кэш (в Visual Studio: *Project → Configure Cache* или удалите `out/build` и откройте проект заново).
3. Соберите Release-конфигурацию.
4. Откройте получившийся `DimensionalDiffractionProblem.exe` в Проводнике — у файла появится иконка.

> Чтобы Проводник обновил кэш миниатюр, иногда нужно очистить `iconcache` (Win+R → `ie4uinit.exe -show`) или просто перезайти в систему.
