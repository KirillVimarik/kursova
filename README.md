# Airport Dispatch DB

Інформаційна система підтримки роботи диспетчерської служби аеропорту.
Курсова робота, 2026 рік.

## Стек

| Рівень | Технологія |
|---|---|
| СУБД | MySQL 8.0 |
| Моделювання БД | DBeaver (ER-діаграма) |
| Backend | Python 3.12, Flask, PyMySQL |
| Frontend | HTML, CSS, vanilla JS |
| Контейнеризація | Docker, docker-compose |

## Запуск

```bash
# 1. клонувати
git clone <repo>
cd airport-dispatch-db

# 2. запустити усе стеком
docker compose up --build

# 3. відкрити у браузері
#    веб-застосунок: http://localhost:8080
#    MySQL: localhost:3307  (користувач app / пароль app_pass)
```

БД автоматично ініціалізується скриптом `db/init.sql` з тестовими даними.

## Підключення DBeaver

- Host: `localhost`
- Port: `3307`
- Database: `airport_dispatch`
- User: `app`  Password: `app_pass`

У DBeaver: «ER Diagram → Create new diagram from schema» для перегляду ER.

## Структура

```
airport-dispatch-db/
├── docker-compose.yml       # Контейнер MySQL + web-app
├── Dockerfile               # Образ Flask-додатку
├── requirements.txt
├── db/
│   └── init.sql             # Схема + заповнення + VIEW + процедури + тригери
└── app/
    ├── app.py               # Flask entry point
    ├── config.py            # Налаштування з .env
    ├── db.py                # PyMySQL-обгортка
    ├── routes/              # Blueprint-и
    │   ├── flights.py
    │   ├── aircraft.py
    │   ├── crew.py
    │   ├── gates.py
    │   └── reports.py
    ├── templates/           # Jinja2-шаблони
    └── static/              # CSS + JS
```

## Основні таблиці

- `airline`, `airport`, `aircraft`
- `flight`, `flight_crew`, `crew`, `passenger`, `booking`
- `gate`, `runway`
- `dispatcher`, `dispatcher_log`
- `weather`

Детальний опис — у звіті (`docs/coursework.docx`).
