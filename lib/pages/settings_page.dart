import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/models/reminder_defaults.dart';
import 'package:sub_vigil/notifications/push_controller.dart';
import 'package:sub_vigil/widgets/settings_row.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';

enum _ProAction { preview, restore }

class SettingsPage extends StatelessWidget {
  final AppSettings settings;
  final AuthController? auth;
  final PushController? push;
  const SettingsPage({super.key, required this.settings, this.auth, this.push});

  Future<void> _copyPushToken(BuildContext context) async {
    final token = push?.token;
    if (token == null) return;
    await Clipboard.setData(ClipboardData(text: token));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Push test token copied.')));
  }

  Future<T?> _sheet<T>(BuildContext context, Widget child) =>
      showModalBottomSheet<T>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => child,
      );

  void _close(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).pop();

  Future<void> _explorePro(BuildContext context) async {
    final action = await _sheet<_ProAction>(
      context,
      FormSheet(
        title: 'Go ad-free',
        children: [
          _heading('A calmer way to keep track.'),
          const Text(
            'One purchase. No more ads.',
            style: TextStyle(color: formBlue),
          ),
          for (final benefit in [
            'All your tracking tools stay available',
            'Voice entry and reminders stay free',
            'No recurring subscription fee',
          ])
            Row(
              spacing: 8,
              children: [
                const FormIcon('benefit-check'),
                Expanded(
                  child: Text(
                    benefit,
                    style: const TextStyle(fontSize: 12, color: formMuted),
                  ),
                ),
              ],
            ),
          const FormSection(
            backgroundColor: formCanvas,
            children: [
              Text(
                r'$4.99',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: formBlue,
                ),
              ),
              Text(
                'One-time purchase · example price',
                style: TextStyle(fontSize: 12, color: formMuted),
              ),
            ],
          ),
          const Text(
            'UI preview only. No payment will be made.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
          FormButton(
            'Preview Pro - no charge',
            onPressed: () => Navigator.of(
              context,
              rootNavigator: true,
            ).pop(_ProAction.preview),
          ),
          TextButton(
            onPressed: () => Navigator.of(
              context,
              rootNavigator: true,
            ).pop(_ProAction.restore),
            child: const Text('Restore purchase'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (action == _ProAction.restore) {
      await _restorePurchase(context);
      return;
    }
    if (action != _ProAction.preview) return;
    settings.setProPreview(true);
    await _sheet<void>(
      context,
      FormSheet(
        title: 'Your Pro preview',
        children: [
          _heading('Your app is ad-free.'),
          const Text(
            'Pro is a one-time purchase. Tracking, voice entry and reminders stay free.',
          ),
          const Text(
            'This is a UI preview, not a verified purchase. '
            'You can switch back to Free from Settings.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
          FormButton('Done', onPressed: () => _close(context)),
        ],
      ),
    );
  }

  Future<void> _restorePurchase(BuildContext context) => _sheet<void>(
    context,
    FormSheet(
      title: 'Restore purchase',
      children: [
        _heading('Purchase restoration preview'),
        const Text(
          'Store billing is not connected in this version, so no purchase '
          'has been checked or restored.',
        ),
        const Text(
          'You can use Explore Pro to preview the ad-free layout without paying.',
          style: TextStyle(fontSize: 12, color: formMuted),
        ),
        FormButton('Done', onPressed: () => _close(context)),
      ],
    ),
  );

  Future<void> _reminderDefaults(BuildContext context) async {
    var days = settings.reminderDays;
    var time = settings.reminderTime;
    var saving = false;
    var saveFailed = false;
    await _sheet<void>(
      context,
      StatefulBuilder(
        builder: (sheetContext, update) => FormSheet(
          title: 'Reminder defaults',
          children: [
            _heading('A heads-up before you pay'),
            const Text(
              'New subscriptions use this number of days by default. '
              'The time is saved for when automatic reminders are available.',
              style: TextStyle(fontSize: 12, color: formMuted),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in ReminderDefaults.supportedDays)
                  ChoiceChip(
                    label: Text(option == 1 ? '1 day' : '$option days'),
                    selected: days == option,
                    showCheckmark: false,
                    selectedColor: formBlue,
                    backgroundColor: formCanvas,
                    labelStyle: TextStyle(
                      color: days == option ? Colors.white : formMuted,
                    ),
                    onSelected: saving
                        ? null
                        : (_) => update(() => days = option),
                  ),
              ],
            ),
            TextButton(
              key: const Key('reminder-time'),
              onPressed: saving
                  ? null
                  : () async {
                      final picked = await showTimePicker(
                        context: sheetContext,
                        initialTime: time,
                        initialEntryMode: TimePickerEntryMode.input,
                      );
                      if (sheetContext.mounted && picked != null) {
                        update(() => time = picked);
                      }
                    },
              child: Text('Reminder time · ${time.format(sheetContext)}'),
            ),
            const Text(
              'For a large bill, consider an earlier reminder so you have time '
              'to prepare funds.',
              style: TextStyle(fontSize: 12, color: formMuted),
            ),
            if (saveFailed)
              Semantics(
                liveRegion: true,
                child: Text(
                  'Could not save reminder defaults. Please try again.',
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                ),
              ),
            FormButton(
              saving ? 'Saving…' : 'Save reminder defaults',
              onPressed: saving
                  ? null
                  : () async {
                      if (saving) return;
                      update(() {
                        saving = true;
                        saveFailed = false;
                      });
                      final saved = await settings.saveReminderDefaults(
                        days: days,
                        time: time,
                      );
                      if (!sheetContext.mounted ||
                          ModalRoute.of(sheetContext)?.isCurrent != true) {
                        return;
                      }
                      if (saved) {
                        Navigator.of(sheetContext).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Reminder defaults saved.'),
                            ),
                          );
                        }
                      } else {
                        update(() {
                          saving = false;
                          saveFailed = true;
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _currency(BuildContext context) => _sheet<void>(
    context,
    FormSheet(
      title: 'Currency',
      children: [
        const Text('Use one currency for your totals.'),
        FormButton('USD · US Dollar', onPressed: () => _close(context)),
        const Text(
          'New items start in USD. This preview supports USD only.',
          style: TextStyle(fontSize: 12, color: formMuted),
        ),
      ],
    ),
  );

  Future<void> _language(BuildContext context) async {
    final followDevice = await _sheet<bool>(
      context,
      FormSheet(
        title: 'Language',
        children: [
          FormButton(
            'English',
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(false),
          ),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
            child: const Text('Follow device language'),
          ),
          const Text(
            'The current prototype is available in English. '
            'Your language preference is kept for this session.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
        ],
      ),
    );
    if (context.mounted && followDevice != null) {
      settings.setFollowDeviceLanguage(followDevice);
    }
  }

  Future<void> _voicePrivacy(BuildContext context) => _sheet<void>(
    context,
    ListenableBuilder(
      listenable: settings,
      builder: (context, _) => FormSheet(
        title: 'Voice & privacy',
        children: [
          _heading('Your voice, your choice'),
          SwitchListTile(
            key: const Key('voice-input-switch'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Voice entry'),
            subtitle: const Text('Show the microphone action on Add item'),
            value: settings.voiceInputEnabled,
            activeTrackColor: formBlue,
            onChanged: settings.setVoiceInputEnabled,
          ),
          const Text(
            'Review the recognized name before adding it. '
            'You can always type instead.',
          ),
          const Text(
            'Microphone access is requested when you start listening. '
            'SubVigil does not store audio. Your device’s speech service may '
            'process it online. You can revoke microphone access in Android Settings.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
          FormButton('Done', onPressed: () => _close(context)),
        ],
      ),
    ),
  );

  Future<void> _help(BuildContext context) => _sheet<void>(
    context,
    FormSheet(
      title: 'Help & feedback',
      children: [
        _heading('A little help getting started'),
        const Text(
          'Adding subscriptions',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const Text(
          'Open Add item, enter the service and billing details, '
          'then review the confirmation.',
        ),
        const Text('Reminders', style: TextStyle(fontWeight: FontWeight.w600)),
        const Text(
          'Default timing applies to new items. Individual bills can use '
          'their own timing. Push notifications can receive test messages; '
          'automatic bill reminders are not scheduled yet.',
        ),
        const Text('Feedback', style: TextStyle(fontWeight: FontWeight.w600)),
        const Text(
          'Feedback sending will be connected later. '
          'No message is sent from this preview.',
        ),
        FormButton('Done', onPressed: () => _close(context)),
      ],
    ),
  );

  Widget _heading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: formInk,
    ),
  );

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 1,
      color: formMuted,
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      settings,
      if (auth != null) auth!,
      if (push != null) push!,
    ]),
    builder: (context, _) => SingleChildScrollView(
      key: const Key('settings-scroll'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          FormSection(
            children: [
              Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Color(0xFFEAF1FF),
                    child: Text(
                      (auth?.user?.email ?? '').isNotEmpty
                          ? auth!.user!.email![0].toUpperCase()
                          : 'SV',
                      style: const TextStyle(fontSize: 14, color: formBlue),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          auth?.user?.displayName ?? 'Your account',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: formInk,
                          ),
                        ),
                        if (auth?.user?.email != null)
                          Text(
                            auth!.user!.email!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: formMuted,
                            ),
                          ),
                        Text(
                          settings.isProPreview
                              ? 'Personal account · Pro preview'
                              : 'Personal account · Free plan',
                          style: const TextStyle(
                            fontSize: 12,
                            color: formMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const FormIcon('cloud-check'),
                ],
              ),
              const Row(
                spacing: 6,
                children: [
                  FormIcon('status-check'),
                  Expanded(
                    child: Text(
                      'Subscriptions are linked to this account.',
                      style: TextStyle(fontSize: 12, color: formMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
          FormSection(
            backgroundColor: const Color(0xFFEAF1FF),
            borderColor: Colors.transparent,
            title: settings.isProPreview
                ? 'You’re viewing Pro'
                : 'Less noise. Same essentials.',
            icon: 'crown',
            children: [
              Text(
                settings.isProPreview
                    ? 'Ad-free UI preview. No payment has been made.'
                    : 'Remove ads with a one-time upgrade.\nTracking, voice entry and reminders stay free.',
                style: const TextStyle(fontSize: 12, color: formMuted),
              ),
              FormButton(
                settings.isProPreview ? 'Back to Free preview' : 'Explore Pro',
                onPressed: () {
                  if (settings.isProPreview) {
                    settings.setProPreview(false);
                  } else {
                    _explorePro(context);
                  }
                },
              ),
            ],
          ),
          _sectionLabel('PREFERENCES'),
          FormSection(
            children: [
              Column(
                children: [
                  SettingsRow(
                    icon: const FormIcon('bell'),
                    title: 'Notifications',
                    subtitle: push?.busy == true
                        ? 'Updating device notifications…'
                        : 'Push notifications on this device',
                    trailing: Semantics(
                      label: 'Notifications',
                      child: Switch(
                        key: const Key('notifications-switch'),
                        value: settings.notificationsEnabled,
                        activeTrackColor: formBlue,
                        onChanged: push == null
                            ? settings.setNotificationsEnabled
                            : push!.busy
                            ? null
                            : push!.setEnabled,
                      ),
                    ),
                  ),
                  if (push?.error case final error?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (kDebugMode && push?.token != null)
                    SettingsRow(
                      key: const Key('copy-push-token'),
                      icon: const Icon(Icons.copy, size: 20, color: formBlue),
                      title: 'Copy push test token',
                      subtitle: 'Use in Firebase Console',
                      onTap: () => _copyPushToken(context),
                    ),
                  SettingsRow(
                    key: const Key('reminder-defaults-row'),
                    icon: const FormIcon('settings-calendar'),
                    title: 'Reminder defaults',
                    subtitle: settings.loadingReminders
                        ? 'Loading reminder defaults…'
                        : settings.savingReminders
                        ? 'Saving reminder defaults…'
                        : settings.reminderLoadFailed
                        ? 'Could not load reminder defaults. Tap to retry.'
                        : 'Default timing for new items',
                    value:
                        settings.loadingReminders || settings.reminderLoadFailed
                        ? null
                        : '${settings.reminderDays} ${settings.reminderDays == 1 ? 'day' : 'days'}',
                    onTap: settings.loadingReminders || settings.savingReminders
                        ? null
                        : settings.reminderLoadFailed
                        ? settings.loadReminderDefaults
                        : () => _reminderDefaults(context),
                  ),
                  SettingsRow(
                    key: const Key('currency-row'),
                    icon: const FormIcon('settings-currency'),
                    title: 'Currency',
                    subtitle: 'For your totals and new items',
                    value: 'USD',
                    onTap: () => _currency(context),
                  ),
                  SettingsRow(
                    key: const Key('language-row'),
                    icon: const FormIcon('globe'),
                    title: 'Language',
                    subtitle: 'App language',
                    value: settings.followDeviceLanguage ? 'Device' : 'English',
                    onTap: () => _language(context),
                  ),
                ],
              ),
            ],
          ),
          _sectionLabel('VOICE & PRIVACY'),
          FormSection(
            children: [
              SettingsRow(
                key: const Key('voice-privacy-row'),
                icon: const Icon(Icons.mic, size: 22, color: formInk),
                title: 'Voice input',
                subtitle: 'Review a name before adding it',
                value: settings.voiceInputEnabled ? 'On' : 'Off',
                onTap: () => _voicePrivacy(context),
              ),
              const Text(
                'Review the recognized name before adding it. You can always type instead.',
                style: TextStyle(fontSize: 12, color: formMuted),
              ),
            ],
          ),
          _sectionLabel('SUPPORT'),
          FormSection(
            children: [
              SettingsRow(
                key: const Key('restore-purchase-row'),
                icon: const FormIcon('restore'),
                title: 'Restore purchase',
                subtitle: 'Already upgraded? Restore Pro.',
                onTap: () => _restorePurchase(context),
              ),
              SettingsRow(
                key: const Key('help-row'),
                icon: const FormIcon('globe'),
                title: 'Help & feedback',
                subtitle: 'We’d love to hear from you',
                onTap: () => _help(context),
              ),
            ],
          ),
          if (auth != null) ...[
            if (auth!.error != null)
              Text(
                auth!.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            OutlinedButton.icon(
              key: const Key('sign-out'),
              onPressed: auth!.busy ? null : () => auth!.signOut(),
              icon: const Icon(Icons.logout),
              label: Text(auth!.busy ? 'Signing out…' : 'Sign out'),
            ),
          ],
          const Text(
            'SubVigil\nReminder defaults are saved to your account. '
            'Push settings stay on this device.',
            style: TextStyle(fontSize: 12, color: formMuted),
          ),
        ],
      ),
    ),
  );
}
