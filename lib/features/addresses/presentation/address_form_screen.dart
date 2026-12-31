import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/address.dart';
import 'address_controller.dart';

/// Adds or edits an address, then returns its id to the previous screen.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({this.address, super.key});

  final Address? address;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  static const _states = [
    'Johor', 'Kedah', 'Kelantan', 'Kuala Lumpur', 'Labuan', 'Melaka', //
    'Negeri Sembilan', 'Pahang', 'Perak', 'Perlis', 'Pulau Pinang',
    'Putrajaya', 'Sabah', 'Sarawak', 'Selangor', 'Terengganu',
  ];

  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(
    text: widget.address?.label ?? 'Home',
  );
  late final _recipient = TextEditingController(
    text: widget.address?.recipient ?? ref.read(sessionProvider)?.name,
  );
  late final _phone = TextEditingController(text: widget.address?.phone);
  late final _line1 = TextEditingController(text: widget.address?.line1);
  late final _line2 = TextEditingController(text: widget.address?.line2);
  late final _city = TextEditingController(text: widget.address?.city);
  late final _postcode = TextEditingController(text: widget.address?.postcode);
  late String? _state = widget.address?.state;
  late bool _isDefault = widget.address?.isDefault ?? false;
  bool _saving = false;

  @override
  void dispose() {
    for (final field in [
      _label, _recipient, _phone, _line1, _line2, _city, _postcode, //
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    int? id;
    await guarded(context, () async {
      id = await ref
          .read(addressesProvider.notifier)
          .save(
            Address(
              id: widget.address?.id,
              label: _label.text.trim(),
              recipient: _recipient.text.trim(),
              phone: _phone.text.replaceAll(RegExp(r'[\s-]'), ''),
              line1: _line1.text.trim(),
              line2: _line2.text.trim(),
              city: _city.text.trim(),
              state: _state!,
              postcode: _postcode.text.trim(),
              isDefault: _isDefault,
            ),
          );
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (id != null) context.pop(id);
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      TextEditingController controller,
      String label,
      String? Function(String?) validator, {
      TextInputType? keyboard,
      TextCapitalization capitalization = TextCapitalization.words,
      List<TextInputFormatter>? formatters,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: capitalization,
        inputFormatters: formatters,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label),
        validator: validator,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.address == null ? 'New address' : 'Edit address'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(pagePadding),
        child: ReadableWidth(
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: Column(
              children: [
                field(
                  _label,
                  'Label, such as Home or Office',
                  (v) => Validators.required(v, 'a label'),
                ),
                field(
                  _recipient,
                  'Recipient',
                  (v) => Validators.required(v, 'a name'),
                ),
                field(
                  _phone,
                  'Phone',
                  Validators.phone,
                  keyboard: TextInputType.phone,
                ),
                field(
                  _line1,
                  'Street address',
                  (v) => Validators.required(v, 'the street address'),
                ),
                field(_line2, 'Unit or building (optional)', (_) => null),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: field(
                        _postcode,
                        'Postcode',
                        Validators.postcode,
                        keyboard: TextInputType.number,
                        formatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(5),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: field(
                        _city,
                        'City',
                        (v) => Validators.required(v, 'a city'),
                      ),
                    ),
                  ],
                ),
                DropdownButtonFormField<String>(
                  initialValue: _state,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'State'),
                  items: [
                    for (final state in _states)
                      DropdownMenuItem(value: state, child: Text(state)),
                  ],
                  onChanged: (value) => setState(() => _state = value),
                  validator: (value) => value == null ? 'Choose a state' : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Use as my default address'),
                  value: _isDefault,
                  onChanged: (value) => setState(() => _isDefault = value),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: BusyButton(
          label: 'Save address',
          busy: _saving,
          onPressed: _save,
        ),
      ),
    );
  }
}
