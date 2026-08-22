import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/contact.dart';
import '../../providers/app_providers.dart';
import '../../utils/debt_calc.dart';

/// Sổ nợ — the contact list, each row showing that person's net balance.
///
/// Sorted by **absolute balance, descending** rather than alphabetically: people
/// open this looking for the big number, not for the letter A.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(contactsProvider);
    final debts = ref.watch(debtsProvider);
    final payments = ref.watch(paymentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sổ nợ')),
      body: contacts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          title: 'Không đọc được danh sách',
          message: '$error',
        ),
        data: (list) {
          if (list.isEmpty) {
            return const AppEmptyState(
              icon: Icons.person_add_alt_outlined,
              title: 'Chưa có ai trong sổ',
              message: 'Thêm người đầu tiên để bắt đầu ghi nợ.',
            );
          }

          final debtList = debts.valueOrNull ?? const [];
          final paymentList = payments.valueOrNull ?? const [];

          // Sorting here rather than in build-time-per-row keeps the O(n log n)
          // out of every rebuild of every row.
          final rows = [
            for (final contact in list)
              (
                contact: contact,
                balance: DebtCalc.contactBalance(
                  contact.id,
                  debtList,
                  paymentList,
                ),
              ),
          ]..sort((a, b) => b.balance.abs().compareTo(a.balance.abs()));

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) => _ContactRow(
              contact: rows[index].contact,
              balance: rows[index].balance,
            ),
          );
        },
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.contact, required this.balance});

  final Contact contact;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final isClear = balance == 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            ContactAvatar(name: contact.name, colorIndex: contact.colorIndex),
            const SizedBox(width: AppSpacing.md),
            // The name yields space to the amount: a long name must never push
            // the number off the row, because the number is the point.
            Expanded(
              child: Text(
                contact.name,
                style: context.text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (isClear)
              Text(
                'sạch nợ',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.settled,
                ),
              )
            else
              MoneyText(amount: balance, signed: true, showLabel: true),
          ],
        ),
      ),
    );
  }
}
