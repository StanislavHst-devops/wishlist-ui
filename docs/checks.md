# Перевірки конвеєра UI

## Блокування злиття (завдання 4)

1. Pull request зі свідомо зламаним кодом: червона перевірка, кнопка злиття заблокована.

   ![Злиття заблоковане](assets/01-blocked.jpg)

2. Журнал прогону з рядком помилки.

   ![Журнал помилки](assets/02-log.jpg)

3. Той самий pull request після виправлення: зелено, кнопка активна.

   ![Злиття дозволене](assets/03-green.jpg)

## Ефект кешу (завдання 5)

| Прогін | Час |
|---|---|
| Без кешу | 29 с |
| З кешем | 26 с |

### Без кешу

![UI: Lint, Type Check & Build without cache](assets/ui-ci-without-cache.jpg)

### З кешем

![UI: Lint, Type Check & Build with cache](assets/ui-ci-with-cache.jpg)

Час узято зі сторінки job'а `UI: Lint, Type Check & Build` у GitHub Actions. Кеш скоротив прогін лише на 3 с (≈10 %): `npm ci` займає близько 3 с в обох прогонах, бо залежностей небагато й вони швидко встановлюються навіть без кешу, а різниця між прогонами лежить у межах розкиду часу раннера (наприклад, `Checkout repository`: 5 с проти 1 с).

Деталі по кроках:

| Крок | Без кешу | З кешем |
|---|---|---|
| Setup Node.js with dependency cache | 7 с | 7 с |
| Install dependencies (clean install) | 3 с | 3 с |
| Run ESLint | 0 с | 0 с |
| Run TypeScript type check | 2 с | 3 с |
| Build production bundle | 3 с | 6 с |
| Upload build artifact | 2 с | 1 с |

Найдовший крок: **Setup Node.js with dependency cache** (7 с в обох прогонах).
