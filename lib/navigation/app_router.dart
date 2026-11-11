import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/pages/auth_page.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/pages/add_item_page.dart';
import 'package:sub_vigil/pages/home_page.dart';
import 'package:sub_vigil/pages/settings_page.dart';
import 'package:sub_vigil/pages/subscriptions_page.dart';
import 'package:sub_vigil/widgets/app_scaffold.dart';
import 'package:sub_vigil/state/subscription_session.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/notifications/push_controller.dart';
import 'package:sub_vigil/voice/voice_recognizer.dart';

class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const loading = '/loading';
  static const home = '/home';
  static const subscriptions = '/subscriptions';
  static const addItem = '/add-item';
  static const settings = '/settings';
  static const subscriptionDetails = '/subscription-details';
  static const destinations = [home, subscriptions, addItem, settings];
}

GoRouter createAppRouter({
  required AppSettings settings,
  required AuthController auth,
  required SubscriptionSession? subscriptionSession,
  required VoiceRecognizer voiceRecognizer,
  PushController? push,
  GlobalKey<NavigatorState>? navigatorKey,
}) => GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: AppRoutes.home,
  refreshListenable: auth,
  redirect: (context, state) {
    final path = state.uri.path;
    final authPage = path == AppRoutes.login || path == AppRoutes.register;
    if (!auth.initialized) {
      return path == AppRoutes.loading ? null : AppRoutes.loading;
    }
    if (auth.user == null) return authPage ? null : AppRoutes.login;
    if (authPage || path == AppRoutes.loading) return AppRoutes.home;
    if (path == AppRoutes.subscriptionDetails && state.extra is! Subscription) {
      return AppRoutes.subscriptions;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.loading,
      pageBuilder: (_, state) => NoTransitionPage(
        key: state.pageKey,
        child: const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (_, state) => NoTransitionPage(
        key: state.pageKey,
        child: AuthPage(auth: auth),
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      pageBuilder: (_, state) => NoTransitionPage(
        key: state.pageKey,
        child: AuthPage(auth: auth, registering: true),
      ),
    ),
    GoRoute(path: '/', redirect: (_, _) => AppRoutes.home),
    ShellRoute(
      builder: (context, state, child) {
        final isSubscriptionDetails =
            state.uri.path == AppRoutes.subscriptionDetails;
        final index = state.uri.path == AppRoutes.subscriptionDetails
            ? 1
            : AppRoutes.destinations.indexOf(state.uri.path);
        final (title, subtitle) = switch (state.uri.path) {
          AppRoutes.addItem => (
            'Add item',
            'A few details now. Fewer surprises later.',
          ),
          AppRoutes.subscriptions => (
            'Subscriptions',
            'Your recurring payments, in one place.',
          ),
          AppRoutes.subscriptionDetails => (
            'Details',
            'Review and manage your subscription.',
          ),
          AppRoutes.settings => (
            'Settings',
            'Your preferences, all in one place.',
          ),
          _ => ('Home', 'Your subscriptions, at a glance.'),
        };
        return ListenableBuilder(
          listenable: settings,
          child: child,
          builder: (context, child) => AppScaffold(
            title: title,
            subtitle: subtitle,
            selectedIndex: index < 0 ? 0 : index,
            onDestinationSelected: (i) => context.go(AppRoutes.destinations[i]),
            isPro: settings.isProPreview,
            showBackButton: isSubscriptionDetails,
            child: child!,
          ),
        );
      },
      routes: [
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          pageBuilder: (_, _) {
            final controller = subscriptionSession?.controller;
            return NoTransitionPage(
              child: controller == null
                  ? const Center(child: Text('Subscription data unavailable.'))
                  : HomePage(controller: controller),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.subscriptionDetails,
          name: 'subscriptionDetails',
          pageBuilder: (context, state) {
            final subscription = state.extra as Subscription;
            final controller = subscriptionSession?.controller;

            return NoTransitionPage(
              child: controller == null
                  ? const Center(child: Text('Subscription data unavailable.'))
                  : ListenableBuilder(
                      listenable: settings,
                      builder: (context, child) => AddItemPage(
                        initialSubscription: subscription,
                        voiceRecognizer: voiceRecognizer,
                        onUpdate: controller.updateSubscription,
                        onDelete: controller.deleteSubscription,
                        initialReminderDays: settings.reminderDays,
                        voiceInputEnabled: settings.voiceInputEnabled,
                        notificationsEnabled: settings.notificationsEnabled,
                      ),
                    ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.subscriptions,
          name: 'subscriptions',
          pageBuilder: (_, _) {
            final controller = subscriptionSession?.controller;
            return NoTransitionPage(
              child: controller == null
                  ? const Center(child: Text('Subscription data unavailable.'))
                  : SubscriptionsPage(controller: controller),
            );
          },
        ),

        GoRoute(
          path: AppRoutes.addItem,
          name: 'addItem',
          pageBuilder: (_, _) {
            final controller = subscriptionSession?.controller;

            return NoTransitionPage(
              child: controller == null
                  ? const Center(child: Text('Subscription data unavailable.'))
                  : ListenableBuilder(
                      listenable: settings,
                      builder: (_, _) => settings.loadingReminders
                          ? const Center(child: CircularProgressIndicator())
                          : AddItemPage(
                              onSaved: controller.addSubscription,
                              voiceRecognizer: voiceRecognizer,
                              initialReminderDays: settings.reminderDays,
                              voiceInputEnabled: settings.voiceInputEnabled,
                              notificationsEnabled:
                                  settings.notificationsEnabled,
                            ),
                    ),
            );
          },
        ),

        GoRoute(
          path: AppRoutes.settings,
          name: 'settings',
          pageBuilder: (_, _) => NoTransitionPage(
            child: SettingsPage(settings: settings, auth: auth, push: push),
          ),
        ),
      ],
    ),
  ],
  errorBuilder: (context, _) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => context.go(AppRoutes.home),
        child: const Text('Page not found. Back to Home'),
      ),
    ),
  ),
);
