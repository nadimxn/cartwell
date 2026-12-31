import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/layout.dart';
import '../../domain/review.dart';

typedef ReviewDraft = ({int rating, String body});

class ReviewSheet extends StatefulWidget {
  const ReviewSheet({required this.productName, this.existing, super.key});

  final String productName;
  final Review? existing;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  final _form = GlobalKey<FormState>();
  late final _body = TextEditingController(text: widget.existing?.body);
  late int _rating = widget.existing?.rating ?? 0;
  bool _missingRating = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    final valid = _form.currentState!.validate();
    setState(() => _missingRating = _rating == 0);
    if (!valid || _missingRating) return;
    Navigator.pop(context, (rating: _rating, body: _body.text.trim()));
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      pagePadding,
      0,
      pagePadding,
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Review ${widget.productName}', style: context.text.titleLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: i == 1 ? '1 star' : '$i stars',
                  onPressed: () => setState(() {
                    _rating = i;
                    _missingRating = false;
                  }),
                  iconSize: 34,
                  color: const Color(0xFFE0A02B),
                  icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                  ),
                ),
            ],
          ),
          if (_missingRating)
            Text(
              'Choose a star rating',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.error,
              ),
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _body,
            minLines: 3,
            maxLines: 6,
            maxLength: 400,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'What should other shoppers know?',
              alignLabelWithHint: true,
            ),
            validator: (value) => (value?.trim().length ?? 0) < 10
                ? 'Write at least 10 characters'
                : null,
          ),
          const SizedBox(height: 12),
          BusyButton(label: 'Save review', onPressed: _submit),
        ],
      ),
    ),
  );
}
