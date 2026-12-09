# Flutter Field Work Orders (`flutter-star-app`)

Aplicación móvil/web desarrollada en **Flutter** conectada a **Supabase** (PostgreSQL, Auth, Row Level Security, RPC y Realtime) para la gestión de órdenes de trabajo e incidencias en terreno. Forma parte de un portafolio de dos repositorios junto a [`sql-supabase-kit`](https://github.com/Flpflshbng/sql-supabase-kit)[cite: 1].

## Arquitectura y características principales

* **Autenticación y guardas de ruta (`flutter_riverpod` + `go_router`):** Navegación reactiva según el estado de sesión, redirigiendo usuarios no autenticados a `/login` y cargando el perfil desde `profiles` con contexto de rol (`supervisor` vs. `tecnico`).
* **Dashboard de métricas en servidor (`RPC`):** Consulta `get_dashboard_metrics()` mediante Supabase RPC (`SECURITY INVOKER`), asegurando que los indicadores respeten automáticamente las políticas RLS del usuario autenticado[cite: 1].
* **Gestión de órdenes con RLS:** Listado de órdenes visibles con filtrado por estado (`open`, `in_progress`, `resolved`, `closed`), búsqueda rápida, badges semánticos de prioridad y estado, creación de órdenes (`created_by` vinculado a `auth.uid()`) y actualización de estados con marcas de tiempo gestionadas en base de datos[cite: 1].
* **Detalle de orden y bitácora en tiempo real (`/orders/:id`):** Muestra los metadatos completos de la orden, nombres legibles de autores desde `profiles`, metadatos de adjuntos (`order_attachments`) y flujo de comentarios en vivo (`order_comments`)[cite: 1].

## Estructura del proyecto

```text
lib/
├── core/
│   ├── config/        # Inicialización de Supabase y variables de entorno
│   └── router/        # Configuración de GoRouter y guardas de sesión
└── features/
    ├── auth/          # Repositorio de autenticación, perfil y pantalla de login
    └── orders/        # Modelos, repositorio, dashboard, listado y detalle en tiempo real
Configuración del entorno
Crea un archivo .env en la raíz del proyecto (no se versiona en Git) tomando como referencia .env.example:

Fragmento de código
SUPABASE_URL=https://<tu-proyecto>.supabase.co
SUPABASE_ANON_KEY=<tu-anon-public-key>
Nota de seguridad: Utiliza únicamente la clave anon / pública en el cliente Flutter; la seguridad de acceso a datos se resuelve mediante políticas Row Level Security (RLS) en PostgreSQL.
