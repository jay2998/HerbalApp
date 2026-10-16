import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/returns_api.dart';
import '../../../core/api/storefront_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatting.dart';
import '../../auth/data/auth_api.dart';

/// Mirrors PHOTO_REASONS in the backend returns policy — these reasons are only
/// accepted when the request carries at least one photo.
const Set<String> _photoReasons = {'damaged', 'leaking', 'wrong_item'};

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  final ReturnsApi _api = ReturnsApi();
  final _orderController = TextEditingController();
  final _emailController = TextEditingController();

  OrderLookup? _lookup;
  Map<String, dynamic>? _eligibility;
  bool _loading = false;
  bool _loadingDetails = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prefillEmail();
  }

  @override
  void dispose() {
    _orderController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _prefillEmail() async {
    try {
      final user = await AuthApi().currentUser();
      final email = '${user['email'] ?? ''}'.trim();
      if (email.isNotEmpty && mounted) setState(() => _emailController.text = email);
    } catch (_) {}
  }

  Future<void> _runLookup() async {
    final orderId = _orderController.text.trim();
    final email = _emailController.text.trim();
    if (orderId.isEmpty || email.isEmpty) {
      setState(() => _error = 'Enter your order number and the email used at checkout.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lookup = await _api.lookup(orderId, email);
      if (!mounted) return;
      setState(() {
        _lookup = lookup;
        _loadingDetails = true;
      });
      final eligibility = await _api.eligibility(lookup.orderId, lookupToken: lookup.token);
      if (!mounted) return;
      setState(() {
        _eligibility = eligibility;
        _loadingDetails = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingDetails = false;
        _error = errorMessage(error, fallback: "We couldn't find an order with that number and email.");
      });
    }
  }

  void _reset() => setState(() {
        _lookup = null;
        _eligibility = null;
        _error = null;
        _loadingDetails = false;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Returns'),
        actions: [
          if (_lookup != null)
            IconButton(tooltip: 'Look up another order', onPressed: _reset, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _lookup == null ? _buildLookup() : _buildDetails(),
    );
  }

  Widget _buildLookup() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Start or track a return', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text(
                'Enter your order number and the email you used at checkout. No need to sign in.',
                style: TextStyle(color: AppTheme.secondaryColor, height: 1.4, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Order number', hintText: 'e.g. 1042'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email address'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 13)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loading ? null : _runLookup,
                icon: _loading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search_rounded),
                label: const Text('Find my order'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('How returns work', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 10),
              _Bullet('Returns open once your order has been delivered.'),
              _Bullet('Pick the items, tell us why, and add a photo when something arrived damaged or wrong.'),
              _Bullet('We email you the return address and a link to follow every step.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetails() {
    if (_loadingDetails) {
      return const Center(child: CircularProgressIndicator());
    }

    final eligibility = _eligibility;
    if (eligibility == null || eligibility.isEmpty) {
      return _ReturnsNotice(
        icon: Icons.search_off_rounded,
        title: 'Nothing to show yet',
        message: 'We could not read this order. Check the number and try again.',
        action: 'Try another order',
        onAction: _reset,
      );
    }

    final order = eligibility['order'] is Map ? Map<String, dynamic>.from(eligibility['order'] as Map) : const {};
    final items = (eligibility['items'] as List?)?.whereType<Map>().toList() ?? const [];
    final returns = (eligibility['returns'] as List?)?.whereType<Map>().toList() ?? const [];
    final message = '${eligibility['message'] ?? ''}'.trim();

    return FutureBuilder<Map<String, dynamic>>(
      future: _api.eligibility(_lookup!.orderId, lookupToken: _lookup!.token),
      builder: (context, snapshot) {
        final data = snapshot.data ?? eligibility;
        final liveItems = (data['items'] as List?)?.whereType<Map>().toList() ?? items;
        final liveReturns = (data['returns'] as List?)?.whereType<Map>().toList() ?? returns;
        final liveOrder = data['order'] is Map ? Map<String, dynamic>.from(data['order'] as Map) : order;
        final liveCanRequest = data['can_request'] == true;
        final liveMessage = '${data['message'] ?? message}'.trim();
        final reasons = <String, String>{};
        final policy = data['policy'];
        if (policy is Map && policy['reasons'] is Map) {
          policy['reasons'].forEach((key, value) => reasons['$key'] = '$value');
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order #${liveOrder['id'] ?? _lookup!.orderId}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Delivered ${formatDate(liveOrder['delivered_at'])}', style: const TextStyle(fontSize: 12.5, color: AppTheme.secondaryColor)),
                  if (liveMessage.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(liveMessage, style: const TextStyle(fontSize: 13, height: 1.4)),
                  ],
                  if (liveOrder['days_left'] != null) ...[
                    const SizedBox(height: 6),
                    Text('${liveOrder['days_left']} day(s) left to request a return', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
            if (liveReturns.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Your returns', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final entry in liveReturns)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReturnRow(
                    entry: Map<String, dynamic>.from(entry),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReturnStatusScreen(
                          rma: '${entry['rma']}',
                          accessToken: _tokenFromLink('${entry['link'] ?? ''}'),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Text('Items in this order', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (liveCanRequest)
              _ReturnRequestForm(
                items: liveItems,
                lookupToken: _lookup!.token,
                orderId: _lookup!.orderId,
                reasons: reasons,
                onSubmitted: () => setState(() {}),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: const Text(
                  'None of these items can be returned right now. Items become returnable once the order is delivered and inside the return window.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: AppTheme.secondaryColor),
                ),
              ),
          ],
        );
      },
    );
  }
}

String? _tokenFromLink(String link) {
  final index = link.indexOf('token=');
  if (index < 0) return null;
  return link.substring(index + 6).split('&').first;
}

class _ReturnRequestForm extends StatefulWidget {
  const _ReturnRequestForm({required this.items, required this.lookupToken, required this.orderId, required this.onSubmitted, required this.reasons});

  final List<Map<dynamic, dynamic>> items;
  final String lookupToken;
  final int orderId;
  final VoidCallback onSubmitted;
  final Map<String, String> reasons;

  @override
  State<_ReturnRequestForm> createState() => _ReturnRequestFormState();
}

class _ReturnRequestFormState extends State<_ReturnRequestForm> {
  final ReturnsApi _api = ReturnsApi();
  final StorefrontApi _storefront = StorefrontApi();
  final _noteController = TextEditingController();
  final _picker = ImagePicker();

  final Map<int, _LineSelection> _selections = {};
  final List<XFile> _photos = [];
  bool _submitting = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _hasSelection => _selections.values.any((selection) => selection.selected);

  Future<void> _pickPhotos() async {
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isEmpty || !mounted) return;
    setState(() => _photos.addAll(picked.take(4 - _photos.length)));
  }

  Future<void> _submit() async {
    if (!_hasSelection) {
      setState(() => _error = 'Choose at least one item to return.');
      return;
    }
    final needsPhoto = _selections.values.any((selection) => selection.selected && _photoReasons.contains(selection.reason));
    if (needsPhoto && _photos.isEmpty) {
      setState(() => _error = 'Add at least one photo showing the problem.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final payload = _selections.values
          .where((selection) => selection.selected)
          .map(
            (selection) => {
              'order_item_id': selection.orderItemId,
              'quantity': selection.quantity,
              'reason': selection.reason,
              'condition': selection.condition,
              'resolution': 'refund',
            },
          )
          .toList();
      final created = await _api.create(
        widget.orderId,
        lookupToken: widget.lookupToken,
        items: payload,
        note: _noteController.text,
        photoPaths: _photos.map((photo) => photo.path).toList(),
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _success = 'Return ${created['rma'] ?? ''} requested. We emailed you the next steps.'.trim();
        _selections.clear();
        _photos.clear();
        _noteController.clear();
      });
      widget.onSubmitted();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = errorMessage(error, fallback: 'We could not submit this return.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final raw in widget.items)
            _LineEditor(
              item: Map<String, dynamic>.from(raw),
              imageUrl: _storefront.imageUrl(Map<String, dynamic>.from(raw)),
              reasons: widget.reasons.isEmpty ? const {'changed_mind': 'Changed my mind'} : widget.reasons,
              selection: _selections.putIfAbsent(_orderItemId(raw), () => _LineSelection(orderItemId: _orderItemId(raw))),
              onChanged: () => setState(() {}),
            ),
          const Divider(height: 26),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Note for our team (optional)', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _photos.length >= 4 ? null : _pickPhotos,
                icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                label: Text(_photos.isEmpty ? 'Add photos' : '${_photos.length} photo(s)'),
              ),
              const SizedBox(width: 10),
              if (_photos.isNotEmpty)
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _photos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, index) => InputChip(
                        label: Text('${index + 1}'),
                        onDeleted: () => setState(() => _photos.removeAt(index)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 13)),
          ],
          if (_success != null) ...[
            const SizedBox(height: 12),
            Text(_success!, style: const TextStyle(color: Color(0xFF15803D), fontSize: 13, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Request return'),
          ),
        ],
      ),
    );
  }

  int _orderItemId(Map<dynamic, dynamic> raw) => int.tryParse('${raw['order_item_id']}') ?? 0;
}

class _LineSelection {
  _LineSelection({required this.orderItemId});

  final int orderItemId;
  bool selected = false;
  int quantity = 1;
  String? reason;
  String condition = 'sealed';
}

class _LineEditor extends StatelessWidget {
  const _LineEditor({required this.item, required this.imageUrl, required this.reasons, required this.selection, required this.onChanged});

  final Map<String, dynamic> item;
  final String? imageUrl;
  final Map<String, String> reasons;
  final _LineSelection selection;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final remaining = int.tryParse('${item['remaining']}') ?? 0;
    final returnable = item['returnable'] == true;
    final eligible = returnable && remaining > 0;
    final needsPhoto = selection.reason != null && _photoReasons.contains(selection.reason);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: imageUrl == null
                      ? const ColoredBox(color: AppTheme.pageBackground, child: Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 20))
                      : Image.network(imageUrl!, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${item['name'] ?? 'Product'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    Text(
                      eligible ? '${formatMoney(item['unit_price'])} · $remaining left to return' : 'Not returnable',
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.secondaryColor),
                    ),
                  ],
                ),
              ),
              if (eligible)
                Checkbox(value: selection.selected, onChanged: (value) { selection.selected = value ?? false; onChanged(); }),
            ],
          ),
          if (eligible && selection.selected) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: selection.reason,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Reason', isDense: true),
                    items: [
                      for (final entry in reasons.entries)
                        DropdownMenuItem(value: entry.key, child: Text(entry.value, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (value) {
                      selection.reason = value;
                      if (value != 'changed_mind' && selection.condition == 'sealed') selection.condition = 'opened';
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Text('Qty', style: Theme.of(context).textTheme.labelMedium),
                IconButton(
                  tooltip: 'Decrease quantity',
                  onPressed: selection.quantity <= 1
                      ? null
                      : () {
                          selection.quantity -= 1;
                          onChanged();
                        },
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${selection.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
                IconButton(
                  tooltip: 'Increase quantity',
                  onPressed: selection.quantity >= remaining
                      ? null
                      : () {
                          selection.quantity += 1;
                          onChanged();
                        },
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'sealed', label: Text('Sealed', style: TextStyle(fontSize: 12))),
                ButtonSegment(value: 'opened', label: Text('Opened', style: TextStyle(fontSize: 12))),
              ],
              selected: {selection.condition},
              onSelectionChanged: (values) {
                selection.condition = values.first;
                onChanged();
              },
            ),
            if (needsPhoto) ...[
              const SizedBox(height: 8),
              const Text('A photo is required for this reason.', style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309))),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReturnRow extends StatelessWidget {
  const _ReturnRow({required this.entry, required this.onTap});

  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = '${entry['status'] ?? ''}';
    final color = statusColor(status);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(Icons.assignment_return_outlined, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${entry['rma']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('Requested ${formatDate(entry['requested_at'])}', style: const TextStyle(fontSize: 11.5, color: AppTheme.secondaryColor)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(titleCaseStatus(status), style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReturnStatusScreen extends StatefulWidget {
  const ReturnStatusScreen({super.key, required this.rma, this.accessToken});

  final String rma;
  final String? accessToken;

  @override
  State<ReturnStatusScreen> createState() => _ReturnStatusScreenState();
}

class _ReturnStatusScreenState extends State<ReturnStatusScreen> {
  final ReturnsApi _api = ReturnsApi();
  late Future<Map<String, dynamic>> _returnFuture;

  @override
  void initState() {
    super.initState();
    _returnFuture = _api.get(widget.rma, accessToken: widget.accessToken);
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this return?'),
        content: const Text('The items will go back to being returnable if they are still within the window.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep return')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Cancel return')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _api.cancel(widget.rma, accessToken: widget.accessToken);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Return cancelled')));
      setState(() => _returnFuture = _api.get(widget.rma, accessToken: widget.accessToken));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(error, fallback: 'Could not cancel this return'))));
    }
  }

  Future<void> _addTracking() async {
    final courier = TextEditingController();
    final tracking = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add tracking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: courier, decoration: const InputDecoration(labelText: 'Courier')),
            const SizedBox(height: 10),
            TextField(controller: tracking, decoration: const InputDecoration(labelText: 'Tracking number')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
        ],
      ),
    );
    if (submitted == true && mounted) {
      try {
        await _api.addTracking(
          widget.rma,
          accessToken: widget.accessToken,
          courier: courier.text,
          tracking: tracking.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tracking added')));
        setState(() => _returnFuture = _api.get(widget.rma, accessToken: widget.accessToken));
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(error, fallback: 'Could not save tracking'))));
      }
    }
    courier.dispose();
    tracking.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.rma)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _returnFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ReturnsNotice(
              icon: Icons.lock_outline_rounded,
              title: 'Return unavailable',
              message: errorMessage(snapshot.error!, fallback: 'Open this return from your order lookup again.'),
              action: 'Try again',
              onAction: () => setState(() => _returnFuture = _api.get(widget.rma, accessToken: widget.accessToken)),
            );
          }

          final data = snapshot.data ?? const {};
          final status = '${data['status'] ?? ''}';
          final items = (data['items'] as List?)?.whereType<Map>().toList() ?? const [];
          final events = (data['events'] as List?)?.whereType<Map>().toList() ?? const [];
          final color = statusColor(status);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(titleCaseStatus(status), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color))),
                        if ('${data['ship_by'] ?? ''}'.isNotEmpty)
                          Text('Ship by ${formatDate(data['ship_by'])}', style: const TextStyle(fontSize: 12, color: AppTheme.secondaryColor)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Requested ${formatDate(data['requested_at'])}', style: const TextStyle(fontSize: 12.5, color: AppTheme.secondaryColor)),
                    if ('${data['decision_message'] ?? ''}'.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('${data['decision_message']}', style: const TextStyle(fontSize: 13, height: 1.4)),
                    ],
                    if ('${data['return_address'] ?? ''}'.isNotEmpty) ...[
                      const Divider(height: 26),
                      const Text('Return address', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      Text('${data['return_address']}', style: const TextStyle(fontSize: 13, height: 1.5)),
                    ],
                    if ('${data['instructions'] ?? ''}'.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('${data['instructions']}', style: const TextStyle(fontSize: 13, height: 1.5)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Items', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 10),
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(child: Text('${item['name']} × ${item['quantity']}', style: const TextStyle(fontSize: 13.5))),
                            Text('${item['reason_label'] ?? ''}', style: const TextStyle(fontSize: 11.5, color: AppTheme.secondaryColor)),
                          ],
                        ),
                      ),
                    if (data['estimate'] != null) ...[
                      const Divider(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Estimated refund', style: TextStyle(fontSize: 13.5)),
                          Text(formatMoney((data['estimate'] as Map)['total'] ?? (data['estimate'] as Map)['amount']), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (events.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Updates', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 10),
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
              if (status == 'approved') ...[
                const SizedBox(height: 18),
                FilledButton.icon(onPressed: _addTracking, icon: const Icon(Icons.local_shipping_outlined), label: const Text('Add tracking')),
              ],
              if (status == 'requested' || status == 'approved') ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: _cancel, icon: const Icon(Icons.close_rounded), label: const Text('Cancel return')),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5, right: 8),
            child: Icon(Icons.circle, size: 6, color: AppTheme.primaryColor),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.secondaryColor))),
        ],
      ),
    );
  }
}

class _ReturnsNotice extends StatelessWidget {
  const _ReturnsNotice({required this.icon, required this.title, required this.message, required this.action, this.onAction});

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