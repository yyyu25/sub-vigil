import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';
import 'package:sub_vigil/widgets/voice_input_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/voice/voice_recognizer.dart';

class AddItemPage extends StatefulWidget {
  final Future<Subscription> Function(SubscriptionDraft)? onSaved;
  final Future<void> Function(Subscription)? onUpdate;
  final Future<void> Function(String)? onDelete;

  final int initialReminderDays;
  final bool voiceInputEnabled;
  final bool notificationsEnabled;
  final VoiceRecognizer? voiceRecognizer;

  final Subscription? initialSubscription;

  const AddItemPage({
    super.key,
    this.onSaved,
    this.onUpdate,
    this.onDelete,
    this.initialReminderDays = 3,
    this.voiceInputEnabled = true,
    this.notificationsEnabled = true,
    this.voiceRecognizer,
    this.initialSubscription,
  });
  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _nameFocus = FocusNode();
  final _scrollController = ScrollController();
  String? _category;
  BillingCycle _cycle = BillingCycle.monthly;
  DateTime _nextPayment = DateUtils.dateOnly(DateTime.now());
  bool _hasTrial = false;
  late int _reminderDays;
  bool get isEditMode => widget.initialSubscription != null;
  bool _isSaving = false;
  late final VoiceRecognizer _voiceRecognizer;

  @override
  void initState() {
    super.initState();
    _voiceRecognizer = widget.voiceRecognizer ?? DeviceVoiceRecognizer();

    final subscription = widget.initialSubscription;

    _reminderDays = subscription?.reminderDays ?? widget.initialReminderDays;

    if (subscription != null) {
      _nameController.text = subscription.serviceName;
      _amountController.text = (subscription.amountMinor / 100).toStringAsFixed(
        2,
      );
      _category = subscription.category;
      _cycle = subscription.billingCycle;
      _nextPayment = subscription.nextPayment;
      _hasTrial = subscription.trialEnds != null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _nameFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _dateLabel(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  Future<T?> _sheet<T>(Widget child) {
    FocusScope.of(context).unfocus();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => child,
    );
  }

  Future<void> _voiceInput() async {
    if (!widget.voiceInputEnabled) return;
    final name = await _sheet<String>(
      VoiceInputSheet(recognizer: _voiceRecognizer),
    );
    if (!mounted || name == null) return;
    if (name.isEmpty) {
      _nameFocus.requestFocus();
    } else {
      _nameController.text = name;
    }
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _nextPayment.isBefore(today) ? today : _nextPayment,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
    );
    if (mounted && date != null) setState(() => _nextPayment = date);
  }

  Future<void> _pickCategory(FormFieldState<String> field) async {
    final category = await _sheet<String>(
      FormSheet(
        title: 'Category',
        children: [
          for (final category in [
            'Food & groceries',
            'Entertainment',
            'Software',
            'Utilities',
            'Other',
          ])
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(category),
              child: Text(category),
            ),
        ],
      ),
    );
    if (!mounted || category == null) return;
    setState(() => _category = category);
    field.didChange(category);
  }

  Future<void> _pickReminder() async {
    var selection = _reminderDays;
    final days = await _sheet<int>(
      StatefulBuilder(
        builder: (context, update) => FormSheet(
          title: 'Remind me',
          children: [
            const Text(
              'A heads-up before you pay',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: formInk,
              ),
            ),
            const Text(
              'Choose how many days before this payment to be reminded.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final days in [1, 3, 7, 15, 30])
                  ChoiceChip(
                    label: Text(days == 1 ? '1 day' : '$days days'),
                    selected: selection == days,
                    onSelected: (_) => update(() => selection = days),
                    selectedColor: const Color(0xFFEAF1FF),
                  ),
              ],
            ),
            const Text(
              'For a large bill, consider an earlier reminder so you have '
              'time to prepare funds.',
              style: TextStyle(color: formMuted, fontSize: 12),
            ),
            FormButton(
              'Save reminder',
              onPressed: () => Navigator.pop(context, selection),
            ),
          ],
        ),
      ),
    );
    if (mounted && days != null) setState(() => _reminderDays = days);
  }

  Future<void> _save() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      return;
    }

    final draft = SubscriptionDraft(
      serviceName: _nameController.text.trim(),
      category: _category!,
      amountMinor: (double.parse(_amountController.text.trim()) * 100).round(),
      billingCycle: _cycle,
      nextPayment: _nextPayment,
      trialEnds: _hasTrial ? _nextPayment : null,
      reminderDays: _reminderDays,
    );

    setState(() => _isSaving = true);

    try {
      if (isEditMode) {
        // EDIT: Update an existing Firestore document.
        final original = widget.initialSubscription!;

        final updated = Subscription(
          id: original.id,
          serviceName: draft.serviceName,
          category: draft.category,
          amountMinor: draft.amountMinor,
          currencyCode: original.currencyCode,
          billingCycle: draft.billingCycle,
          nextPayment: draft.nextPayment,
          trialEnds: draft.trialEnds,
          reminderDays: draft.reminderDays,
          status: original.status,
          createdAt: original.createdAt,
          updatedAt: original.updatedAt,
        );

        final update = widget.onUpdate;
        if (update == null) {
          throw StateError('Update callback is not configured.');
        }

        await update(updated);

        if (!mounted) return;
        context.pop();
      } else {
        // ADD: Create a new Firestore document.
        final add = widget.onSaved;
        if (add == null) {
          throw StateError('Add callback is not configured.');
        }

        await add(draft);

        if (!mounted) return;
        context.goNamed('subscriptions');
      }
    } catch (error) {
      _showError(
        isEditMode
            ? 'Failed to update subscription. Please try again.'
            : 'Failed to save subscription. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmEndSubscription() async {
    if (_isSaving || !isEditMode) return;

    final subscription = widget.initialSubscription!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove subscription?'),
        content: Text(
          'Remove ${subscription.serviceName} from SubVigil? '
          'This will permanently delete the tracked record. '
          'It will not cancel the subscription with the provider.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final delete = widget.onDelete;
      if (delete == null) {
        throw StateError('Delete callback is not configured.');
      }

      await delete(subscription.id);

      if (!mounted) return;

      context.pop();
    } catch (error) {
      _showError('Failed to remove subscription. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormSection(
                  title: 'Subscription details',
                  icon: 'credit-card',
                  children: [
                    FieldLabel(
                      'Service name',
                      child: TextFormField(
                        key: const Key('service-name'),
                        controller: _nameController,
                        focusNode: _nameFocus,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(fontSize: 14, color: formInk),
                        decoration: formDecoration(
                          hint: 'e.g. Amazon Fresh',
                          suffix: IconButton(
                            tooltip: 'Voice input',
                            onPressed: widget.voiceInputEnabled
                                ? _voiceInput
                                : null,
                            icon: const Icon(
                              Icons.mic,
                              color: formInk,
                              size: 24,
                            ),
                          ),
                        ).copyWith(counterText: ''),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter a service name.'
                            : null,
                      ),
                    ),
                    Text(
                      widget.voiceInputEnabled
                          ? 'Tap the microphone to say the service name.'
                          : 'Voice input is off in Settings. You can still type.',
                      style: const TextStyle(fontSize: 12, color: formMuted),
                    ),
                    FieldLabel(
                      'Category',
                      child: FormField<String>(
                        initialValue: _category,
                        validator: (value) =>
                            value == null ? 'Choose a category.' : null,
                        builder: (field) => PickerField(
                          value: field.value ?? 'Choose a category',
                          icon: 'chevron-down',
                          errorText: field.errorText,
                          onTap: () => _pickCategory(field),
                        ),
                      ),
                    ),
                  ],
                ),
                FormSection(
                  title: 'Billing',
                  icon: 'wallet',
                  children: [
                    FieldLabel(
                      'Amount per billing cycle',
                      child: TextFormField(
                        key: const Key('billing-amount'),
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.done,
                        style: const TextStyle(fontSize: 14, color: formInk),
                        decoration: formDecoration(
                          hint: '0.00',
                          prefix: 'USD  ',
                          suffix: const FormIcon('dollar-sign'),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          final amount = double.tryParse(text);
                          if (amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            return 'Enter an amount greater than 0.';
                          }
                          if (!RegExp(r'^\d*\.?\d{0,2}$').hasMatch(text)) {
                            return 'Use up to 2 decimal places.';
                          }
                          return null;
                        },
                      ),
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        for (final cycle in BillingCycle.values)
                          Expanded(
                            child: Semantics(
                              selected: cycle == _cycle,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  backgroundColor: cycle == _cycle
                                      ? formBlue
                                      : formCanvas,
                                  foregroundColor: cycle == _cycle
                                      ? Colors.white
                                      : formMuted,
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  textStyle: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () => setState(() => _cycle = cycle),
                                child: Text(cycle.label),
                              ),
                            ),
                          ),
                      ],
                    ),
                    FieldLabel(
                      'Next payment',
                      child: PickerField(
                        key: const Key('next-payment-date'),
                        value: _dateLabel(_nextPayment),
                        icon: 'calendar-days',
                        onTap: _pickDate,
                      ),
                    ),
                  ],
                ),
                FormSection(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Starts with a free trial',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: formInk,
                                ),
                              ),
                              Text(
                                'Get a reminder before the first charge.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: formMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          key: const Key('free-trial'),
                          value: _hasTrial,
                          activeTrackColor: formBlue,
                          onChanged: (value) =>
                              setState(() => _hasTrial = value),
                        ),
                      ],
                    ),
                    if (_hasTrial) ...[
                      FieldLabel(
                        'Trial ends',
                        child: PickerField(
                          value: _dateLabel(_nextPayment),
                          icon: 'calendar-days',
                          onTap: _pickDate,
                        ),
                      ),
                      const Text(
                        'The first payment is due when the trial ends.',
                        style: TextStyle(fontSize: 12, color: formMuted),
                      ),
                    ],
                  ],
                ),
                FormSection(
                  title: 'Stay ahead of the bill',
                  icon: 'bell',
                  children: [
                    InkWell(
                      onTap: _pickReminder,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          spacing: 12,
                          children: [
                            const FormIcon('bell-muted'),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Remind me',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: formInk,
                                    ),
                                  ),
                                  Text(
                                    'Free with every plan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: formMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$_reminderDays ${_reminderDays == 1 ? 'day' : 'days'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: formMuted,
                              ),
                            ),
                            const FormIcon('chevron-right'),
                          ],
                        ),
                      ),
                    ),
                    if (!widget.notificationsEnabled)
                      const Text(
                        'Push notifications are off on this device.',
                        style: TextStyle(fontSize: 12, color: formMuted),
                      ),
                  ],
                ),
                const Text(
                  'You can edit these details anytime.',
                  style: TextStyle(fontSize: 12, color: formMuted),
                ),
              ],
            ),
          ),
        ),
      ),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormButton(
              _isSaving
                  ? 'Processing...'
                  : isEditMode
                  ? 'Save changes'
                  : 'Save subscription',
              onPressed: _save,
            ),
            if (isEditMode) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _isSaving ? null : _confirmEndSubscription,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Remove subscription'),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
