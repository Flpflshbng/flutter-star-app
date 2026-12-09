Órdenes en Terreno (app Flutter)

Cliente móvil en Flutter para una app de órdenes de trabajo e incidentes en terreno. Se conecta a un backend en Supabase con Row Level Security y control de acceso por roles.

Repositorio del backend: sql-supabase-kit (esquema PostgreSQL, políticas RLS, triggers y datos de prueba).

English version: README.md

Stack
Flutter (Dart SDK 3.2 o superior), Material 3
Supabase (supabase_flutter) para autenticación y datos
Riverpod (flutter_riverpod) para estado e inyección de dependencias
go_router para la navegación
flutter_dotenv para la configuración local
Estado

En desarrollo.

[x] Base de la app: tema Material 3, Riverpod, go_router
[x] Inicialización de Supabase desde la configuración del entorno
[ ] Autenticación con Supabase Auth
[ ] Lista y detalle de órdenes de trabajo
[ ] Comentarios y adjuntos
[ ] Panel del supervisor (función del backend get_dashboard_metrics)
Estructura del proyecto
text
lib/
  main.dart                      punto de entrada, ProviderScope, MaterialApp.router
  core/
    config/
      supabase_config.dart       carga el .env e inicializa Supabase
    router/
      app_router.dart            configuración de go_router (provider de Riverpod)

Las funciones nuevas se agregan como carpetas separadas dentro de lib/.

Cómo ejecutarla
Prepara el backend: ejecuta los archivos SQL de sql-supabase-kit en tu propio proyecto de Supabase, en orden (de 01_schema.sql a 04_seed.sql).
Clona este repositorio e instala las dependencias:
bash
git clone https://github.com/Flpflshbng/flutter-star-app.git
cd flutter-star-app
flutter pub get
Crea un archivo .env en la raíz del proyecto:
text
SUPABASE_URL=https://tu-proyecto.supabase.co
SUPABASE_PUBLISHABLE_KEY=tu-llave-publica

La app también acepta SUPABASE_ANON_KEY como nombre de la llave.

Ejecuta la app:
bash
flutter run

Si falta alguna variable, la app se detiene al iniciar con un mensaje de error claro.

Configuración y seguridad
El archivo .env no se sube al repositorio.
En la app va solo la llave pública (publishable o anon). Esa llave está pensada para ser pública. El acceso a los datos lo protege Row Level Security en la base de datos, no esconder la llave.
Nunca pongas la llave service_role en esta app ni en el .env.
Como el .env se empaqueta como asset de la app, todo lo que tenga dentro se puede leer desde la app compilada.
Autor

Felipe, desarrollador. Chile.
