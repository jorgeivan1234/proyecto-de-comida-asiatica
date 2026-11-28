import 'package:ccomcercio_electronico/widgets/app_drawer.dart';
import 'package:ccomcercio_electronico/widgets/navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, this.isAuthenticated = false});

  final bool isAuthenticated;

  @override
  Widget build(BuildContext context) {
    final showProjectNavigation = isAuthenticated;

    return Scaffold(
      backgroundColor: const Color(0xFFF3E5AB),
      appBar: showProjectNavigation
          ? null
          : AppBar(
              title: const Text('Aviso de privacidad'),
              backgroundColor: const Color(0xFF18243A),
              foregroundColor: Colors.white,
            ),
      drawer: showProjectNavigation ? const AppDrawer() : null,
      body: SafeArea(
        child: Column(
          children: [
            if (showProjectNavigation) const AppNavigationBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    'Aviso de Privacidad',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 16),

                  Text(
                    'Última actualización: Noviembre de 2026',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),

                  SizedBox(height: 16),

                  Text(
                    'En Asiatic - Bite, protegemos tus datos personales. '
                    'Este Aviso de Privacidad describe cómo recopilamos, utilizamos y protegemos la información '
                    'que nos proporcionas al utilizar nuestra aplicación y portal comercial.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    'Responsable y contacto',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Responsable legal: [PENDIENTE: razón social o nombre legal]. '
                    'Domicilio de contacto: [PENDIENTE: domicilio comercial]. '
                    'Correo o canal para solicitudes de privacidad: '
                    '[PENDIENTE: correo/canal ARCO]. Estos datos deben completarse '
                    'y revisarse antes de publicar este aviso.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    '1. Datos que recopilamos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Recopilamos tu correo electrónico, nombre y teléfono de contacto. '
                    'Si solicitas entrega a domicilio, guardamos la dirección y las referencias que '
                    'proporcionas para poder entregar tu pedido. La dirección se comparte con el '
                    'personal y los proveedores necesarios para gestionar la entrega. Nunca almacenamos '
                    'datos bancarios ni números de tarjetas de crédito en nuestra base de datos.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    '2. Finalidad del tratamiento de datos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Tus datos son utilizados para la gestión de cuentas, procesamiento, '
                    'seguimiento y entrega de tus pedidos de comida asiática.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    '3. Proveedores de servicio',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Usamos Firebase para autenticación, Supabase para gestionar datos '
                    'de cuenta y pedidos, y Mercado Pago para procesar pagos en línea. '
                    'Los datos necesarios se comparten con estos proveedores para prestar '
                    'el servicio solicitado, conforme a sus propias políticas.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    '4. Datos de ubicación',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'La aplicación no solicita ni recopila la ubicación GPS de tu dispositivo. '
                    'Para entregas usamos la dirección que escribes al hacer el pedido. La pantalla '
                    'de seguimiento muestra actualmente una ubicación de demostración y no la posición '
                    'real de un repartidor.',
                    style: TextStyle(height: 1.5),
                  ),

                  SizedBox(height: 16),

                  Text(
                    '5. Derechos y solicitudes de privacidad',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Puedes solicitar acceso, rectificación, cancelación u oposición al '
                    'tratamiento de tus datos, así como preguntar cómo ejercer otros derechos '
                    'aplicables, escribiendo a [PENDIENTE: correo/canal ARCO]. Para proteger '
                    'tu cuenta, podremos pedir información razonable para verificar tu identidad. '
                    'Este aviso requiere revisión legal y completar los datos pendientes antes '
                    'de su publicación.',
                    style: TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TermsScreen extends StatefulWidget {
  const TermsScreen({
    super.key,
    this.requireAcceptance = false,
    this.isAuthenticated = false,
  });

  final bool requireAcceptance;
  final bool isAuthenticated;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _hasReachedEnd = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_checkIfAtEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkIfAtEnd());
  }

  void _checkIfAtEnd() {
    if (!widget.requireAcceptance ||
        _hasReachedEnd ||
        !_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter <= 1) {
      setState(() => _hasReachedEnd = true);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_checkIfAtEnd)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showProjectNavigation =
        !widget.requireAcceptance && widget.isAuthenticated;

    return Scaffold(
      backgroundColor: const Color(0xFFF3E5AB),
      appBar: showProjectNavigation
          ? null
          : AppBar(
              title: const Text('Términos de uso'),
              backgroundColor: const Color(0xFF18243A),
              foregroundColor: Colors.white,
            ),
      drawer: showProjectNavigation ? const AppDrawer() : null,
      body: SafeArea(
        child: Column(
          children: [
            if (showProjectNavigation) const AppNavigationBar(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Términos y condiciones',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Última actualización: Noviembre de 2026',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Bienvenido a Asiatic - Bite. Al realizar un pedido en nuestra plataforma, '
                    'aceptas los siguientes términos y condiciones de servicio.',
                    style: TextStyle(height: 1.5),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    '1. Envíos y entregas',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Ofrecemos dos modalidades: recoger en el local (sin costo) y entrega a domicilio '
                    '(gratis por lanzamiento). La disponibilidad y los datos de entrega se muestran '
                    'durante la compra.',
                    style: TextStyle(height: 1.5),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    '2. Cancelaciones y reembolsos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Puedes cancelar mientras el pedido esté pendiente de preparación. Cuando la cocina '
                    'comience a prepararlo, solo se aceptará la cancelación si todos los productos del '
                    'pedido fueron marcados como recuperables por el negocio. No se puede cancelar cuando '
                    'el pedido está listo para recoger, ya fue recogido, entregado o salió con el repartidor. '
                    'La disponibilidad del botón se valida al confirmar la cancelación.',
                    style: TextStyle(height: 1.5),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Si un pedido pagado en línea es cancelado, puedes solicitar el reembolso al medio '
                    'de pago original o elegir saldo de tienda. El reembolso al medio original depende '
                    'de los tiempos de procesamiento de Mercado Pago. El saldo de tienda se acredita a '
                    'tu cuenta para futuras compras; no es transferible ni retirable en efectivo. '
                    'Si se pagó en efectivo, la devolución la gestiona manualmente el dueño del negocio.',
                    style: TextStyle(height: 1.5),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    '3. Dirección y seguimiento',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Usamos la dirección proporcionada únicamente para preparar y entregar el pedido. '
                    'La aplicación no obtiene la ubicación GPS del cliente ni muestra actualmente la '
                    'ubicación GPS real del repartidor; cualquier mapa de seguimiento es ilustrativo.',
                    style: TextStyle(height: 1.5),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    '4. Pedidos incorrectos o dañados',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Si recibes un pedido incorrecto o dañado, repórtalo dentro de las '
                    '24 horas por este canal: [PENDIENTE: canal de atención]. Incluye el '
                    'número de pedido y una descripción del problema para que podamos revisar '
                    'el caso y ofrecer una solución conforme a la situación y a la legislación '
                    'aplicable. Este plazo facilita la atención y no limita los derechos que '
                    'te correspondan conforme a la ley.',
                    style: TextStyle(height: 1.5),
                  ),
                  if (widget.requireAcceptance) ...[
                    const SizedBox(height: 32),
                    const Text(
                      'Has llegado al final de los términos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
            if (widget.requireAcceptance)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _hasReachedEnd ? () => context.pop(true) : null,
                    icon: const Icon(Icons.check),
                    label: Text(
                      _hasReachedEnd
                          ? 'Aceptar términos y volver'
                          : 'Desplázate hasta el final para aceptar',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
