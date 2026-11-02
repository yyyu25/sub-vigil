import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/pages/add_item_page.dart';
import 'package:sub_vigil/pages/home_page.dart';
import 'package:sub_vigil/pages/settings_page.dart';
import 'package:sub_vigil/pages/subscriptions_page.dart';
import 'package:sub_vigil/widgets/app_scaffold.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

class AppRoutes {
  static const home = '/home';
  static const subscriptions = '/subscriptions';
  static const addItem = '/add-item';
  static const settings = '/settings';
  static const subscriptionDetails = '/subscription-details';
  static const destinations = [home, subscriptions, addItem, settings];
}

GoRouter createAppRouter({required AppSettings settings}) => GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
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
          pageBuilder: (_, _) => const NoTransitionPage(child: HomePage()),
        ),
        GoRoute(
          path: AppRoutes.subscriptionDetails,
          name: 'subscriptionDetails',
          pageBuilder: (context, state) {
            final draft = state.extra as SubscriptionDraft;

            return NoTransitionPage(
              child: ListenableBuilder(
                listenable: settings,
                builder: (context, child) => AddItemPage(
                  initialDraft: draft,
                  initialReminderDays: settings.reminderDays,
                  voiceInputEnabled: settings.voiceInputEnabled,
                  notificationsEnabled: settings.notificationsEnabled,
                ),
              ),
            );
          },
        ),
        // The teammate's Subscriptions page will replace this placeholder.
        GoRoute(
          path: AppRoutes.subscriptions,
          name: 'subscriptions',
          pageBuilder: (_, _) =>
              const NoTransitionPage(child: SubscriptionsPage()),
        ),
        GoRoute(
          path: AppRoutes.addItem,
          name: 'addItem',
          pageBuilder: (_, _) => NoTransitionPage(
            child: ListenableBuilder(
              listenable: settings,
              builder: (_, _) => AddItemPage(
                initialReminderDays: settings.reminderDays,
                voiceInputEnabled: settings.voiceInputEnabled,
                notificationsEnabled: settings.notificationsEnabled,
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.settings,
          name: 'settings',
          pageBuilder: (_, _) =>
              NoTransitionPage(child: SettingsPage(settings: settings)),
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
