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

## Повторна локальна перевірка 8 грудня 2026 року

Із поточного HEAD PR #5 (`29700eb`) зібрано **один** локальний образ `sha256:cf7cd3d3c8babbe1e68ed83d9994c2b226bf8cd2997d5ece5ed55931002d3e57`. Два контейнери з цим самим image ID запущено з різними runtime параметрами: staging `API_BASE=https://wishlist-api-staging-3dvb.onrender.com`, `PORT=10000`; локальна імітація production `API_BASE=http://127.0.0.1:18083`, `PORT=12345`. Перевірено `/config.js`: адреси різні, production конфігурація не містить staging URL, заголовок `Cache-Control: no-store`. Прямі GET `/wishlists/123` у staging-контейнері й `/my-wishlists` у другому повернули HTTP 200 та HTML із коренем Vue. Це перевіряє fallback під час refresh, а не роботу сторінок із даними.

Мінімальна **читальна** перевірка зв'язку з реальним staging API: GET `/health` і `/wishlists` повернули HTTP 200; `/health` мав `status=healthy`, `redis=healthy`, а `/wishlists` — JSON-масив. Для обох запитів із `Origin: http://localhost:5174` API повернув `Access-Control-Allow-Origin: http://localhost:5174`. Вміст списку бажань не виводився. Разом із runtime `/config.js` це підтверджує адресу API й CORS для **локального** UI на `localhost:5174`; повний браузерний сценарій і хмарний UI ще не перевірені. Локальні контейнери після тесту зупинено.

## Підготовка двох Render Free Web Services

1. Після штатного злиття PR #5 перевірити зелений main CI й опублікований `ghcr.io/stanislavhst-devops/wishlist-ui:sha-<7 символів SHA>`; записати повний SHA і GHCR digest. На поточному `main` workflow ще не публікує образ, а PR-збірка не робить push. Видимість майбутнього UI-пакета зараз не підтверджена: наявний GitHub API доступ не має `read:packages`, тому відповіді `403`/`404` не доводять ні public, ні private.
2. Якщо пакет буде private, його **не потрібно відкривати** для Render. За [документацією Render](https://render.com/docs/deploying-an-image), у Workspace Settings → Container Registry Credentials додати GitHub Container Registry credential, що має право читати саме цей пакет; для GitHub потрібен personal access token **classic** із `read:packages` і правом читання пакета ([GitHub Docs](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)). Створення такого токена й передання його Render — окремий майбутній крок керування доступом; його тут не виконували. Токен не записувати в Git, CI output чи `DEPLOY.md`. Якщо пакет public, credential для pull не потрібен. Перед створенням сервісу перевірити, що Render успішно читає точний SHA-тег або digest.
3. У Render вибрати **New → Web Service → Existing Image**, той самий SHA-образ для двох окремих сервісів і план **Free** без платних опцій. Для staging задати `API_BASE=https://wishlist-api-staging-3dvb.onrender.com`, `PORT=10000`, health check path `/`; для production — фактичний URL production API в `API_BASE`, `PORT=10000`, path `/`. Тестовий `prod-api.example.test` і локальний `127.0.0.1:18083` у хмарі не використовувати. Обидва сервіси мають посилатися на **один GHCR digest**, без повторної збірки UI. Render image-backed services не мають автоматичного деплою після нового push: зміну SHA треба запускати окремо.
4. Коли Render видасть URL UI, додати **точний origin** staging UI до `ALLOWED_ORIGINS` staging API, а точний origin production UI — лише до production API; перевірити схему `https://`, host і відсутність зайвого `/` наприкінці. Поточна перевірка CORS охоплює тільки `http://localhost:5174`, не майбутні `onrender.com` адреси. Не ставити `*` для авторизованих браузерних запитів.
5. Критерії готовності кожного середовища: Render показує успішний deploy плану Free з потрібним SHA/digest; `/config.js` містить адресу **свого** API; `/` і refresh `/login` та `/wishlists/123` повертають UI без 404; GET API `/health` і `/wishlists` з origin фактичного UI повертають успіх і правильний CORS заголовок; браузерний запит із UI не має CORS помилки. Порівняти digest обох UI сервісів і записати їхні URL лише після реального деплою. До цього production UI та його інтеграція залишаються неперевіреними.
