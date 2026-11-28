# Comercio electrónico

Aplicación Flutter conectada a Supabase. El catálogo consulta el stock disponible;
los pedidos pendientes reservan existencias sin modificar el stock físico.

## Documentación del código

- [Guía técnica en PDF](docs/guia-tecnica.pdf)
- [Fuente editable en Markdown](docs/guia-tecnica.md)

## Configurar la conexión de Flutter con Supabase

Antes de ejecutar la app, configura `SUPABASE_URL` y
`SUPABASE_PUBLISHABLE_KEY` en el entorno desde el que se inicia VS Code. Los
perfiles de `.vscode/launch.json` pasan esos valores como `--dart-define`.
Reinicia VS Code después de cambiar las variables de entorno. Para ejecutar
desde PowerShell, puedes pasarlas directamente:

```powershell
flutter run --dart-define="SUPABASE_URL=https://tu-proyecto.supabase.co" --dart-define="SUPABASE_PUBLISHABLE_KEY=sb_publishable_tu_clave"
```

Usa la URL y la clave publicable del proyecto de base de datos en
**Supabase Dashboard > Project Settings > API Keys**. No uses la clave
`service_role` en Flutter. Las cuentas y contraseñas se administran desde
**Firebase Console > Authentication**. No compartas contraseñas ni claves
privadas.

### Publicar la aplicación web

Flutter no incluye estas variables automáticamente en el sitio publicado.
Para el proyecto actual, ejecuta desde PowerShell y reemplaza el valor de
ejemplo por la clave `sb_publishable_...` del dashboard (no la compartas en
el chat):

```powershell
flutter build web --release --dart-define="SUPABASE_URL=https://xyzrxlaccdtrbqkmutpf.supabase.co" --dart-define="SUPABASE_PUBLISHABLE_KEY=sb_publishable_REEMPLAZA_CON_LA_CLAVE"
firebase deploy --only hosting
```

Sin ambas opciones `--dart-define`, el sitio mostrará un aviso de configuración
en vez de abrir el inicio de sesión.

## Preparar la base de datos

Aplica únicamente las migraciones pendientes en orden cronológico. Para una
base nueva, `20261111000000_products_catalog.sql` crea el esquema mínimo de
productos que requieren las migraciones de pedidos. No inserta productos; el
catálogo se agrega desde el panel administrativo. En una base existente, esta
migración conserva una tabla `products` que ya exista.

La migración `20261112000000_place_order_and_decrement_stock.sql` crea la base
de pedidos y `20261113000000_pending_orders_and_stock_reservations.sql`
reemplaza `place_order` para congelar precios y reservar existencias. No vuelvas
a ejecutar migraciones que ya figuren como aplicadas en la base conectada.

Las imágenes de productos son assets incluidos en la app; no se suben a
Supabase Storage. Agrega los archivos a `assets/images/` y guarda en el campo
de imagen la ruta relativa exacta, por ejemplo `assets/images/ramen_miso.jpg`.

Esta migración reemplaza `place_order`: crea el pedido como pendiente de pago,
congela los precios y crea una reserva de hasta 96 horas. El enlace de pago vence
a las 72 horas. El valor de `products.stock` solo baja cuando el webhook valida
un pago aprobado.

## Configurar Mercado Pago

La app crea órdenes con la API Orders de Mercado Pago para cobrar con tarjeta
de crédito o débito. Se excluyen los tipos de pago en efectivo, transferencia,
boleto/ticket y saldo de Mercado Pago. El cliente paga en la página segura del
proveedor; la app nunca recibe ni almacena datos de tarjeta.

1. Crea una aplicación en Mercado Pago y configura Webhooks para el evento
   **Order (Mercado Pago)** en la URL
   `https://<project-ref>.supabase.co/functions/v1/mercadopago-webhook`.
   Esta integración usa Orders API; no configures el evento `payment`.
2. Despliega las funciones `create-payment-checkout` y `mercadopago-webhook` en
   el mismo proyecto Supabase.
3. Configura los secretos de las Edge Functions desde un entorno seguro:
   `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET` y `MP_ENVIRONMENT`.
4. Para probar, copia `MP_ACCESS_TOKEN` y `MP_WEBHOOK_SECRET` del entorno
   **Prueba** de la aplicación en Mercado Pago y establece
   `MP_ENVIRONMENT=test`. Confirma que el panel de Mercado Pago esté en el
   entorno **Prueba** antes de copiar las credenciales. El prefijo del token no
   permite distinguir de forma confiable las credenciales de prueba de las de
   producción; `MP_ENVIRONMENT` valida la configuración declarada, no inspecciona
   el token.
5. Cambia a producción únicamente después de probar los pagos y de habilitar la
   cuenta de vendedor. Sustituye el access token y el secreto del webhook por
   los del entorno **Producción** y establece `MP_ENVIRONMENT=production`.

Nunca agregues el access token ni el secreto del webhook a Flutter, al SQL, al
repositorio ni al chat. Supabase proporciona `SUPABASE_URL`,
`SUPABASE_ANON_KEY` y `SUPABASE_SERVICE_ROLE_KEY` a las funciones; la clave de
servicio solo se usa en el backend.

Para validar la integración, usa las
[tarjetas de prueba oficiales de Mercado Pago](https://www.mercadopago.com.mx/developers/es/docs/checkout-api-orders/resources/test-cards).
Prueba un pago aprobado usando `APRO` como titular y otro rechazado usando
`OTHE`. Confirma en el historial y en el panel de Webhooks que el aprobado
quede con `status=paid` y `payment_status=approved`, y que el rechazado conserve
`payment_status=rejected` sin descontar existencias. Los pedidos rechazados
conservan la reserva y pueden reintentarse hasta que venza. El historial muestra
el estado y el detalle del pedido. Esta integración no emite una factura fiscal
CFDI.

## Roles de cliente y administrador

Ejecuta una sola vez
`supabase/migrations/20261114000000_user_roles.sql` en Supabase SQL Editor.
Cada cuenta nueva recibe automáticamente un perfil con rol `client`; el
formulario de registro no ofrece ni envía una opción de rol. La tabla permite a
cada usuario autenticado leer únicamente su propio perfil y no permite cambiar
el rol desde la app.

Para dar permisos de administrador, el dueño del proyecto debe localizar el UID
de Firebase de la cuenta del encargado y actualizar su rol desde Supabase SQL
Editor, por ejemplo:

```sql
update public.user_profiles
set role = 'admin'
where firebase_uid = 'UID_DE_FIREBASE';
```

Consulta el UID en **Firebase Console > Authentication > Users**. Para devolver
la cuenta al rol de cliente, cambia `'admin'` por `'client'`. Ejecuta estos
cambios únicamente desde un entorno administrativo confiable; nunca incluyas la
clave `service_role` en Flutter ni la expongas al cliente. Después de cambiar
un rol, el usuario debe cerrar sesión e iniciarla de nuevo para que la app
actualice el permiso mostrado.

La autenticación de la aplicación usa Firebase Authentication. Las contraseñas
se validan en Firebase; Supabase sigue guardando perfiles, roles y pedidos. El
rol de administración permanece en `public.user_profiles` y la ruta `/admin`
solo aparece para cuentas con rol `admin`. El panel incluye gestión de
productos, métricas y una sección de pedidos en `/admin/orders`.

Para configurar Firebase:

1. Habilita **Authentication > Sign-in method > Email/Password** en Firebase.
   El registro de la app no envía automáticamente un correo de confirmación.
   El formulario requiere un teléfono de 10 dígitos y una contraseña de al
   menos 12 caracteres con mayúscula, minúscula, número y símbolo. Para que la
   política de contraseña también se aplique fuera de la app, configúrala como
   obligatoria en **Authentication > Settings > Password policy**. Antes de
   registrarse, cada persona debe abrir los términos, desplazarse hasta el final
   y aceptarlos; hasta entonces el botón de registro permanece deshabilitado.
2. `lib/firebase_options.dart` y `android/app/google-services.json` se generan
   con FlutterFire para el proyecto `comida-asiatica-2026`.
3. En **Supabase > Authentication > Third-Party Auth**, registra Firebase con
   el Project ID `comida-asiatica-2026`.
4. Aplica la migración
   `supabase/migrations/20261127000000_firebase_auth_bridge.sql` después de
   todas las migraciones SQL existentes, incluida la de cancelación. Conserva
   los productos y registros existentes; agrega el identificador Firebase al
   perfil y cambia las políticas/RPC para reconocer esa identidad. No borra
   filas.
5. Aplica `supabase/migrations/20261128000000_products_admin_rls.sql` después
   del puente Firebase. Esta migración mantiene la lectura del catálogo mediante
   `products_available`, conserva las políticas de lectura existentes y
   restringe las operaciones directas de escritura de productos a
   administradores autenticados.
6. Aplica `supabase/migrations/20261130000000_admin_order_cleanup_and_receipts.sql`
   después del puente Firebase y de las migraciones de pedidos/cancelación. Esta
   habilita la gestión de expirados y eliminados desde el panel.
7. Aplica `supabase/migrations/20261201000000_admin_sales_metrics.sql` después
   de que existan `orders`, `user_profiles` y `current_user_id()`. La RPC de
   métricas solo permite consultar ventas a administradores.
8. Guarda `FIREBASE_SERVICE_ACCOUNT_JSON` como secreto de Edge Functions en
   Supabase. Usa una cuenta de servicio del proyecto Firebase con el permiso
   **Firebase Authentication Admin**. Nunca guardes este JSON en Flutter, en
   el repositorio ni en el chat.
9. Despliega `set-firebase-auth-role`, `create-payment-checkout` y
   `cancel-order` en Supabase:

   ```powershell
   supabase functions deploy set-firebase-auth-role --project-ref xyzrxlaccdtrbqkmutpf
   supabase functions deploy create-payment-checkout --project-ref xyzrxlaccdtrbqkmutpf
   supabase functions deploy mercadopago-webhook --project-ref xyzrxlaccdtrbqkmutpf
   supabase functions deploy cancel-order --project-ref xyzrxlaccdtrbqkmutpf
   ```

El aviso de privacidad aún contiene campos `PENDIENTE` para la identidad y el
contacto del responsable. Complétalos y solicita revisión legal antes de
publicar la aplicación.

Las funciones `set-firebase-auth-role`, `create-payment-checkout` y
`cancel-order` usan `verify_jwt = false` porque reciben tokens de Firebase,
firmados con claves asimétricas. Cada función verifica la firma, emisor y
audiencia contra las claves públicas de Firebase; las funciones de pago y
cancelación también requieren el claim `role=authenticated`. No quites esta
verificación al modificar o agregar funciones.

Las cuentas nuevas comienzan con rol `client`; para promover una cuenta usa el
procedimiento de la sección de roles. Los usuarios y pedidos anteriores no se
eliminan. Como Firebase crea nuevos UID, el historial y saldo asociados a un
usuario anterior de Supabase no se vinculan automáticamente; las cuentas
nuevas empiezan con perfil propio.

## Opciones de pago y entrega

Ejecuta una sola vez
`supabase/migrations/20261115000000_cash_and_checkout_options.sql` en Supabase
SQL Editor después de las migraciones de pedidos y roles. La entrega a domicilio
no tiene costo por ahora.

En la revisión de compra, el cliente puede elegir recoger en el local o recibir
a domicilio. También elige pagar en efectivo (en caja al recoger o al
repartidor) o pagar en línea con Mercado Pago. El efectivo queda pendiente hasta
que un administrador confirme en el panel que recibió el dinero. Esa
confirmación descuenta el stock reservado; los pagos en línea siguen
confirmándose por el webhook de Mercado Pago.

## Cancelaciones y saldo de tienda

Después de aplicar las migraciones anteriores, incluida
`supabase/migrations/20261121000000_mercadopago_orders_api.sql`, ejecuta
`supabase/migrations/20261126000000_order_cancellation_and_store_credit.sql`
en Supabase SQL Editor. Después de aplicar el puente de identidad Firebase,
ejecuta también
`supabase/migrations/20261129000000_fix_cancel_order_user_identity.sql`.
Esta última asegura que la cancelación compare el pedido con el UUID interno
asociado a la sesión Firebase. Despliega la función `cancel-order` en el mismo
proyecto. La cancelación queda disponible antes de empezar cocina; durante la
preparación solo se permite si todos los productos del pedido están marcados
como recuperables desde el panel de administración. Al estar listo para recoger,
recogido o en camino, no se puede cancelar.

Despliega la función desde la raíz del repositorio con
`supabase functions deploy cancel-order`.

Para un pago aprobado de Mercado Pago, el cliente elige pedir el reembolso al
medio original o recibir saldo de tienda. El saldo se puede aplicar parcial o
totalmente a una compra futura; no permite retiros ni transferencias. El saldo
usado en una orden pendiente se devuelve automáticamente si esa orden vence o
se cancela antes de pagarse. Los reembolsos de efectivo cobrado se gestionan
manualmente y se registran desde el panel administrativo. La función usa el
secreto `MP_ACCESS_TOKEN` ya configurado para Mercado Pago; nunca lo agregues a
Flutter.
