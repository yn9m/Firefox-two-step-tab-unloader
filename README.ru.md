# Firefox Two-Step Tab Unloader

[English](README.md) · **Русский**

Простой и лаконичный скрипт, который переопределяет поведение средней кнопки мыши при нажатии на вкладку.
С этим модулем можно оставлять все ваши любимые и важные вкладки на виду, не расходуя лишнюю оперативную память.

Стандартное решение требует целых 2! (о ужас) клика мышкой и её перемещение.
Анлоадер требует 1 клик и никаких лищних движений:
- Средний клик по загруженной вкладке **выгружает** её.
- Средний клик по выгруженной вкладке **закрывает** её.
ИЛИ
- Левый клик по выгруженной вкладке **открывает** её заново.

Работает с обычными и закреплёнными вкладками.

## Требования

Нужен Firefox-based браузер с опцией **Unload Tab** / **Выгрузить вкладку** в контекстном меню вкладки. Проверено в LibreWolf и Zen.

Скрипт загружается через AutoConfig с привилегиями браузера и действует во всех профилях этой установки. Штатные настройки LibreWolf и локальный файл переопределений по-прежнему загружаются в песочнице AutoConfig. [Документация Mozilla по AutoConfig](https://support.mozilla.org/en-US/kb/customizing-firefox-using-autoconfig)

## Установка

Закройте браузер и запустите подходящий установщик из папки проекта.
Если у вас несколько копий браузера или он установлен в нестандартном месте, укажите путь к нужной копии.

| Браузер | Windows | Linux и macOS |
| --- | --- | --- |
| Firefox | `install-firefox.ps1` | `install-firefox.sh` |
| LibreWolf | `install-librewolf.ps1` | `install-librewolf.sh` |
| Zen | `install-zen.ps1` | `install-zen.sh` |

### Windows

```powershell
.\install-firefox.ps1
# Пример с явным путём к браузеру
.\install-librewolf.ps1 -BrowserDir 'C:\Program Files\LibreWolf'
```

Если PowerShell блокирует запуск скрипта, задайте политику `RemoteSigned` для этого запуска.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install-zen.ps1
```

### Linux

```sh
sh install-firefox.sh
# Пример для системной установки
sudo sh install-firefox.sh /usr/lib/firefox
```

Если браузер распакован из архива, укажите папку с исполняемым файлом и `omni.ja`. Используйте `sudo`, если для записи в неё нужны права root. Установщик не поддерживает пакеты Snap, Flatpak, Nix и AppImage.

### macOS

```sh
sh install-firefox.sh '/Applications/Firefox.app'
sh install-librewolf.sh '/Applications/LibreWolf.app'
sh install-zen.sh '/Applications/Zen.app'
```

Если для записи в пакет приложения нужны права администратора, запустите команду с `sudo`.

Когда установщик завершит работу, запустите браузер. При повторной установке совпадающие файлы пропускаются, а заменяемые сохраняются в `two-step-tab-unloader.backup.*`. Если обновление браузера удалит файлы скрипта, запустите установщик снова.

Если установщик найдёт стороннюю конфигурацию AutoConfig, он покажет путь к конфликтующему файлу и завершит работу.

### Установка вручную

1. Закройте браузер.
2. Откройте папку установки. На macOS откройте `Contents/Resources` внутри пакета `.app`.
3. Сохраните копии файлов, которые собираетесь заменить. Если вы уже используете сторонний AutoConfig, сначала объедините его со скриптом.
4. Скопируйте `autoconfig/middle-click-unload.cfg` в папку установки.
5. Скопируйте `autoconfig/middle-click-unload.js` в подпапку `defaults/pref/`. При необходимости создайте её. Сохраните окончания строк LF в файле `.js`.
6. Запустите браузер.

## Удаление

Закройте браузер и удалите `middle-click-unload.cfg` и `defaults/pref/middle-click-unload.js` из папки установки. На macOS оба пути отсчитываются от `Contents/Resources`. Для временного отключения переименуйте файл `.js` в `middle-click-unload.disabled`.

## Лицензия

Лицензия GPL-3.0-or-later.
Основан на `middle-click-unload` автора tom-tour. [Текст лицензии](LICENSE) · [Исходный проект](https://github.com/tom-tour/middle-click-unload)
