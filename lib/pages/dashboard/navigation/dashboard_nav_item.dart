import 'package:flutter/widgets.dart';

/// One sidebar entry. The dashboard builds the list of entries and the list
/// of pages together, so the sidebar index always matches the page shown.
class DashboardNavItem {
  final IconData icon;
  final String label;

  const DashboardNavItem(this.icon, this.label);
}
