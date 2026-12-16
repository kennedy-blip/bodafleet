import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bodafleet/models/models.dart';
import 'package:bodafleet/mobility/engine.dart';
import 'package:bodafleet/storage/store.dart';
import 'package:bodafleet/screens/beacon_screen.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final FleetStore store;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  final paid = TextEditingController();
  final fuel = TextEditingController(text: '300');
  final odo = TextEditingController();
  Bike? selected;
  Channel channel = Channel.mpesa;
  String query = '';

  double number(String value) => double.tryParse(value.trim()) ?? 0;

  @override
  void dispose() {
    paid.dispose();
    fuel.dispose();
    odo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_shift(), _fleet(), _ledger(), const BeaconScreen(), _settings()];
    final wide = MediaQuery.sizeOf(context).width > 850;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: tab,
                onDestinationSelected: (value) => setState(() => tab = value),
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.speed),
                    label: Text('Shift Calc'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.two_wheeler),
                    label: Text('Fleet'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.receipt_long),
                    label: Text('Remittances'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.campaign_outlined),
                    label: Text('Beacon'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings),
                    label: Text('Settings'),
                  ),
                ],
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(tab),
                  child: pages[tab],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (value) => setState(() => tab = value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.speed),
                  label: 'Shift Calc',
                ),
                NavigationDestination(
                  icon: Icon(Icons.two_wheeler),
                  label: 'Bikes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long),
                  label: 'Remittances',
                ),
                NavigationDestination(
                  icon: Icon(Icons.campaign_outlined),
                  label: 'Beacon',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }

  Widget _page(String title, String subtitle, Widget content) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(subtitle),
        const SizedBox(height: 18),
        content,
      ],
    );
  }

  Widget _panel(Widget child) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      );

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _shift() {
    final bikes = widget.store.bikes;
    if (selected == null && bikes.isNotEmpty) selected = bikes.first;
    final bike = bikes.isEmpty
        ? null
        : bikes.firstWhere(
            (item) => item.id == selected?.id,
            orElse: () => bikes.first,
          );
    final target = bike?.target ?? 500;
    final result = MobilityEngine.estimate(
      target,
      number(paid.text),
      number(fuel.text),
      bike?.loan ?? 0,
    );

    return _page(
      'Shift command',
      'Remittance, fuel and service estimator · KES',
      _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (bikes.isEmpty)
              const Text('Register a bike in Fleet to begin.')
            else
              DropdownButtonFormField<Bike>(
                initialValue: bike,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bike / rider'),
                items: bikes
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text('${item.plate} · ${item.rider}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selected = value),
              ),
            _numberField(paid, 'Amount remitted (KES)'),
            _numberField(fuel, 'Fuel spend (KES)'),
            _numberField(odo, 'Current odometer (km)'),
            DropdownButtonFormField<Channel>(
              initialValue: channel,
              decoration: const InputDecoration(labelText: 'Payment channel'),
              items: const [
                DropdownMenuItem(
                  value: Channel.mpesa,
                  child: Text('M-Pesa'),
                ),
                DropdownMenuItem(value: Channel.cash, child: Text('Cash')),
              ],
              onChanged: (value) =>
                  setState(() => channel = value ?? Channel.mpesa),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: bike == null ? null : () => _record(bike, target),
              icon: const Icon(Icons.save),
              label: const Text('Save shift offline'),
            ),
            const Divider(height: 28),
            Text('Shortfall: KES ${result.shortfall.toStringAsFixed(0)}'),
            Text('Surplus: KES ${result.surplus.toStringAsFixed(0)}'),
            Text('Net after fuel: KES ${result.net.toStringAsFixed(0)}'),
            Text('Estimated payoff: ${result.days} target-days'),
            if (bike != null) ...[
              const SizedBox(height: 12),
              for (final service in MobilityEngine.services(bike))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(service.name),
                  subtitle: Text(
                    '${service.km.toStringAsFixed(0)} km remaining',
                  ),
                  trailing: Text(service.state),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _record(Bike bike, double target) async {
    final reading = number(odo.text);
    if (reading < bike.odo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Odometer cannot move backwards.')),
      );
      return;
    }
    await widget.store.addEntry(
      Entry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        bikeId: bike.id,
        rider: bike.rider,
        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        target: target,
        paid: number(paid.text),
        fuel: number(fuel.text),
        odo: reading,
        channel: channel,
        note: 'Shift / stage remittance',
      ),
    );
    paid.clear();
    odo.clear();
    if (mounted) setState(() {});
  }

  Widget _fleet() {
    final bikes = widget.store.bikes;
    return Scaffold(
      floatingActionButton: widget.store.owner
          ? FloatingActionButton.extended(
              onPressed: _addBike,
              icon: const Icon(Icons.add),
              label: const Text('Add bike'),
            )
          : null,
      body: _page(
        'Bikes & riders',
        'Stage roster and maintenance watch',
        Column(
          children: [
            if (bikes.isEmpty)
              _panel(const Text('No bikes registered yet. Add the first bike.')),
            for (final bike in bikes)
              _panel(
                ExpansionTile(
                  title: Text(bike.plate),
                  subtitle: Text('${bike.rider} · ${bike.stage} / ${bike.bay}'),
                  children: [
                    ListTile(
                      title: Text('Phone: ${bike.phone}'),
                      subtitle: Text(
                        'Odometer: ${bike.odo.toStringAsFixed(0)} km',
                      ),
                    ),
                    ListTile(
                      title: Text('Loan: KES ${bike.loan.toStringAsFixed(0)}'),
                      subtitle: Text(
                        'Daily target: KES ${bike.target.toStringAsFixed(0)}',
                      ),
                    ),
                    for (final service in MobilityEngine.services(bike))
                      ListTile(
                        title: Text(service.name),
                        subtitle: Text(
                          '${service.km.toStringAsFixed(0)} km remaining',
                        ),
                        trailing: Text(service.state),
                      ),
                    Wrap(
                      children: [
                        if (widget.store.owner)
                          TextButton(
                            onPressed: () => _editBike(bike),
                            child: const Text('Edit loan / target'),
                          ),
                        TextButton(
                          onPressed: () => _service(bike),
                          child: const Text('Log service'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _addBike() async {
    final fields = List.generate(8, (_) => TextEditingController());
    const labels = [
      'Plate',
      'Rider',
      'Phone',
      'Stage',
      'Bay',
      'Daily target',
      'Loan balance',
      'Odometer',
    ];
    fields[3].text = 'Main Stage';
    fields[4].text = 'A1';
    fields[5].text = '500';
    fields[6].text = '45000';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Register bike'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < fields.length; index++)
                TextField(
                  controller: fields[index],
                  decoration: InputDecoration(labelText: labels[index]),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true &&
        fields[0].text.trim().isNotEmpty &&
        fields[1].text.trim().isNotEmpty) {
      await widget.store.addBike(
        Bike(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          plate: fields[0].text.trim().toUpperCase(),
          rider: fields[1].text.trim(),
          phone: fields[2].text.trim(),
          stage: fields[3].text.trim(),
          bay: fields[4].text.trim(),
          target: number(fields[5].text),
          loan: number(fields[6].text),
          odo: number(fields[7].text),
        ),
      );
    }
    for (final field in fields) {
      field.dispose();
    }
    if (mounted) setState(() {});
  }

  Future<void> _editBike(Bike bike) async {
    final target = TextEditingController(text: bike.target.toString());
    final loan = TextEditingController(text: bike.loan.toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit ${bike.plate}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily target'),
            ),
            TextField(
              controller: loan,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Loan balance'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      bike.target = number(target.text);
      bike.loan = number(loan.text);
      await widget.store.updateBike(bike);
    }
    target.dispose();
    loan.dispose();
  }

  Future<void> _service(Bike bike) async {
    final reading = TextEditingController(text: bike.odo.toString());
    final service = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log service'),
        content: TextField(
          controller: reading,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Odometer reading'),
        ),
        actions: [
          for (final name in ['Oil', 'Chain', 'Brakes'])
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, name),
              child: Text(name),
            ),
        ],
      ),
    );
    final km = double.tryParse(reading.text);
    if (service != null && km != null && km >= bike.odo) {
      bike.odo = km;
      if (service == 'Oil') bike.oil = km;
      if (service == 'Chain') bike.chain = km;
      if (service == 'Brakes') bike.brakes = km;
      await widget.store.updateBike(bike);
    }
    reading.dispose();
  }

  Widget _ledger() {
    final entries = widget.store.entries.where((entry) {
      final text = '${entry.rider} ${entry.date}'.toLowerCase();
      return text.contains(query.toLowerCase());
    }).toList();

    return _page(
      'Remittance ledger',
      'Daily collections, arrears and stage runs',
      Column(
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search rider or date',
            ),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 12),
          for (final entry in entries)
            _panel(
              ListTile(
                title: Text('${entry.rider} · ${entry.status}'),
                subtitle: Text(
                  '${entry.date} · ${entry.channel.name.toUpperCase()} · '
                  'KES ${entry.paid.toStringAsFixed(0)} / '
                  '${entry.target.toStringAsFixed(0)} · '
                  'fuel ${entry.fuel.toStringAsFixed(0)}',
                ),
                trailing: widget.store.owner
                    ? IconButton(
                        onPressed: () => widget.store.deleteEntry(entry.id),
                        icon: const Icon(Icons.delete_outline),
                      )
                    : null,
              ),
            ),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No remittance records match this search.'),
            ),
        ],
      ),
    );
  }

  Widget _settings() {
    return _page(
      'Control room',
      'Access, appearance and device tools',
      Column(
        children: [
          _panel(
            Column(
              children: [
                const Text('Operator role'),
                SegmentedButton<Role>(
                  segments: const [
                    ButtonSegment(
                      value: Role.owner,
                      label: Text('Owner'),
                    ),
                    ButtonSegment(
                      value: Role.marshal,
                      label: Text('Marshal'),
                    ),
                  ],
                  selected: {widget.store.role},
                  onSelectionChanged: (value) =>
                      widget.store.setRole(value.first),
                ),
                Text(
                  widget.store.owner
                      ? 'Owner privileges active'
                      : 'Marshal: historical deletion and loan edits disabled',
                ),
              ],
            ),
          ),
          _panel(
            Column(
              children: [
                const Text('Appearance'),
                for (final mode in ['dark', 'light', 'system'])
                  RadioListTile<String>(
                    value: mode,
                    groupValue: widget.store.theme,
                    title: Text(
                      mode == 'dark'
                          ? 'Throttle Obsidian'
                          : mode == 'light'
                              ? 'Daylight Stage'
                              : 'System default',
                    ),
                    onChanged: (value) {
                      if (value != null) widget.store.setTheme(value);
                    },
                  ),
              ],
            ),
          ),
          _panel(Text(widget.store.storageStatus)),
          _panel(
            FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse('/downloads/bodafleet.apk');
                final opened = await launchUrl(
                  uri,
                  mode: LaunchMode.platformDefault,
                );
                if (!opened && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'APK is not published yet. Add '
                        'public/downloads/bodafleet.apk and redeploy.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.android),
              label: const Text('Download Android APK'),
            ),
          ),
          if (widget.store.owner)
            _panel(
              ListTile(
                title: const Text('Clear remittance history'),
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Clear local history?'),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) await widget.store.clear();
                },
              ),
            ),
        ],
      ),
    );
  }
}
