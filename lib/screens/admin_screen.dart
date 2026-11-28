import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../widgets/app_drawer.dart';
import '../widgets/navigation_bar.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<List<Product>> _productsFuture;
  late Future<Map<String, num>> _metricsFuture;
  int? _deletingProductId;

  @override
  void initState() {
    super.initState();
    _productsFuture = _loadProducts();
    _metricsFuture = _loadMetrics();
  }

  Future<List<Product>> _loadProducts() async {
    final rows = await Supabase.instance.client
        .from('products')
        .select(
          'id, name, description, price, category, image, stock, '
          'cancellation_recoverable',
        )
        .order('name');

    return rows.map<Product>((row) {
      return Product(
        id: row['id'] as int,
        name: row['name'] as String,
        description: row['description'] as String,
        price: (row['price'] as num).toDouble(),
        category: row['category'] as String,
        image: row['image'] as String,
        stock: row['stock'] as int,
        cancellationRecoverable:
            row['cancellation_recoverable'] as bool? ?? false,
      );
    }).toList();
  }

  Future<void> _openProductForm({Product? product}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(product: product),
    );

    if (saved == true && mounted) {
      setState(() {
        _productsFuture = _loadProducts();
      });
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '¿Eliminar "${product.name}" del catálogo? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingProductId = product.id);
    try {
      final deletedProduct = await Supabase.instance.client
          .from('products')
          .delete()
          .eq('id', product.id)
          .select('id')
          .maybeSingle();

      if (deletedProduct == null) {
        throw StateError('No se pudo eliminar el producto.');
      }

      if (!mounted) return;
      setState(() {
        _productsFuture = _loadProducts();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${product.name}" se eliminó del catálogo.')),
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      final message = error.code == '23503'
          ? 'No se puede eliminar porque el producto está reservado en un pedido.'
          : error.message;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No se pudo eliminar: $message')));
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ocurrió un error: $error')));
    } finally {
      if (mounted) setState(() => _deletingProductId = null);
    }
  }

  Future<Map<String, num>> _loadMetrics() async {
    final response = await Supabase.instance.client.rpc(
      'get_admin_sales_metrics',
    );

    if (response is! Map) {
      throw const FormatException('Respuesta inválida al cargar métricas.');
    }

    final data = Map<String, dynamic>.from(response);
    final totalSales = data['total_sales'];
    final averageTicket = data['average_ticket'];

    if (totalSales is! num || averageTicket is! num) {
      throw const FormatException('Faltan datos de venta en la respuesta.');
    }

    return {'total_sales': totalSales, 'average_ticket': averageTicket};
  }

  Widget _buildMetrics() {
    return FutureBuilder<Map<String, num>>(
      future: _metricsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'No se pudieron cargar las métricas: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _metricsFuture = _loadMetrics();
                    });
                  },
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }

        final metrics = snapshot.data!;
        final totalSales = metrics['total_sales']!.toDouble();
        final averageTicket = metrics['average_ticket']!.toDouble();

        final cards = [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.deepOrange.shade400,
                  Colors.deepOrange.shade600,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepOrange.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.attach_money, size: 40, color: Colors.white),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ventas Totales',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\$${totalSales.toStringAsFixed(2)} MXN',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade400, Colors.blue.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long, size: 40, color: Colors.white),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ticket Promedio (AOV)',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\$${averageTicket.toStringAsFixed(2)} MXN',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 600) {
                return Column(
                  children: [cards[0], const SizedBox(height: 12), cards[1]],
                );
              }
              return Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 16),
                  Expanded(child: cards[1]),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3E5AB),
      drawer: const AppDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo producto'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const AppNavigationBar(),

            // Barra superior de navegación interna Admin (Catálogo / Pedidos y Envíos)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Panel Administrativo',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange.shade50,
                      foregroundColor: Colors.deepOrange,
                    ),
                    onPressed: () => context.push('/admin/orders'),
                    icon: const Icon(Icons.local_shipping),
                    label: const Text('Gestionar Envíos'),
                  ),
                ],
              ),
            ),

            _buildMetrics(),

            const Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Catálogo de Productos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            Expanded(
              child: FutureBuilder<List<Product>>(
                future: _productsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Error al cargar productos: ${snapshot.error}'),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _productsFuture = _loadProducts();
                              });
                            },
                            child: const Text('Volver a intentar'),
                          ),
                        ],
                      ),
                    );
                  }

                  final products = snapshot.data ?? [];

                  if (products.isEmpty) {
                    return const Center(
                      child: Text('Todavía no hay productos.'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              product.image,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.image_not_supported,
                                size: 40,
                              ),
                            ),
                          ),
                          title: Text(
                            product.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${product.category} · \$${product.price.toStringAsFixed(2)} · Stock: ${product.stock}\n${product.description}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Editar producto',
                                onPressed: () =>
                                    _openProductForm(product: product),
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.deepOrange,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Eliminar producto',
                                onPressed: _deletingProductId == product.id
                                    ? null
                                    : () => _deleteProduct(product),
                                icon: _deletingProductId == product.id
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductFormDialog extends StatefulWidget {
  final Product? product;

  const ProductFormDialog({super.key, this.product});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descripcionController;
  late final TextEditingController _priceController;
  late final TextEditingController _categoryController;
  late final TextEditingController _imageController;
  late final TextEditingController _stockController;

  bool _isSaving = false;
  late bool _cancellationRecoverable;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _descripcionController = TextEditingController(
      text: product?.description ?? '',
    );
    _priceController = TextEditingController(
      text: product?.price.toString() ?? '',
    );
    _categoryController = TextEditingController(text: product?.category ?? '');
    _imageController = TextEditingController(text: product?.image ?? '');
    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '',
    );
    _cancellationRecoverable = product?.cancellationRecoverable ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descripcionController.dispose();
    _priceController.dispose();
    _categoryController.dispose();
    _imageController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  String? _requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }
    return null;
  }

  String? _validPrice(String? value) {
    final price = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (price == null || price < 0) {
      return 'Ingresa un precio válido.';
    }
    return null;
  }

  String? _validStock(String? value) {
    final stock = int.tryParse((value ?? '').trim());
    if (stock == null || stock < 0) {
      return 'Ingresa un stock entero válido.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final values = <String, dynamic>{
      'name': _nameController.text.trim(),
      'description': _descripcionController.text.trim(),
      'price': double.parse(_priceController.text.trim().replaceAll(',', '.')),
      'category': _categoryController.text.trim(),
      'image': _imageController.text.trim(),
      'stock': int.parse(_stockController.text.trim()),
      'cancellation_recoverable': _cancellationRecoverable,
    };

    try {
      final productQuery = Supabase.instance.client.from('products');

      if (widget.product == null) {
        await productQuery.insert(values);
      } else {
        await productQuery.update(values).eq('id', widget.product!.id);
      }

      if (mounted) Navigator.of(context).pop(true);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: ${error.message}')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ocurrió un error: $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar producto' : 'Nuevo producto'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                  validator: _requiredText,
                ),
                TextFormField(
                  controller: _descripcionController,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  maxLines: 3,
                  validator: _requiredText,
                ),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(labelText: 'Precio'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: _validPrice,
                ),
                TextFormField(
                  controller: _imageController,
                  decoration: const InputDecoration(
                    labelText: 'Ruta de imagen (asset)',
                    hintText: 'assets/images/ramen_miso.jpg',
                  ),
                  validator: _requiredText,
                ),
                TextFormField(
                  controller: _stockController,
                  decoration: const InputDecoration(
                    labelText: 'Existencia (Stock)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: _validStock,
                ),
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  validator: _requiredText,
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _cancellationRecoverable,
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _cancellationRecoverable = value);
                          }
                        },
                  title: const Text('Producto recuperable'),
                  subtitle: const Text(
                    'Puede guardarse si el cliente cancela mientras se prepara. '
                    'En pedidos mixtos, todos los productos deben ser recuperables.',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
