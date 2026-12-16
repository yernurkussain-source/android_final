import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../services/contact_service.dart';

class ContactButtons extends StatelessWidget {
  const ContactButtons({
    super.key,
    required this.customer,
    required this.orderLabel,
    this.service = const ContactService(),
  });

  final Customer customer;
  final String orderLabel;
  final ContactService service;

  Future<void> _run(
    BuildContext context,
    Future<bool> Function() action,
    String error,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await action()) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = customer.phone.isNotEmpty;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          onPressed: hasPhone
              ? () => _run(
                  context,
                  () => service.call(customer.phone),
                  'Could not open the phone app',
                )
              : null,
          icon: const Icon(Icons.call),
          label: const Text('Call'),
        ),
        FilledButton.tonalIcon(
          onPressed: hasPhone
              ? () => _run(
                  context,
                  () => service.sms(
                    customer.phone,
                    'Hi ${customer.name}! Your MoodDrop $orderLabel is on the way.',
                  ),
                  'Could not open the SMS app',
                )
              : null,
          icon: const Icon(Icons.sms_outlined),
          label: const Text('SMS'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => _run(
            context,
            () => service.navigate(customer.latitude, customer.longitude),
            'Could not open maps',
          ),
          icon: const Icon(Icons.navigation_outlined),
          label: const Text('Navigate'),
        ),
      ],
    );
  }
}
