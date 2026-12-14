import 'package:flutter/material.dart';
import 'billing_view.dart';
import 'customers_view.dart';
import 'history_view.dart';
import 'offers_view.dart';
import 'settings_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  static const _dests = [
    (Icons.receipt_long, 'Billing'),
    (Icons.people, 'Customers'),
    (Icons.local_offer, 'Offers'),
    (Icons.history, 'History'),
    (Icons.settings, 'Settings'),
  ];

  Widget _page() {
    switch (_index) {
      case 0:
        return const BillingView();
      case 1:
        return const CustomersView();
      case 2:
        return const OffersView();
      case 3:
        return const HistoryView();
      default:
        return const SettingsView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 800;
      return Scaffold(
        appBar: AppBar(
          title: Image.asset(
            'assets/dune_women_logo.png',
            height: 46,
            width: 150,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
          ),
          centerTitle: false,
        ),
        body: wide
            ? Row(children: [
                NavigationRail(
                  selectedIndex: _index,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: [
                    for (final d in _dests)
                      NavigationRailDestination(
                          icon: Icon(d.$1), label: Text(d.$2))
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _page()),
              ])
            : _page(),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _index,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  for (final d in _dests)
                    NavigationDestination(icon: Icon(d.$1), label: d.$2)
                ],
              ),
      );
    });
  }
}
