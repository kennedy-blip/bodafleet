import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bodafleet/integrations/home_beacon.dart';

void main() {
  test('fetches announcements from the configured public RPC', () async {
    final client = HomeBeaconClient(
      client: MockClient((request) async {
        expect(request.url.path,
            '/rest/v1/rpc/home_beacon_public_feed');
        expect(request.headers['apikey'],
            'sb_publishable_nHxMdQ3LWqSOVOjxZHDWhQ_T8f0uZO-');
        expect(jsonDecode(request.body), {
          'p_project_id': 'ebb8e3db-c808-4c60-af98-88481b79f020',
        });
        return http.Response(jsonEncode([
          {
            'id': 'notice-1',
            'title': 'Stage update',
            'message': 'New dispatch process',
            'kind': 'info',
            'starts_at': null,
            'ends_at': null,
          }
        ]), 200);
      }),
    );

    final feed = await client.fetchAnnouncements();
    expect(feed, hasLength(1));
    expect(feed.single.title, 'Stage update');
    client.close();
  });

  test('reads feedback and maintenance settings', () async {
    final client = HomeBeaconClient(
      client: MockClient((request) async => http.Response(
        jsonEncode({
          'maintenance_mode': true,
          'maintenance_message': 'Scheduled update',
          'feedback_enabled': true,
          'discoverable_count': 3,
        }),
        200,
      )),
    );

    final config = await client.fetchConfig();
    expect(config.maintenanceMode, isTrue);
    expect(config.maintenanceMessage, 'Scheduled update');
    expect(config.feedbackEnabled, isTrue);
    expect(config.discoverableCount, 3);
    client.close();
  });

  test('submits feedback using the public RPC contract', () async {
    final client = HomeBeaconClient(
      client: MockClient((request) async {
        expect(request.url.path,
            '/rest/v1/rpc/home_beacon_submit_feedback');
        expect(jsonDecode(request.body), {
          'p_project_id': 'ebb8e3db-c808-4c60-af98-88481b79f020',
          'p_category': 'idea',
          'p_message': 'Add route summaries',
          'p_sender_name': 'BodaFleet rider',
          'p_website': '',
        });
        return http.Response('true', 200);
      }),
    );

    expect(
      await client.submitFeedback(
        category: 'idea',
        message: 'Add route summaries',
        senderName: 'BodaFleet rider',
      ),
      isTrue,
    );
    client.close();
  });
}
