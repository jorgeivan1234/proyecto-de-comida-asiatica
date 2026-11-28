# Guía técnica del Portal Comercial

**Proyecto:** tienda B2C de comida asiática  
**Actualizado:** 27 de noviembre de 2026  
**Audiencia:** equipo de desarrollo, equipo de exposición y mantenimiento

> Esta guía describe el código que existe en el repositorio. No incluye contraseñas, tokens, claves privadas ni valores de secretos. Los nombres de variables son referencias; sus valores se guardan en los dashboards o en el entorno local.

## Contenido

1. Resumen del sistema

2. Estructura del repositorio

3. Inicio, configuración y rutas

4. Usuarios, inicio de sesión y permisos

5. Catálogo, carrito y checkout

6. Pedidos, pagos, cancelaciones y seguimiento

7. Panel administrativo

8. Modelo de datos de Supabase

9. Migraciones SQL

10. Edge Functions

11. Configuración y despliegue

12. Pruebas y validación

13. Limitaciones que conviene explicar en una exposición

14. Guía rápida para solucionar problemas

15. Referencia de pruebas automatizadas

16. Glosario

## 1. Resumen del sistema

Es una tienda directa al consumidor (B2C) construida con Flutter. Los clientes pueden consultar el catálogo, armar un carrito, escoger entrega o recolección, pagar en efectivo, con saldo de tienda o mediante Mercado Pago, y consultar sus pedidos. El panel administrativo gestiona productos, ventas, pagos en efectivo y el estado de preparación/entrega.

El proyecto separa cuatro responsabilidades:

1. **Flutter** presenta las pantallas y coordina las acciones del cliente y del administrador.

2. **Firebase Authentication** registra usuarios y válida correo y contraseña.

3. **Supabase** almacena el catálogo, perfiles, pedidos, inventario, reservas y saldo de tienda. PostgreSQL aplica políticas RLS y funciones RPC.

4. **Edge Functions de Supabase** conectan las sesiones Firebase con Supabase y procesan operaciones que requieren secretos del servidor, como Mercado Pago.

Flujo de autenticación resumido:

```
Flutter -> Firebase Authentication -> token Firebase
Flutter -> Supabase usando el token Firebase
Supabase -> current_user_id() -> UUID interno de user_profiles
```

Flujo de pago en línea:

```
Carrito -> RPC place_order_with_options -> pedido y reserva
Flutter -> create-payment-checkout -> orden de Mercado Pago
Mercado Pago -> mercadopago-webhook -> process_mp_payment
PostgreSQL -> confirma pago y descuenta existencias
```

La aplicación no recibe ni almacena números de tarjeta. El pago sucede en la página segura de Mercado Pago. Las notificaciones del proveedor deben validarse antes de cambiar el estado del pedido.

## 2. Estructura del repositorio

```
assets/
  icon/                    Iconos de la aplicacion
  images/                  Imagenes incluidas como assets de Flutter
lib/
  config/router/           Rutas de la aplicacion
  data/                    Datos de demostracion antiguos
  models/                  Modelos Product, Order, OrderItem y CartItem
  providers/               Estado del carrito y rol del usuario
  screens/                 Pantallas del cliente, legales y administracion
  services/                Integraciones de autenticacion y recibos PDF
  widgets/                 Componentes compartidos
supabase/
  functions/               Edge Functions y utilidades compartidas
  migrations/              Cambios versionados del esquema y RPC
test/
  models/                  Pruebas de reglas de dominio
  screens/                 Pruebas de pantallas y formularios
  services/                Pruebas de generacion de recibos
  widgets/                 Pruebas de componentes
```

### Archivos principales

- `lib/main.dart`: inicialización de Firebase y Supabase, providers y arranque.

- `lib/config/router/app_router.dart`: rutas y protección de rutas administrativas.

- `lib/providers/cart_provider.dart`: carrito, checkout, historial y operaciones de pedidos.

- `lib/providers/user_role_provider.dart`: carga del rol desde `user_profiles`.

- `lib/services/firebase_auth_service.dart`: claim de Firebase y creación del perfil en Supabase.

- `lib/services/order_receipt_service.dart`: construcción e impresión del recibo PDF.

- `lib/screens/admin_screen.dart`: catálogo administrativo y métricas.

- `lib/screens/admin_orders_screen.dart`: pagos en efectivo y estados de preparación y entrega.

- `lib/screens/order_tracking_screen.dart`: seguimiento visual en tiempo real del estado guardado del pedido.

- `README.md`: comandos, configuración de servicios y pasos operativos.

`lib/data/mock_products.dart` conserva productos de ejemplo, pero las pantallas principales leen el catálogo de Supabase; no se debe confundir ese archivo con la fuente de datos activa.

## 3. Inicio, configuración y rutas

### Arranque

`main()` en `lib/main.dart`:

1. Inicializa Flutter.

2. Lee `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` como `--dart-define`.

3. Si falta alguna, muestra una pantalla explicativa y detiene el arranque normal.

4. Inicializa Firebase con `DefaultFirebaseOptions`.

5. Inicializa Supabase y suministra el ID token Firebase de la sesión actual como token de acceso.

6. Registra `CartProvider` y `UserRoleProvider` con Provider y abre el router.

Las opciones Firebase del repositorio tienen plataformas configuradas para web y Android. Las demás plataformas deben configurarse antes de compilar para ellas.

### Rutas

El router se define en `lib/config/router/app_router.dart`:

- `/login`, `/register`: acceso y alta de clientes.

- `/home`, `/catalog`: inicio y catálogo completo.

- `/almuerzos`, `/dulces`, `/descuentos`: categorías del catálogo.

- `/details_product`: detalle de producto; recibe un `Product` como argumento.

- `/cart`, `/checkout`: carrito y confirmación de compra.

- `/orders`: historial y acciones sobre pedidos del cliente.

- `/order-tracking/:id`: seguimiento del pedido.

- `/privacy`, `/terms`: aviso de privacidad y términos.

- `/admin`, `/admin/orders`: panel y operaciones administrativas; ambas pasan por `RoleGate(requiredRole: 'admin')`.

El `RoleGate` controla la interfaz, pero no sustituye los permisos del servidor. Las escrituras y operaciones sensibles también se validan en SQL/RLS o dentro de Edge Functions.

## 4. Usuarios, inicio de sesión y permisos

### Registro e inicio de sesión

`RegisterScreen` y `LoginScreen` usan Firebase Authentication con `createUserWithEmailAndPassword` y `signInWithEmailAndPassword`. El registro válida los datos del formulario y exige que el usuario abra y acepte los términos antes de completar el alta.

Después de autenticar:

1. `FirebaseAuthService.prepareSupabaseAccess()` llama a `set-firebase-auth-role`.

2. La función verifica el token y asigna el custom claim `role=authenticated` requerido por Supabase.

3. Flutter fuerza la renovación del token y comprueba el claim.

4. `ensure_firebase_user_profile` crea o actualiza el perfil de Supabase.

5. `UserRoleProvider` consulta el rol de negocio `client` o `admin`.

Son dos conceptos diferentes: el claim Firebase `authenticated` permite conectarse a Supabase; el campo `user_profiles.role` determina los permisos de cliente o administrador.

### Puente de identidad

Las cuentas nuevas se autentican en Firebase, pero las tablas de negocio usan un UUID interno de Supabase. La migración `20261127000000_firebase_auth_bridge.sql` agrega `firebase_uid` y la función `current_user_id()` convierte el UID del token Firebase al UUID de `user_profiles`. Las funciones y políticas que necesitan identificar al usuario usan este puente.

Las funciones `create-payment-checkout` y `cancel-order` validan el token Firebase en el servidor. La función `set-firebase-auth-role` verifica también el emisor y la audiencia del token antes de modificar el claim.

### Roles

- `client`: rol predeterminado para nuevas cuentas.

- `admin`: asignacion manual por un propietario autorizado del proyecto desde un entorno administrativo confiable.

La aplicación no permite que un cliente cambie su propio rol. No guardar la clave `service_role` ni la cuenta de servicio Firebase en Flutter o en este repositorio.

## 5. Catálogo, carrito y checkout

### Catálogo

`HomeScreen`, `CatalogScreen` y `CategoryProductsScreen` leen `products_available`, que expone el stock disponible después de considerar reservas activas. El catálogo permite buscar y filtrar por categoría; la pantalla completa también permite ordenar por nombre o precio y mostrar solo productos disponibles.

El modelo `Product` contiene identificador, nombre, descripción, precio, categoría, ruta de imagen, stock y la bandera `cancellationRecoverable`.

Las imágenes se empaquetan en `assets/images/`. El campo `products.image` guarda la ruta del asset. No existe carga de imagen a Supabase Storage; para incorporar una imagen nueva hay que agregar el archivo al proyecto y volver a compilar/publicar la app.

### Carrito

`CartProvider` mantiene los elementos en memoria como un mapa indexado por producto. Permite agregar, reducir cantidad, retirar productos y calcular subtotales y total. El carrito no se persiste entre sesiones.

El cliente envia al backend identificadores de producto y cantidades, no precios autoritativos. La función SQL consulta el precio y el stock vigentes para evitar confiar en datos modificables desde el cliente.

### Checkout

`CheckoutScreen` permite:

- Recoger en el local o recibir a domicilio.

- Validar que se capture una dirección si se elige entrega.

- Aplicar saldo de tienda parcial o total.

- Pagar el resto en efectivo o con tarjeta en Mercado Pago.

El checkout confirma la acción y llama a `place_order_with_options`. El backend crea el pedido, congela nombre/precio/cantidad de cada articulo y reserva el stock. La entrega a domicilio se muestra actualmente sin costo.

## 6. Pedidos, pagos, cancelaciones y seguimiento

### Estados independientes

El pedido maneja tres dimensiones distintas:

- `orders.status`: estado comercial/pago general, por ejemplo `pending_payment`, `paid`, `cancelled`, `expired`, `payment_review` o `refunded`.

- `orders.payment_status`: estado reportado del pago, como `pending`, `in_process`, `approved`, `rejected`, `refund_pending` o `refunded`.

- `orders.fulfillment_status`: avance de cocina/entrega, como `pending`, `preparing`, `ready_for_pickup`, `shipped`, `delivered` o `picked_up`.

Por eso un pago puede aparecer aprobado mientras el estado de entrega sigue `pending`: el administrador todavia debe avanzar la preparación. La pantalla de seguimiento lee `fulfillment_status`; no simula automáticamente el trabajo de cocina.

### Reservas y expiración

- El enlace de pago vence a las 72 horas (`expires_at`).

- La reserva de inventario se mantiene hasta 96 horas (`reservation_expires_at`).

- La reserva reduce el stock visible, pero no cambia el stock físico hasta que el pago en línea o en efectivo queda confirmado.

- No hay un cron horario en la aplicación. La expiración se procesa cuando se consulta el historial (`expire_my_pending_orders`), cuando el administrador abre la gestión de pedidos (`expire_orders_admin`) o cuando llega una notificacion de expiración compatible.

### Mercado Pago

`create-payment-checkout`:

1. Verifica la sesión Firebase y encuentra el perfil del usuario.

2. Comprueba que el pedido pertenezca a ese usuario, siga pendiente y tenga proveedor Mercado Pago.

3. Válida el total guardado, resta el saldo de tienda aplicado y usa una clave de idempotencia.

4. Crea una orden con la API Orders de Mercado Pago y guarda su identificador y URL de checkout.

`mercadopago-webhook` recibe el evento `Order (Mercado Pago)`. Verifica la firma HMAC, consulta el recurso directamente a Mercado Pago y compara el identificador externo con el pedido local. Después llama a `process_mp_payment`. Solo una aprobación válida en moneda e importe esperados descuenta el stock. El código también contempla reembolsos cuando el pago no puede aceptarse.

`MP_ENVIRONMENT` acepta `test` o `production`, pero no puede deducir el entorno del token por su prefijo. El operador debe copiar las credenciales del entorno correcto desde Mercado Pago y guardar los secretos en Supabase.

### Efectivo y saldo

Los pedidos en efectivo quedan pendientes hasta que un administrador confirma haber recibido el dinero. Esa confirmación descuenta el stock reservado. El saldo de tienda se puede aplicar en compras futuras; las transacciones se registran en `wallet_transactions`.

### Cancelaciones y reembolsos

La función SQL `cancel_my_order` válida que el pedido pertenezca al usuario y que el estado permita cancelarlo:

- Se puede cancelar antes de iniciar la preparación.

- Durante la preparación, solo si todos los articulos quedaron marcados como recuperables.

- No se permite cancelar una vez listo para recoger, recogido, enviado o entregado.

El saldo usado en un pedido pendiente puede restaurarse cuando el pedido se cancela o expira. Para pedidos pagados, la interfaz permite solicitar reembolso a Mercado Pago, devolver el importe como saldo o registrar manualmente un reembolso en efectivo, segun el método de pago.

### Historial, ticket y GPS

`OrdersScreen` muestra el estado, los articulos, el pago y la entrega. Permite continuar un pago pendiente, solicitar una cancelacion y generar/imprimir el ticket PDF solo cuando el pedido esta pagado y aprobado.

`OrderTrackingScreen` se suscribe a cambios de `orders` por Supabase Realtime. La pantalla representa el estado de preparación/entrega. El mapa y la ubicación del repartidor son demostrativos; no se recopila ni transmite GPS real.

## 7. Panel administrativo

### Productos

`AdminScreen` permite crear y editar nombre, descripción, precio, categoría, stock, ruta de imagen y si el producto puede recuperarse al cancelar durante preparación. También permite eliminar productos con confirmación. Si una reserva activa impide el borrado, el error de clave foranea se presenta al administrador.

La migración `20261128000000_products_admin_rls.sql` limita las operaciones de escritura directa en `products` a administradores; la interfaz por si sola no otorga privilegios.

### Métricas

El panel llama a `get_admin_sales_metrics()`, que retorna:

- `total_sales`: suma de pedidos con `status='paid'` y `payment_status='approved'`.

- `average_ticket`: promedio de esos mismos pedidos.

La función valida el rol admin en el servidor y no recibe un usuario arbitrario como parámetro.

### Pedidos y envíos

`AdminOrdersScreen` muestra pagos y datos de entrega. El administrador puede actualizar los estados de preparación/entrega, asignar un nombre de repartidor, confirmar pagos en efectivo y registrar devoluciones manuales. Solo pedidos pagados/aprobados admiten cambios normales del estado de entrega.

La función `delete_order_admin` solo elimina pedidos expirados o cancelados sin reembolsos pendientes. El historial de movimientos de saldo se conserva; la referencia del pedido pasa a `NULL` al borrar para no perder la transacción financiera.

## 8. Modelo de datos de Supabase

### `products`

Catálogo editable por administradores: `id`, `name`, `description`, `price`, `category`, `image`, `stock`, `created_at` y `cancellation_recoverable`.

### `products_available`

Vista de lectura del catálogo. Calcula stock visible como stock físico menos reservas activas de pedidos pendientes de pago.

### `orders`

Pedido principal. Incluye propietario, total, estado comercial, estado de pago, método/proveedor, referencias de Mercado Pago, vencimientos, entrega/dirección, estado de fulfillment, repartidor, datos de cancelacion y reembolso.

### `order_items`

Detalle histórico. Conserva nombre, cantidad, precio unitario y subtotal calculado. La FK del producto puede quedar nula si el producto se elimina, para preservar el historial de la compra.

### `order_stock_reservations`

Reserva temporal por pedido y producto: pedido, producto, cantidad y vencimiento. No se expone directamente a clientes; el stock disponible se consulta por la vista.

### `user_profiles`

Perfil y rol de negocio. `id` es el UUID interno, `firebase_uid` vincula la identidad Firebase, y `role` contiene `client` o `admin`.

### `customer_wallets` y `wallet_transactions`

`customer_wallets` guarda el saldo actual por usuario. `wallet_transactions` registra cargos y abonos con tipo, importe y fecha. Los clientes solo consultan sus propios datos; los cambios se hacen mediante funciones SQL autorizadas.

## 9. Migraciones SQL

Aplica migraciones pendientes en orden por versión/timestamp y en el proyecto Supabase que utiliza la aplicación. No vuelvas a ejecutar una migración que ya este registrada como aplicada. Los huecos en la numeración son normales.

1. `20261111000000_products_catalog.sql`: crea la tabla mínima de productos si aún no existe.

2. `20261112000000_place_order_and_decrement_stock.sql`: crea `orders`, `order_items` y la primera versión de `place_order`.

3. `20261113000000_pending_orders_and_stock_reservations.sql`: agrega estados de pago, vencimientos y reservas; define `products_available`, expiración y procesamiento del pago.

4. `20261114000000_user_roles.sql`: crea perfiles, rol predeterminado `client` y políticas de lectura propia.

5. `20261115000000_cash_and_checkout_options.sql`: modalidades de entrega, efectivo, confirmación administrativa y permisos de fulfillment.

6. `20261121000000_mercadopago_orders_api.sql`: identificador e idempotencia de la orden externa.

7. `20261126000000_order_cancellation_and_store_credit.sql`: billetera, transacciones, cancelaciones, reembolsos, snapshots de recuperabilidad y reemplazos de funciones de checkout/pago.

8. `20261127000000_firebase_auth_bridge.sql`: vinculo Firebase, claim y `current_user_id()`; depende del esquema de perfiles y pedidos ya existente.

9. `20261128000000_products_admin_rls.sql`: permisos admin para escribir en el catálogo.

10. `20261129000000_fix_cancel_order_user_identity.sql`: adapta cancelacion a la identidad Firebase vinculada.

11. `20261130000000_admin_order_cleanup_and_receipts.sql`: expiración administrativa, eliminacion restringida y campos de envío.

12. `20261201000000_admin_sales_metrics.sql`: RPC de ventas y ticket promedio; requiere `orders`, `user_profiles` y `current_user_id()`.

La migración `20261111000000_products_catalog.sql` es idempotente respecto a la existencia de `products`: si la tabla existe, no la reemplaza ni borra sus filas.

## 10. Edge Functions

Todas estan bajo `supabase/functions/`:

- `set-firebase-auth-role`: válida un ID token Firebase y asigna el claim `authenticated` usando `FIREBASE_SERVICE_ACCOUNT_JSON`.

- `create-payment-checkout`: verifica usuario/pedido y crea la orden de pago Mercado Pago.

- `mercadopago-webhook`: válida firma y estado remoto antes de actualizar pago e inventario.

- `cancel-order`: llama a la RPC autenticada y coordina reembolsos externos.

- `_shared/firebase_auth.ts`: validación compartida de firma, emisor y audiencia de tokens Firebase.

`supabase/config.toml` desactiva la verificacion JWT nativa de Supabase para funciones que reciben tokens Firebase (`verify_jwt=false`). Esto no significa que acepten solicitudes anonimas: el código de cada función verifica explicitamente el token y sus claims. El webhook de Mercado Pago válida la firma propia del proveedor.

## 11. Configuración y despliegue

### Flutter

Configura `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` fuera del código. Ejemplo de desarrollo:

```
flutter run --dart-define="SUPABASE_URL=https://<project-ref>.supabase.co" --dart-define="SUPABASE_PUBLISHABLE_KEY=<clave-publicable>"
```

Para web, compila con los mismos valores y después publica el hosting Firebase:

```
flutter build web --release --dart-define="SUPABASE_URL=https://<project-ref>.supabase.co" --dart-define="SUPABASE_PUBLISHABLE_KEY=<clave-publicable>"
firebase deploy --only hosting
```

### Secretos de Edge Functions

Configura desde el dashboard o entorno seguro, nunca en Flutter ni en el repositorio:

- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`: conexion de las funciones.

- `FIREBASE_SERVICE_ACCOUNT_JSON`: cuenta de servicio para custom claims.

- `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET`, `MP_ENVIRONMENT`: Mercado Pago.

Usa valores del entorno Prueba al validar pagos y reemplazalos por los de Producción solo al habilitar la operación real.

### Despliegue de funciones

Desde la raiz del proyecto, sustituye `<project-ref>` por el proyecto correcto:

```
supabase functions deploy set-firebase-auth-role --project-ref <project-ref>
supabase functions deploy create-payment-checkout --project-ref <project-ref>
supabase functions deploy mercadopago-webhook --project-ref <project-ref>
supabase functions deploy cancel-order --project-ref <project-ref>
```

Configura en Mercado Pago la URL HTTPS de `mercadopago-webhook` y el evento **Order (Mercado Pago)**. Para la prueba, utiliza tarjetas oficiales del entorno de prueba y los titulares de escenario `APRO` (aprobado) y `OTHE` (rechazado).

## 12. Pruebas y validación

Comandos utilizados para el proyecto Flutter:

```
flutter test --no-pub
dart analyze
```

Las pruebas del repositorio cubren reglas de cancelacion, registro, aceptación de términos, enlace legal, visualizacion de producto, configuración faltante de Supabase, dialogo del enlace de pago, acciones del carrito y generación del PDF.

La suite Flutter no equivale a una prueba de integración de Mercado Pago: la aprobación y el rechazo reales de Sandbox requieren credenciales de prueba, Edge Functions desplegadas, secreto webhook correcto y un pedido creado en el proyecto conectado. Revisa también la entrega del webhook en el panel de Mercado Pago y los logs de Supabase.

## 13. Limitaciones que conviene explicar en una exposición

- El mapa del seguimiento es ilustrativo; no existe rastreo GPS real.

- Los pedidos en efectivo requieren confirmación manual por administración.

- Las imágenes son assets empaquetados; no hay carga de archivos desde el panel.

- Los pedidos rechazados conservan su reserva para permitir reintentar el pago hasta el vencimiento.

- La expiración no corre mediante un cron horario; se ejecuta en las consultas de cliente/administrador o por el flujo de notificaciones correspondiente.

- El aviso legal contiene campos que el negocio debe completar y revisar antes de publicar.

- La integración de pagos no emite una factura fiscal CFDI.

- `UserRoleProvider` protege la interfaz y PostgreSQL/Edge Functions protegen los datos; ambos niveles son necesarios.

## 14. Guía rápida para solucionar problemas

### El catálogo o los pedidos dicen que una tabla no existe

Comprueba que Flutter y Edge Functions apuntan al mismo proyecto Supabase. Verifica las migraciones necesarias en orden; el puente Firebase depende de perfiles y tablas de pedidos existentes.

### El usuario entra en Firebase pero Supabase rechaza la consulta

Comprueba que `set-firebase-auth-role` esta desplegada, que `FIREBASE_SERVICE_ACCOUNT_JSON` corresponde al proyecto Firebase correcto y que `ensure_firebase_user_profile`/`current_user_id()` existen en Supabase. El cliente debe renovar su token después de asignar el claim.

### El administrador no puede escribir productos o cambiar envíos

Confirma que el perfil tiene `role='admin'`, que el usuario volvio a iniciar sesión y que estan aplicadas las migraciones RLS correspondientes. Ocultar un boton no concede permisos al servidor.

### El pedido se queda pendiente

Revisa por separado `status`, `payment_status` y `fulfillment_status`. Un pago aprobado no inicia automáticamente la preparación: el administrador actualiza el estado de fulfillment. Para pagos online, confirma el evento **Order**, la firma y la respuesta del webhook. Para efectivo, el administrador debe confirmar el cobro.

### Mercado Pago no actualiza el pago

Verifica que se uso el token y secreto del mismo entorno, la URL de webhook, el evento **Order (Mercado Pago)**, la firma recibida y los logs de Edge Functions. No compartas tokens ni secretos al solicitar ayuda.

## 15. Referencia de pruebas automatizadas

- `test/models/order_cancellation_test.dart`: reglas de cancelacion.

- `test/screens/register_screen_test.dart`: validación de registro y aceptación de términos.

- `test/screens/legal_footer_test.dart`: accesos legales del footer.

- `test/screens/product_details_screen_test.dart`: contenido en el viewport.

- `test/services/order_receipt_service_test.dart`: construcción del ticket PDF.

- `test/supabase_configuration_error_test.dart`: error de configuración visible.

- `test/widgets/payment_link_dialog_test.dart`: manejo del enlace de pago.

- `test/widgets/product_cart_actions_test.dart`: acción de agregar al carrito.

## 16. Glosario

- **AOV:** ticket promedio; valor promedio de los pedidos pagados incluidos en las métricas.

- **Edge Function:** endpoint ejecutado en el servidor Supabase.

- **RLS:** seguridad por filas de PostgreSQL; limita que filas puede leer o modificar cada rol.

- **RPC:** función PostgreSQL invocada por Flutter o por una Edge Function.

- **Snapshot:** copia historica del nombre y precio de un producto dentro del detalle del pedido.

- **Stock físico:** existencias reales en `products.stock`.

- **Stock disponible:** stock físico menos unidades reservadas en pedidos pendientes.
