import 'dart:convert';

import 'package:http/http.dart' as http;

/// Public Home Beacon REST client. Contains only client-safe project settings.
class HomeBeaconClient {
  HomeBeaconClient({
    http.Client? client,
    this.projectId = 'ebb8e3db-c808-4c60-af98-88481b79f020',
    this.supabaseUrl = 'https://suaukmetnxjciwmejofj.supabase.co',
    this.publishableKey = 'sb_publishable_nHxMdQ3LWqSOVOjxZHDWhQ_T8f0uZO-',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String projectId;
  final String supabaseUrl;
  final String publishableKey;

  Uri _endpoint(String function) =>
      Uri.parse('$supabaseUrl/rest/v1/rpc/$function');

  Future<dynamic> _post(String function, Map<String, dynamic> payload) async {
    final response = await _client
        .post(
          _endpoint(function),
          headers: {
            'apikey': publishableKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HomeBeaconException(
        'Home Beacon request failed (HTTP ${response.statusCode}).',
      );
    }
    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<List<BeaconAnnouncement>> fetchAnnouncements() async {
    final data = await _post('home_beacon_public_feed', {
      'p_project_id': projectId,
    });
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => BeaconAnnouncement.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList();
  }

  Future<BeaconConfig> fetchConfig() async {
    final data = await _post('home_beacon_public_config', {
      'p_project_id': projectId,
    });
    if (data is List && data.isNotEmpty && data.first is Map) {
      return BeaconConfig.fromJson(
        Map<String, dynamic>.from(data.first as Map),
      );
    }
    if (data is Map) {
      return BeaconConfig.fromJson(Map<String, dynamic>.from(data));
    }
    return const BeaconConfig();
  }

  Future<bool> submitFeedback({
    required String category,
    required String message,
    required String senderName,
  }) async {
    final data = await _post('home_beacon_submit_feedback', {
      'p_project_id': projectId,
      'p_category': category,
      'p_message': message,
      'p_sender_name': senderName,
      'p_website': '',
    });
    return data == true;
  }

  void close() => _client.close();
}

class HomeBeaconException implements Exception {
  const HomeBeaconException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BeaconAnnouncement {
  const BeaconAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.kind,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String title;
  final String message;
  final String kind;
  final DateTime? startsAt;
  final DateTime? endsAt;

  factory BeaconAnnouncement.fromJson(Map<String, dynamic> json) =>
      BeaconAnnouncement(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? 'Announcement',
        message: json['message']?.toString() ?? '',
        kind: json['kind']?.toString() ?? 'info',
        startsAt: DateTime.tryParse(json['starts_at']?.toString() ?? ''),
        endsAt: DateTime.tryParse(json['ends_at']?.toString() ?? ''),
      );
}

class BeaconConfig {
  const BeaconConfig({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.feedbackEnabled = false,
    this.discoverableCount = 0,
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final bool feedbackEnabled;
  final int discoverableCount;

  factory BeaconConfig.fromJson(Map<String, dynamic> json) => BeaconConfig(
        maintenanceMode: json['maintenance_mode'] == true,
        maintenanceMessage: json['maintenance_message']?.toString() ?? '',
        feedbackEnabled: json['feedback_enabled'] == true,
        discoverableCount:
            int.tryParse(json['discoverable_count']?.toString() ?? '') ?? 0,
      );
}
