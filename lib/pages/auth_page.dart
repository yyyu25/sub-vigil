import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/navigation/app_router.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';

class AuthPage extends StatefulWidget {
  final AuthController auth;
  final bool registering;
  const AuthPage({super.key, required this.auth, this.registering = false});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.auth.busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (widget.registering) {
      await widget.auth.register(_email.text, _password.text);
    } else {
      await widget.auth.signIn(_email.text, _password.text);
    }
    // The auth stream updates the router; the form does not navigate manually.
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.auth,
    builder: (context, _) => Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 48),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 20,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFFEAF1FF),
                          child: Icon(
                            Icons.event_note_rounded,
                            color: formBlue,
                            size: 29,
                          ),
                        ),
                      ),
                      const Text(
                        'SUBVIGIL',
                        style: TextStyle(
                          color: formBlue,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        widget.registering
                            ? 'Create your account'
                            : 'Welcome back',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: formInk,
                        ),
                      ),
                      Text(
                        widget.registering
                            ? 'One place for your subscriptions and recurring bills.'
                            : 'Sign in to keep track of what you pay for.',
                        style: const TextStyle(color: formMuted, fontSize: 14),
                      ),
                      FormSection(
                        children: [
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 16,
                              children: [
                                FieldLabel(
                                  'Email',
                                  child: TextFormField(
                                    key: const Key('auth-email'),
                                    controller: _email,
                                    enabled: !widget.auth.busy,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    autocorrect: false,
                                    textCapitalization: TextCapitalization.none,
                                    decoration: formDecoration(
                                      hint: 'you@example.com',
                                    ),
                                    validator: (value) =>
                                        RegExp(
                                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                        ).hasMatch((value ?? '').trim())
                                        ? null
                                        : 'Enter a valid email address.',
                                  ),
                                ),
                                FieldLabel(
                                  'Password',
                                  child: TextFormField(
                                    key: const Key('auth-password'),
                                    controller: _password,
                                    enabled: !widget.auth.busy,
                                    obscureText: _hidePassword,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    autofillHints: [
                                      widget.registering
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    textInputAction: widget.registering
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    onFieldSubmitted: (_) {
                                      if (!widget.registering) _submit();
                                    },
                                    decoration: formDecoration(
                                      hint: widget.registering
                                          ? 'At least 6 characters'
                                          : 'Your password',
                                      suffix: IconButton(
                                        tooltip: _hidePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(
                                          () => _hidePassword = !_hidePassword,
                                        ),
                                        icon: Icon(
                                          _hidePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Enter your password.';
                                      }
                                      if (widget.registering &&
                                          value.length < 6) {
                                        return 'Use at least 6 characters.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                if (widget.registering)
                                  FieldLabel(
                                    'Confirm password',
                                    child: TextFormField(
                                      key: const Key('auth-confirmation'),
                                      controller: _confirmation,
                                      enabled: !widget.auth.busy,
                                      obscureText: _hidePassword,
                                      autocorrect: false,
                                      enableSuggestions: false,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
                                      decoration: formDecoration(
                                        hint: 'Enter your password again',
                                      ),
                                      validator: (value) =>
                                          value == _password.text
                                          ? null
                                          : 'Passwords do not match.',
                                    ),
                                  ),
                                if (widget.auth.error != null)
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      widget.auth.error!,
                                      key: const Key('auth-error'),
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                    ),
                                  ),
                                SizedBox(
                                  height: 52,
                                  child: FilledButton(
                                    key: const Key('auth-submit'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: formBlue,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: widget.auth.busy
                                        ? null
                                        : _submit,
                                    child: widget.auth.busy
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            widget.registering
                                                ? 'Create account'
                                                : 'Sign in',
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        key: const Key('auth-switch'),
                        onPressed: widget.auth.busy
                            ? null
                            : () {
                                widget.auth.clearError();
                                context.go(
                                  widget.registering
                                      ? AppRoutes.login
                                      : AppRoutes.register,
                                );
                              },
                        child: Text(
                          widget.registering
                              ? 'Already have an account? Sign in'
                              : 'New to SubVigil? Create an account',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
