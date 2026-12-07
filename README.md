# Bird4Static
Здесь выложены файлы для работы bird с сервисами antifilter.download, antifilter.network и re:filter

Есть 3 режима работы - скачивание файла с нужного сервиса, установка бгп соединения с одним из сервисов, и работа только с пользовательскими файлами

Есть возможность настройки с одним впн, так и с двумя (один основной, второй резервный + пользовательское перенаправление в определенный)

Предназначено для роутеров Keenetic с установленным на них entware, а так же для любой системы с opkg пакетами, и у которых система расположена в каталоге */opt/

## IPv6

Скрипты умеют строить IPv6-маршруты в тех же пользовательских списках (`user-*.list`). Для этого нужен `iprange` версии 2.0 и новее, собранный с поддержкой IPv6 (проверка: `iprange --has-ipv6`), и включённый в ядре IPv6. В фиде Entware `rtndev` уже есть `iprange` 2.1.1; если `opkg install iprange` ставит старую 1.0.4, установите новый пакет из этого фида вручную.

- IPv6-адреса, CIDR, диапазоны и домены (по AAAA-записям) можно писать в те же файлы, что и IPv4;
- при указании AS-номера скрипт получает и IPv4-, и IPv6-префиксы из RIPE, RouteViews и RADB;
- для IPv6 создаются отдельные списки `/opt/etc/bird6-*.list`, таблицы BIRD `route6_*` и ядерные таблицы `2020`-`2022` с правилами `ip -6 rule`;
- в BGP-режиме в BIRD добавляется IPv6-канал (AFI/SAFI ipv6 unicast). Сервис antifilter.network поддерживает IPv6, antifilter.download может не поддерживать;
- отключить генерацию IPv6-маршрутов можно, раскомментировав `IPV6=0` в `scripts/add-bird4_routes.sh` (по умолчанию поддержка определяется автоматически).

Если провайдер задан IPv4-шлюзом (переменная `ISP`), IPv6-маршруты для `user-isp.list` не создаются: для IPv6 нужно указывать имя интерфейса или IPv6-шлюз.

## Установка
1) Зайти по ssh в среду entware

2) Выполнить:
    ```bash
    opkg install git git-http
    git clone https://github.com/DennoN-RUS/Bird4Static.git
    chmod +x ./Bird4Static/*.sh
    ./Bird4Static/install.sh 
    ```
    Далее выбирать нужные параметры.

Более подробная инструкция установки и описание [тут](https://github.com/DennoN-RUS/Bird4Static/wiki/Установка)

---
Веб-интерфейс: [web4static](https://github.com/spatiumstas/web4static)

Канал в телеграме: [тут](https://t.me/bird4static)

Чат в телеграме: [тут](https://t.me/bird4static_chat)

Поддержать проект можно через [yoomoney](https://yoomoney.ru/to/41001872039390) и [cloudtips](https://pay.cloudtips.ru/p/76ea7dde)
