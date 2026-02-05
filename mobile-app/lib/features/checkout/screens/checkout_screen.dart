import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../cart/providers/cart_provider.dart';
import '../../transactions/models/transaction.dart';
import '../../sync/providers/sync_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/service_locator.dart';
import '../widgets/payment_method_selector.dart';
import '../widgets/checkout_summary.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  PaymentMethod _selectedPayment = PaymentMethod.cash;
  double _cashReceived = 0;
  final _cashController = TextEditingController();
  bool _isProcessing = false;
  String? _customerName;
  String? _customerNote;
  final _uuid = const Uuid();

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order summary card
            CheckoutSummary(
              items: cart.items,
              subtotal: cart.subtotal,
              tax: cart.tax,
              total: cart.total,
            ),
            const SizedBox(height: 24),

            // Customer info (optional)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Customer Info (Optional)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Customer Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      onChanged: (value) => _customerName = value,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        prefixIcon: Icon(Icons.note_outlined),
                      ),
                      maxLines: 2,
                      onChanged: (value) => _customerNote = value,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Payment method selection
            const Text(
              'Payment Method',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            PaymentMethodSelector(
              selected: _selectedPayment,
              onSelected: (method) {
                setState(() {
                  _selectedPayment = method;
                  if (method != PaymentMethod.cash) {
                    _cashReceived = 0;
                    _cashController.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 24),

            // Cash received input (only for cash payment)
            if (_selectedPayment == PaymentMethod.cash) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cash Received',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _cashController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Amount',
                          prefixIcon: const Icon(Icons.attach_money),
                          helperText:
                              'Total due: ${Formatters.currency(cart.total)}',
                        ),
                        onChanged: (value) {
                          setState(() {
                            _cashReceived = double.tryParse(value) ?? 0;
                          });
                        },
                      ),
                      if (_cashReceived >= cart.total) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Change:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                Formatters.currency(_cashReceived - cart.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Quick cash buttons
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickCashButton(cart.total.ceilToDouble()),
                  _buildQuickCashButton(50),
                  _buildQuickCashButton(100),
                  _buildQuickCashButton(200),
                  _buildQuickCashButton(500),
                  _buildQuickCashButton(1000),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _canComplete(cart) ? () => _processPayment(cart) : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Complete Payment (${Formatters.currency(cart.total)})',
                    style: const TextStyle(fontSize: 16),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCashButton(double amount) {
    return OutlinedButton(
      onPressed: () {
        setState(() {
          _cashReceived = amount;
          _cashController.text = amount.toStringAsFixed(0);
        });
      },
      child: Text(Formatters.currency(amount)),
    );
  }

  bool _canComplete(CartProvider cart) {
    if (_isProcessing || cart.isEmpty) return false;
    if (_selectedPayment == PaymentMethod.cash) {
      return _cashReceived >= cart.total;
    }
    return true;
  }

  Future<void> _processPayment(CartProvider cart) async {
    setState(() => _isProcessing = true);

    try {
      final connectivity = getIt<ConnectivityService>();
      final isOnline = await connectivity.checkConnectivity();
      final syncProvider = context.read<SyncProvider>();

      // Create transaction using factory method
      final transaction = Transaction.fromCart(
        cart.items,
        subtotal: cart.subtotal,
        tax: cart.tax,
        paymentMethod: _selectedPayment,
        localId: _uuid.v4(),
      );

      // Save transaction and sync
      await syncProvider.saveTransaction(transaction);

      // Clear cart
      cart.clearCart();

      // Show success
      if (mounted) {
        _showSuccessDialog(transaction, isOnline);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error processing payment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showSuccessDialog(Transaction transaction, bool isOnline) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: Colors.green,
          size: 64,
        ),
        title: const Text('Payment Successful'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Transaction #${transaction.localId.substring(0, 8)}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              Formatters.currency(transaction.totalAmount),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2563EB),
              ),
            ),
            if (!isOnline)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_off,
                      size: 16,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Will sync when online',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('New Sale'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Print receipt
              Navigator.of(ctx).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Print Receipt'),
          ),
        ],
      ),
    );
  }
}
