// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../pages/auth/login_page.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/guardian_guest/guardian_guest_search_page.dart';

class AppRoutes {
  static const String login = '/';
  static const String dashboard = '/dashboard';
  static const String guardianSearch = '/guardian-search';
  
  static Map<String, WidgetBuilder> get routes => {
    login: (context) => const LoginPage(),
    dashboard: (context) => const DashboardPage(),
    guardianSearch: (context) => const GuardianGuestSearchPage(),
  };
}
