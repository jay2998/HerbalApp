import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/orders_api.dart';
import '../../../core/api/storefront_api.dart';
import '../../../core/storage/app_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatting.dart';
import '../../auth/presentation/login_screen.dart';

const List<String> _statusFlow = ['pending', 'processing', 'shipped', 'delivered'];

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.onShopTap});

  final VoidCallback? onShopTap;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final OrdersApi _api = OrdersApi();
  final StorefrontApi _storefront = StorefrontApi();
  Future<List<Map<String, dynamic>>>? _ordersFuture;
  bool _signedIn = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = await AppStorage.readToken();
    if (!mounted) return;
    setState(() {
      _signedIn = token != null;
      _ordersFuture = _signedIn ? _api.list() : Future.value(const []);
    });
  }

  Future<void> _openLogin() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (signedIn == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final ordersFuture = _ordersFuture;
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: !_signedIn
          ? _OrdersNotice(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to see your orders',
              message: 'Your order history, tracking and receipts live in your account.',
              action: 'Sign in',
              onAction: _openLogin,
            )
          : ordersFuture == null
              ? const Center(child: CircularProgressIndicator())
              : FutureBuilder<List<Map<String, dynamic>>>(
              future: ordersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final needsSignIn = snapshot.error is DioException && (snapshot.error! as DioException).response?.statusCode == 401;
                  if (needsSignIn) {
                    return _OrdersNotice(
                      icon: Icons.lock_outline_rounded,
                      title: 'Sign in to see your orders',
                      message: 'Your session expired. Sign in again to load your order history.',
                      action: 'Sign in',
                      onAction: _openLogin,
                    );
                  }
                  return _OrdersNotice(
                    icon: Icons.cloud_off_outlined,
                    title: 'Orders are unavailable right now',
                    message: errorMessage(snapshot.error!, fallback: 'Check your connection and try again.'),
                    action: 'Try again',
                    onAction: _load,
                  );
                }

                final orders = snapshot.data ?? const [];
                if (orders.isEmpty) {
                  return _OrdersNotice(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'When you place an order it will appear here with its tracking details.',
                    action: 'Continue shopping',
                    onAction: widget.onShopTap,
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _OrderCard(
                      order: orders[index],
                      imageUrlOf: _storefront.imageUrl,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: '${orders[index]['id']}')),
                        );
                        if (mounted) setState(() => _ordersFuture = _api.list());
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final OrdersApi _api = OrdersApi();
  final StorefrontApi _storefront = StorefrontApi();
  late Future<Map<String, dynamic>> _orderFuture;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _orderFuture = _api.getOne(widget.orderId);
  }

  Future<void> _cancelOrder(Map<String, dynamic> order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text('This cannot be undone. Any payment made for it is released back to your original method.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep order')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Cancel order')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      await _api.cancel('${order['id']}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order cancelled')));
      setState(() => _orderFuture = _api.getOne(widget.orderId));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(error, fallback: 'Could not cancel this order'))));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _OrdersNotice(
              icon: Icons.cloud_off_outlined,
              title: 'Order unavailable',
              message: errorMessage(snapshot.error!),
              action: 'Try again',
              onAction: () => setState(() => _orderFuture = _api.getOne(widget.orderId)),
            );
          }

          final order = snapshot.data ?? const {};
          final status = '${order['status'] ?? 'pending'}'.toLowerCase();
          final items = (order['items'] as List?)?.whereType<Map>().toList() ?? const [];
          final events = (order['events'] as List?)?.whereType<Map>().toList() ?? const [];
          final shipment = order['shipment'] is Map ? Map<String, dynamic>.from(order['shipment'] as Map) : null;
          final address = order['address'] is Map ? Map<String, dynamic>.from(order['address'] as Map) : null;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _StatusHeader(status: status, date: order['date'] ?? order['created_at']),
              const SizedBox(height: 14),
              if (status != 'cancelled') _StageStrip(status: status),
              if (status != 'cancelled') const SizedBox(height: 16),
              if (shipment != null) ...[
                _ShipmentCard(shipment: shipment),
                const SizedBox(height: 12),
              ],
              _DetailCard(
                title: 'Items (${items.length})',
                child: Column(
                  children: [
                    for (final item in items)
                      _OrderItemRow(
                        imageUrl: _storefront.imageUrl(Map<String, dynamic>.from(item)),
                        title: '${item['name'] ?? item['title'] ?? 'Product'}',
                        quantity: '${item['quantity'] ?? 1}',
                        price: formatMoney(item['price']),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _DetailCard(
                title: 'Summary',
                child: Column(
                  children: [
                    _SummaryRow(label: 'Payment', value: titleCaseStatus('${order['payment_method'] ?? ''}'.isEmpty ? 'Not recorded' : '${order['payment_method']}')),
                    _SummaryRow(label: 'Placed', value: formatDate(order['date'] ?? order['created_at'])),
                    const Divider(height: 18),
                    _SummaryRow(label: 'Total', value: formatMoney(order['total'] ?? order['total_amount']), emphasis: true),
                  ],
                ),
              ),
              if (address != null && address.isNotEmpty) ...[
                const SizedBox(height: 12),
                _DetailCard(
                  title: 'Delivery address',
                  child: Text(
                    [
                      if ('${address['name'] ?? ''}'.isNotEmpty) '${address['name']}',
                      '${address['line1'] ?? address['address'] ?? ''}',
                      if ('${address['city'] ?? ''}'.isNotEmpty) '${address['city']}',
                      if ('${address['phone'] ?? ''}'.isNotEmpty) 'Phone: ${address['phone']}',
                    ].where((line) => line.trim().isNotEmpty).join('\n'),
                    style: const TextStyle(height: 1.5),
                  ),
                ),
              ],
              if (events.isNotEmpty) ...[
                const SizedBox(height: 12),
                _DetailCard(
                  title: 'Updates',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final event in events)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${event['message'] ?? ''}', style: const TextStyle(fontSize: 13.5)),
                              const SizedBox(height: 2),
                              Text(formatDateTime(event['created_at']), style: const TextStyle(fontSize: 11, color: AppTheme.secondaryColor)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (status == 'pending') ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _cancelling ? null : () => _cancelOrder(order),
                  icon: _cancelling
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.close_rounded),
                  label: const Text('Cancel order'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.imageUrlOf, required this.onTap});

  final Map<String, dynamic> order;
  final String? Function(Map<String, dynamic>) imageUrlOf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = '${order['status'] ?? 'pending'}'.toLowerCase();
    final items = (order['items'] as List?)?.whereType<Map>().toList() ?? const [];
    final preview = items.take(4).toList();

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Order #${order['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  _StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 4),
              Text(formatDate(order['date'] ?? order['created_at']), style: const TextStyle(fontSize: 12, color: AppTheme.secondaryColor)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final item in preview)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 46,
                          height: 46,
                          child: _Thumb(imageUrl: imageUrlOf(Map<String, dynamic>.from(item))),
                        ),
                      ),
                    ),
                  if (items.length > preview.length)
                    Text('+${items.length - preview.length}', style: const TextStyle(fontSize: 12, color: AppTheme.secondaryColor)),
                  const Spacer(),
                  Text(formatMoney(order['total'] ?? order['total_amount']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(titleCaseStatus(status), style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.status, required this.date});

  final String status;
  final dynamic date;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(_statusIcon(status), color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titleCaseStatus(status), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('Placed on ${formatDate(date)}', style: const TextStyle(fontSize: 12.5, color: AppTheme.secondaryColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

IconData _statusIcon(String status) => switch (status) {
      'pending' => Icons.receipt_long_outlined,
      'processing' => Icons.inventory_2_outlined,
      'shipped' => Icons.local_shipping_outlined,
      'delivered' => Icons.check_circle_outline_rounded,
      'cancelled' => Icons.cancel_outlined,
      _ => Icons.shopping_bag_outlined,
    };

class _StageStrip extends StatelessWidget {
  const _StageStrip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final currentIndex = _statusFlow.indexOf(status);
    return Row(
      children: [
        for (var index = 0; index < _statusFlow.length; index++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: index <= currentIndex ? AppTheme.primaryColor : AppTheme.pageBackground,
                    shape: BoxShape.circle,
                  ),
                  child: index <= currentIndex
                      ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                      : Center(child: Text('${index + 1}', style: const TextStyle(fontSize: 11, color: AppTheme.secondaryColor))),
                ),
                const SizedBox(height: 5),
                Text(titleCaseStatus(_statusFlow[index]), style: const TextStyle(fontSize: 10, color: AppTheme.secondaryColor)),
              ],
            ),
          ),
          if (index < _statusFlow.length - 1)
            Container(
              width: 18,
              height: 2,
              color: index < currentIndex ? AppTheme.primaryColor : AppTheme.pageBackground,
            ),
        ],
      ],
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.shipment});

  final Map<String, dynamic> shipment;

  @override
  Widget build(BuildContext context) {
    final trackingUrl = '${shipment['tracking_url'] ?? ''}';
    return _DetailCard(
      title: 'Delivery',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ('${shipment['courier'] ?? ''}'.isNotEmpty) Text('Courier: ${shipment['courier']}', style: const TextStyle(fontSize: 13.5)),
          if ('${shipment['tracking_number'] ?? ''}'.isNotEmpty)
            Text('Tracking: ${shipment['tracking_number']}', style: const TextStyle(fontSize: 13.5)),
          if ('${shipment['delivered_at'] ?? ''}'.isNotEmpty)
            Text('Delivered on ${formatDate(shipment['delivered_at'])}', style: const TextStyle(fontSize: 13.5)),
          if (trackingUrl.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(Uri.parse(trackingUrl), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Track with courier'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  const _OrderItemRow({required this.imageUrl, required this.title, required this.quantity, required this.price});

  final String? imageUrl;
  final String title;
  final String quantity;
  final String price;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 46, height: 46, child: _Thumb(imageUrl: imageUrl)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                Text('Qty $quantity', style: const TextStyle(fontSize: 11.5, color: AppTheme.secondaryColor)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(price, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null) {
      return const ColoredBox(color: AppTheme.pageBackground, child: Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 20));
    }
    return Image.network(
      imageUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(color: AppTheme.pageBackground, child: Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 20)),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.emphasis = false});

  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: emphasis ? 15 : 13.5, fontWeight: emphasis ? FontWeight.w700 : FontWeight.w400);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _OrdersNotice extends StatelessWidget {
  const _OrdersNotice({required this.icon, required this.title, required this.message, required this.action, this.onAction});

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 40),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor, height: 1.4)),
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}