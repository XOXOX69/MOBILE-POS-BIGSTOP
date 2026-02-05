import 'package:flutter/material.dart';
import '../../transactions/models/transaction.dart';

class PaymentMethodSelector extends StatelessWidget {
  final PaymentMethod selected;
  final Function(PaymentMethod) onSelected;

  const PaymentMethodSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildOption(
            context,
            PaymentMethod.cash,
            Icons.money,
            'Cash',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildOption(
            context,
            PaymentMethod.card,
            Icons.credit_card,
            'Card',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildOption(
            context,
            PaymentMethod.ewallet,
            Icons.account_balance_wallet,
            'E-Wallet',
          ),
        ),
      ],
    );
  }

  Widget _buildOption(
    BuildContext context,
    PaymentMethod method,
    IconData icon,
    String label,
  ) {
    final isSelected = selected == method;

    return InkWell(
      onTap: () => onSelected(method),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey.shade600,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
