# Lab 6: UI з одного образу

UI збирається один раз. На старті контейнера `start-ui.sh` записує значення `API_BASE` у `/config.js` і підставляє `PORT` у конфігурацію Nginx. Сторінка завантажує `/config.js` перед кодом Vue, тому той самий digest образу можна використати для staging і production. В образі не потрібні адреси API або секрети. `config.js` віддається з `Cache-Control: no-store`, щоб браузер після зміни середовища не використовував стару адресу.

Nginx повертає `index.html` для маршрутів Vue, яких немає як файлів. Це дозволяє оновити `/login`, `/register`, `/my-wishlists` та `/wishlists/123` без 404. Контейнер слухає `0.0.0.0:$PORT`; якщо змінну не задано, порт дорівнює `10000`.

## Чому обрано цей варіант

Обидва середовища запускають буквально той самий образ, тому production не треба збирати повторно з іншою `VITE_API_BASE`. Плата за це рішення — невеликий файл `/config.js` і додатковий запит браузера перед запуском Vue. Правильність `API_BASE` залежить від налаштування PaaS під час розгортання. Для локальної розробки `public/config.js` містить адресу локального API; у контейнері її перезаписує змінна середовища.

## Локальна перевірка 7 грудня 2026 року

`npm run lint`, `npm run build` і `docker build -t wishlist-ui:lab06-runtime .` завершилися успішно. З **одного** локального image ID запущено два контейнери:

| Конфігурація | `API_BASE` | Перевірка |
| --- | --- | --- |
| staging | `https://wishlist-api-staging-3dvb.onrender.com` | `/config.js` містить цю адресу; `/`, `/login`, `/register`, `/wishlists/123` повернули HTTP 200 |
| production, лише локальна імітація | `https://prod-api.example.test` | `/config.js` містить іншу адресу і не містить staging URL; `/my-wishlists` повернув HTTP 200 |

Значення `PORT=12345` також перевірено окремим контейнером: `/login` повернув HTTP 200. Ці перевірки доводять поведінку образу локально; вони не є доказом розгортання production на PaaS. Реальні URL середовищ і digest GHCR потрібно додати після публікації образу та деплою.

Для повторення перевірки можна запустити:

```powershell
docker build -t wishlist-ui:lab06-runtime .
docker run --rm -d --name ui-stage -e API_BASE=https://wishlist-api-staging-3dvb.onrender.com -e PORT=10000 -p 18081:10000 wishlist-ui:lab06-runtime
Invoke-WebRequest http://localhost:18081/config.js
Invoke-WebRequest http://localhost:18081/login
docker stop ui-stage
```

CI збирає образ із зафіксованими базовими образами та публікує в GHCR лише SHA-тег після push у `main`. Під час PR образ збирається без публікації. У тегах немає `latest`.
