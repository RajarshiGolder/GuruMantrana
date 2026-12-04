// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'theme.dart';
import 'routes.dart';

class MantranaApp extends StatelessWidget {
  const MantranaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guru Mantrana',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
    );
  }
}
