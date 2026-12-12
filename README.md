![A.N.T.H.O.L.O.G.Y · Кооператив](brand/cover.png)

[Команда](https://github.com/A-N-T-H-O-L-O-G-Y-Team)　/　[Мастерская](https://github.com/A-N-T-H-O-L-O-G-Y-Team/anthology-modding)　/　[Обсуждения](https://github.com/A-N-T-H-O-L-O-G-Y-Team/anthology-modding/discussions)　/　[Сообщить об ошибке](https://github.com/A-N-T-H-O-L-O-G-Y-Team/anthology-modding/issues/new?template=bug.yml)

# A.N.T.H.O.L.O.G.Y Co-op

Адаптация [xrRazom](https://github.com/Riabkov/xray-monolith-xrRazom/tree/b3de534457a8bfd6af0f6659c4701e9981fd2d2d) для совместного прохождения. В ней есть отдельный запуск, настройки LAN и сценарии взаимодействия игроков.

| Раздел | Содержание |
| --- | --- |
| [Первый запуск](anthology/README_RU.txt) | Профиль MO2, создание сессии, подключение второго игрока |
| [Интеграция Anthology](anthology) | Сборка, упаковка, настройки и запуск |
| [Сетевой модуль](src/xrGame/xrRazom) | Исходники C++ и транспорт |
| [Lua](xrRazom/gamedata/scripts) | Обработчики событий и скрипты кооператива |

## Сборка LAN

Нужны Git, Python 3 с командой `py`, Visual Studio с C++ x64 и MSVC v143, Windows SDK и собранная для x64 библиотека [GameNetworkingSockets](https://github.com/ValveSoftware/GameNetworkingSockets/tree/v1.5.1). В PowerShell укажите путь к своей DLL.

```powershell
git clone --recurse-submodules https://github.com/A-N-T-H-O-L-O-G-Y-Team/anthology-coop.git
cd anthology-coop
.\anthology\Build.ps1 -GnsRuntime 'C:\SDK\GameNetworkingSockets.dll' -Output "$PWD\dist\Anthology-Coop.zip"
```

Сценарий использует `DX11-AVX` и `XrrLanOnly=true`, загружает заголовки GameNetworkingSockets и проверяет ревизию. При необходимости получает архив xAGNA и проверяет SHA-256. Версию Windows SDK можно передать параметром `-WindowsSdk`.

Для воспроизведения ошибки запишите версии сборки и модов у обоих игроков, роль каждого, первый момент расхождения и событие, которое его вызвало. Сохранения одиночной игры и этой ветки кооператива имеют разные форматы.

[Лицензия движка](License.txt) · [Авторы и сторонние компоненты](NOTICE.txt) · [Документация исходного проекта](UPSTREAM.md)
