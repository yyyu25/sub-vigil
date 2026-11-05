import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';
import 'package:sub_vigil/widgets/voice_input_sheet.dart';
import 'package:go_router/go_router.dart';

class AddItemPage extends StatefulWidget {
  final Future<void> Function(SubscriptionDraft)? onSaved;
  final int initialReminderDays;
  final bool voiceInputEnabled;
  final bool notificationsEnabled;
  final SubscriptionDraft? initialDraft;

  const AddItemPage({
    super.key,
    this.onSaved,
    this.initialReminderDays = 3,
    this.voiceInputEnabled = true,
    this.notificationsEnabled = true,
    this.initialDraft,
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
  bool _isSaving = false;
  String? _saveError;
  bool get isEditMode => widget.initialDraft != null;

  @override
  void initState() {
    super.initState();

    final draft = widget.initialDraft;

    _reminderDays = draft?.reminderDays ?? widget.initialReminderDays;

    if (draft != null) {
      _nameController.text = draft.serviceName;
      _amountController.text = (draft.amountMinor / 100).toStringAsFixed(2);
      _category = draft.category;
      _cycle = draft.billingCycle;
      _nextPayment = draft.nextPayment;
      _hasTrial = draft.trialEnds != null;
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
    final name = await _sheet<String>(const VoiceInputSheet());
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
    if (isEditMode) {
      context.pop(draft);
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      await widget.onSaved?.call(draft);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Could not save. Please try again.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    await _sheet<void>(
      FormSheet(
        title: isEditMode ? 'Changes preview' : 'Subscription preview',
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEDF8F3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                const FormIcon('check'),
                Text(
                  draft.serviceName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: formInk,
                  ),
                ),
                Text(
                  'USD ${(draft.amountMinor / 100).toStringAsFixed(2)} / ${draft.billingCycle.period} · ${_dateLabel(draft.nextPayment)}',
                ),
                Text(draft.category),
              ],
            ),
          ),
          Text(
            widget.notificationsEnabled
                ? 'Reminder: ${draft.reminderDays} ${draft.reminderDays == 1 ? 'day' : 'days'} before ${_hasTrial ? 'the trial ends' : 'the next payment'}.'
                : 'Reminders are off in Settings.',
          ),
          const Text(
            'Your subscription has been saved.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
          FormButton(
            'Done',
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmEndSubscription() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End subscription?'),
        content: const Text('Are you sure you want to end this subscription?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End subscription'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    // TODO: Connect to subscription update logic.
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
                  ? 'Saving…'
                  : isEditMode
                  ? 'Save changes'
                  : 'Save subscription',
              onPressed: _isSaving ? () {} : _save,
            ),
            if (_saveError != null) ...[
              const SizedBox(height: 8),
              Text(
                _saveError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
            if (isEditMode) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _confirmEndSubscription,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('End subscription'),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
