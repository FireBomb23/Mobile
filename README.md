# LAB CD

Aplicação Flutter para o portal LAB CD e API Django REST para autenticação,
dados do portal e ficheiros STL.

## Flutter

```powershell
flutter pub get
flutter test
flutter run --dart-define=LABCD_API_URL=http://10.0.2.2:8000/api
```

O cliente usa a API quando consegue autenticar e sincronizar. Se o backend não
estiver disponível, mantém o seed/demo local existente para desenvolvimento
offline. Em Android, `10.0.2.2` aponta para o host; em iOS/web use o endereço
acessível da máquina que executa o Django.

## Django

Consulte [backend/README.md](backend/README.md). O backend mantém o Django
admin, usa tokens DRF (`Authorization: Token ...`) e expõe login, logout,
utilizador atual, dashboard, bootstrap e CRUD autenticado para o portal.

Para desenvolvimento:

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# no .env: DATABASE_URL=sqlite:///db.sqlite3
python manage.py migrate
python manage.py runserver
```

Por defeito a configuração está preparada para PostgreSQL através de
`POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_HOST` e
`POSTGRES_PORT`. `CORS_ALLOWED_ORIGINS` deve conter origens explícitas em
produção; o modo `DEBUG` permite todas apenas para desenvolvimento local.
`MEDIA_ROOT` guarda uploads STL e estes são validados por extensão e limite de
100 MB.

## Frontend web

O frontend separado está em `frontend/`: `index.html` é a página pública
responsiva e `portal.html` é a área autenticada. O login usa a API Django e o
portal carrega trabalhos, pedidos, mensagens, notificações e ficheiros STL.

```powershell
cd frontend
python -m http.server 5500
```

Abrir `http://127.0.0.1:5500`. Por defeito a API é
`http://127.0.0.1:8000/api`; para alterar o endereço, definir
`window.LABCD_API_URL` antes dos scripts nas páginas.
