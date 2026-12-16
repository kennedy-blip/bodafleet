import 'package:flutter/material.dart';

import 'package:bodafleet/integrations/home_beacon.dart';

class BeaconScreen extends StatefulWidget {
  const BeaconScreen({super.key});

  @override
  State<BeaconScreen> createState() => _BeaconScreenState();
}

class _BeaconScreenState extends State<BeaconScreen> {
  final client = HomeBeaconClient();
  final sender = TextEditingController();
  final message = TextEditingController();
  String category = 'idea';
  List<BeaconAnnouncement> announcements = const [];
  BeaconConfig config = const BeaconConfig();
  bool loading = true;
  bool sending = false;
  String? error;
  String? notice;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    sender.dispose();
    message.dispose();
    client.close();
    super.dispose();
  }

  Future<void> refresh() async {
    setState(() {
      loading = true;
      error = null;
      notice = null;
    });
    try {
      final results = await Future.wait([
        client.fetchAnnouncements(),
        client.fetchConfig(),
      ]);
      if (!mounted) return;
      setState(() {
        announcements = results[0] as List<BeaconAnnouncement>;
        config = results[1] as BeaconConfig;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  Future<void> submit() async {
    final name = sender.text.trim();
    final text = message.text.trim();
    if (name.isEmpty || name.length > 80 || text.isEmpty || text.length > 1200) {
      setState(() => notice =
          'Enter your name (up to 80 characters) and feedback (up to 1,200).');
      return;
    }
    setState(() {
      sending = true;
      notice = null;
    });
    try {
      final accepted = await client.submitFeedback(
        category: category,
        message: text,
        senderName: name,
      );
      if (!mounted) return;
      setState(() {
        sending = false;
        notice = accepted
            ? 'Thank you. Your feedback was submitted.'
            : 'Feedback was not accepted. Please try again later.';
      });
      if (accepted) message.clear();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        sending = false;
        notice = 'Could not submit feedback: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Home Beacon',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'Refresh announcements',
                  onPressed: loading ? null : refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const Text('House announcements and visitor feedback'),
            const SizedBox(height: 16),
            if (config.maintenanceMode)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.construction),
                  title: const Text('Maintenance notice'),
                  subtitle: Text(config.maintenanceMessage.isEmpty
                      ? 'This service is currently under maintenance.'
                      : config.maintenanceMessage),
                ),
              ),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_off),
                  title: const Text('Beacon is currently unavailable'),
                  subtitle: Text(error!),
                  trailing: TextButton(
                    onPressed: refresh,
                    child: const Text('Retry'),
                  ),
                ),
              ),
            if (!loading && error == null && announcements.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.campaign_outlined),
                  title: Text('No current announcements'),
                  subtitle: Text('New notices from this house will appear here.'),
                ),
              ),
            for (final item in announcements)
              Card(
                child: ListTile(
                  leading: Icon(item.kind.toLowerCase().contains('alert')
                      ? Icons.warning_amber
                      : Icons.campaign_outlined),
                  title: Text(item.title),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(item.message),
                  ),
                ),
              ),
            if (config.feedbackEnabled) ...[
              const SizedBox(height: 18),
              Text('Send feedback',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: sender,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                          hintText: 'Name or organization',
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(value: 'idea', child: Text('Idea')),
                          DropdownMenuItem(value: 'issue', child: Text('Issue')),
                          DropdownMenuItem(value: 'other', child: Text('Other')),
                        ],
                        onChanged: (value) =>
                            setState(() => category = value ?? 'idea'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: message,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 1200,
                        decoration: const InputDecoration(
                          labelText: 'Your feedback',
                          alignLabelWithHint: true,
                        ),
                      ),
                      if (notice != null) ...[
                        const SizedBox(height: 8),
                        Text(notice!),
                      ],
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: sending ? null : submit,
                        icon: sending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send),
                        label: Text(sending ? 'Sending…' : 'Submit feedback'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
