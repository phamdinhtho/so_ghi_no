import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/contact_avatar.dart';
import '../../../data/models/contact.dart';
import '../../../providers/app_providers.dart';

/// Chọn đối tác — a bottom sheet that completes with the chosen [Contact].
///
/// Filters the already-loaded `contactsProvider` list in memory rather than
/// asking the repository for a `LIKE` query: the whole address book is a few KB,
/// and a second lookup path is a second thing that can disagree about what is in
/// the book.
///
/// Returns the contact and nothing else. The screen keeps every other field it
/// had, so REQ-10's "giữ nguyên dữ liệu đã điền" falls out of the sheet simply
/// not knowing about them.
class ContactPickerSheet extends ConsumerStatefulWidget {
  const ContactPickerSheet({super.key});

  /// Completes with the chosen contact, or `null` if the sheet was dismissed.
  static Future<Contact?> show(BuildContext context) {
    return showModalBottomSheet<Contact>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ContactPickerSheet(),
    );
  }

  @override
  ConsumerState<ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends ConsumerState<ContactPickerSheet> {
  final TextEditingController _search = TextEditingController();

  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _search.removeListener(_onQueryChanged);
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged() => setState(() {});

  String get _query => _search.text.trim();

  /// `AF-01` — create the contact the user just named, without leaving the
  /// flow.
  ///
  /// Name only: `phone`/`note` stay `null` (`BR-05`). The full three-field form
  /// belongs to `BF-CT-01`, and opening a sheet inside a sheet to collect two
  /// optional fields is exactly the detour `AF-01` exists to remove.
  Future<void> _create(int existingCount) async {
    final name = _query;
    if (name.isEmpty || _creating) return;

    setState(() => _creating = true);
    try {
      final created = await ref
          .read(contactsProvider.notifier)
          .add(
            name: name,
            // Fixed at creation time, so nobody's avatar changes colour later.
            colorIndex: existingCount % avatarPalette.length,
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (error) {
      if (!mounted) return;
      // The sheet stays open: `add` is imperative, so nothing routes this into
      // an `AsyncValue.error` for us (Rule 9), and closing would throw away the
      // name the user typed.
      setState(() => _creating = false);
      AppToast.error(context, 'Không tạo được đối tác: $error');
    }
  }

  List<Contact> _matching(List<Contact> all) {
    if (_query.isEmpty) return all;
    final needle = _query.toLowerCase();
    return all.where((c) => c.name.toLowerCase().contains(needle)).toList();
  }

  @override
  Widget build(BuildContext context) {
    // ref.watch, not ref.read: reading a provider this widget never subscribed
    // to hands back AsyncLoading forever and the list silently never arrives —
    // the exact bug that shipped once in `contact_form_sheet.dart`.
    final all = ref.watch(contactsProvider).valueOrNull ?? const <Contact>[];
    final matches = _matching(all);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Chọn đối tác', style: context.text.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _search,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tìm hoặc nhập tên mới',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: _Results(
                bookIsEmpty: all.isEmpty,
                matches: matches,
                query: _query,
                creating: _creating,
                onPick: (contact) => Navigator.of(context).pop(contact),
                onCreate: () => _create(all.length),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.bookIsEmpty,
    required this.matches,
    required this.query,
    required this.creating,
    required this.onPick,
    required this.onCreate,
  });

  final bool bookIsEmpty;
  final List<Contact> matches;
  final String query;
  final bool creating;
  final ValueChanged<Contact> onPick;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final createRow = query.isEmpty
        ? null
        : _CreateContactTile(
            name: query,
            creating: creating,
            onPressed: onCreate,
          );

    // Two different empty states, two different sentences (docs/widgets.md).
    // "Nobody in the book yet" teaches the first action; "your search matched
    // nothing" is not a first run and must not be told it is.
    if (bookIsEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Flexible(
            child: AppEmptyState(
              icon: Icons.person_add_alt_outlined,
              title: 'Chưa có ai trong sổ',
              message: 'Nhập tên vào ô trên để tạo đối tác đầu tiên.',
            ),
          ),
          // The create row shows even on a completely empty book — hiding it
          // there would leave `AC-DEBT-01-07` with no route at all, and an empty
          // book is precisely the situation `AF-01` exists for.
          ?createRow,
        ],
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      // A book with people in it but no match is not shown an empty state: here
      // "not found" and "create" are the same action, and a placeholder block
      // between the two only slows it down.
      itemCount: matches.length + (createRow == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == matches.length) return createRow!;
        final contact = matches[index];
        return ListTile(
          leading: ContactAvatar(
            name: contact.name,
            colorIndex: contact.colorIndex,
          ),
          title: Text(contact.name),
          // Duplicate names are allowed (`BR-06`), so the phone number is what
          // tells two "Anh Tuấn" rows apart. Nothing else on a contact is short
          // enough to sit on this line.
          subtitle: contact.phone == null ? null : Text(contact.phone!),
          onTap: () => onPick(contact),
        );
      },
    );
  }
}

/// `Tạo đối tác "<tên>"` — the row that turns a search miss into a contact.
class _CreateContactTile extends StatelessWidget {
  const _CreateContactTile({
    required this.name,
    required this.creating,
    required this.onPressed,
  });

  final String name;
  final bool creating;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: creating
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.person_add_alt),
      // The typed name is quoted back so the user can see exactly what is about
      // to be created — including the stray space or typo they didn't notice.
      title: Text('Tạo đối tác "$name"'),
      subtitle: Text(
        'Chỉ cần tên, thêm chi tiết sau',
        style: context.text.bodySmall?.copyWith(
          color: context.colors.onSurfaceMuted,
        ),
      ),
      onTap: creating ? null : onPressed,
    );
  }
}
