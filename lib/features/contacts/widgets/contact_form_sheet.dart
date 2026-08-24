import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/models/contact.dart';
import '../../../providers/app_providers.dart';

/// Add or edit a contact.
///
/// One widget for both: `initial == null` means add, otherwise edit. Two separate
/// forms over the same three fields would be two places to change every time a
/// field is added.
///
/// Opened with `showModalBottomSheet` rather than pushed as a route — three
/// fields don't earn a full screen, and a sheet keeps the list visible behind it.
class ContactFormSheet extends ConsumerStatefulWidget {
  const ContactFormSheet({super.key, this.initial});

  /// The contact being edited, or `null` when adding a new one.
  final Contact? initial;

  /// Shows the sheet and completes with `true` if a contact was saved.
  static Future<bool?> show(BuildContext context, {Contact? initial}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ContactFormSheet(initial: initial),
    );
  }

  @override
  ConsumerState<ContactFormSheet> createState() => _ContactFormSheetState();
}

class _ContactFormSheetState extends ConsumerState<ContactFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _note;

  String? _nameError;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    // Pre-filled when editing, so the user can see what they're changing.
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _phone = TextEditingController(text: widget.initial?.phone ?? '');
    _note = TextEditingController(text: widget.initial?.note ?? '');
    _name.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _name.removeListener(_onNameChanged);
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    // Rebuild so the duplicate-name notice tracks what's typed, and clear a
    // stale validation error the moment the user starts fixing it.
    setState(() => _nameError = null);
  }

  /// A soft notice, not an error: two people really can share a name (`BR-06`),
  /// so this never blocks saving — it just stops the user creating a second
  /// "Anh Tuấn" without realising.
  ///
  /// Takes the list as a parameter rather than reading a provider itself. An
  /// earlier version called `ref.read(contactsProvider)` from `build`, which
  /// silently never worked: this widget doesn't watch that provider, so the read
  /// found it unsubscribed and got `AsyncLoading`, and nothing rebuilt when it
  /// resolved. The notice simply never appeared. `ref.watch` in `build` is the
  /// rule for exactly this reason.
  String? _duplicateNotice(List<Contact> existing) {
    final typed = _name.text.trim();
    if (typed.isEmpty) return null;
    final clash = existing.any(
      (c) =>
          c.id != widget.initial?.id &&
          c.name.toLowerCase() == typed.toLowerCase(),
    );
    return clash ? 'Trong sổ đã có người tên này' : null;
  }

  /// Index into `avatarPalette`, chosen so two contacts created back to back
  /// don't get the same colour. No attempt to keep colours globally unique —
  /// with 20 contacts a repeat is certain, and a repeated colour harms nothing
  /// because the colour carries no meaning.
  int _nextColorIndex(int existingCount) => existingCount % 8;

  String? _nullIfBlank(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      // Inline on the field, where the user is looking — never a toast. See
      // docs/widgets.md: AppToast is for write failures, not field validation.
      setState(() => _nameError = 'Tên là bắt buộc');
      return;
    }

    setState(() => _saving = true);
    try {
      final notifier = ref.read(contactsProvider.notifier);
      if (_isEdit) {
        await notifier.edit(
          widget.initial!.copyWith(
            name: name,
            phone: _nullIfBlank(_phone.text),
            note: _nullIfBlank(_note.text),
          ),
        );
      } else {
        final existing = ref.read(contactsProvider).valueOrNull ?? const [];
        await notifier.add(
          name: name,
          phone: _nullIfBlank(_phone.text),
          note: _nullIfBlank(_note.text),
          colorIndex: _nextColorIndex(existing.length),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      // The sheet stays open on failure: closing it would discard everything
      // the user typed, which is worse than the failure itself.
      setState(() => _saving = false);
      AppToast.error(context, 'Không lưu được: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // ref.watch, not ref.read: this subscribes the widget so the list actually
    // arrives (and the notice appears) once sqflite has answered.
    final existing =
        ref.watch(contactsProvider).valueOrNull ?? const <Contact>[];

    return Padding(
      // Lifts the sheet above the keyboard so the note field stays reachable.
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isEdit ? 'Sửa đối tác' : 'Thêm đối tác',
            style: context.text.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _name,
            autofocus: !_isEdit,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Tên *',
              errorText: _nameError,
              // helperText, not errorText: it's information, and it must not
              // read as something blocking the save.
              helperText: _nameError == null
                  ? _duplicateNotice(existing)
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Số điện thoại',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Ghi chú',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Huỷ'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_isEdit ? 'Lưu' : 'Thêm'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
