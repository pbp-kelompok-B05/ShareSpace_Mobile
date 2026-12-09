import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/cod/data/cod_api_client.dart';
import 'package:sharespace_mobile/features/cod/models/cod_location.dart';
import 'package:sharespace_mobile/screens/cod_screen.dart';

/// Contoh respons lokasi COD dari server (latitude/longitude berupa string).
const _locationJson = {
  'id': 'b84f26f4-529c-41d3-8263-a5bbaae6a644',
  'name': 'FKM Park',
  'address': '',
  'latitude': '-6.362233',
  'longitude': '106.829469',
  'notes': '',
  'created_by': 10,
  'created_at': '2026-12-07T12:48:42.516912Z',
  'updated_at': '2026-12-07T12:48:42.517332Z',
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

CodApiClient _api(MockClientHandler handler) =>
    CodApiClient(baseUrl: 'https://contoh.test', client: MockClient(handler));

void main() {
  group('CodApiClient', () {
    test(
      'fetchLocations mengurai array JSON dan mengirim header Token',
      () async {
        late http.Request sent;
        final api = _api((request) async {
          sent = request;
          return _json([_locationJson]);
        });

        final result = await api.fetchLocations(token: 'abc');

        expect(sent.url.toString(), 'https://contoh.test/api/cod/locations/');
        expect(sent.headers['Authorization'], 'Token abc');
        expect(result, hasLength(1));
        expect(result.first.name, 'FKM Park');
        expect(result.first.latitude, closeTo(-6.362233, 1e-6));
        expect(result.first.createdBy, 10);
        expect(result.first.addressLabel, 'Alamat belum tersedia');
      },
    );

    test(
      'createLocation mengirim body JSON dan mengurai respons 201',
      () async {
        late http.Request sent;
        final api = _api((request) async {
          sent = request;
          return _json(_locationJson, 201);
        });

        final created = await api.createLocation(
          token: 'abc',
          location: const CodLocation(
            name: 'FKM Park',
            address: '',
            latitude: -6.362233,
            longitude: 106.829469,
          ),
        );

        final body = jsonDecode(sent.body) as Map<String, dynamic>;
        expect(sent.method, 'POST');
        expect(body['name'], 'FKM Park');
        expect(body['latitude'], '-6.362233');
        expect(created.id, 'b84f26f4-529c-41d3-8263-a5bbaae6a644');
      },
    );

    test(
      'searchPlaces menyusun query dan mengurai respons berhalaman',
      () async {
        late http.Request sent;
        final api = _api((request) async {
          sent = request;
          return _json({
            'count': 15025,
            'next': 'http://contoh.test/api/cod/places/?page=2',
            'previous': null,
            'results': [
              {
                'osm_id': 'node/1',
                'name': 'Warkop Contoh',
                'address': '',
                'kind': 'cafe',
                'latitude': -6.4087908,
                'longitude': 106.8771142,
                'distance_meters': 350.0,
              },
            ],
          });
        });

        final page = await api.searchPlaces(
          token: 'abc',
          keyword: ' kopi ',
          kind: 'cafe',
          latitude: -6.3653,
          longitude: 106.8315,
          radius: 2000,
        );

        final query = sent.url.queryParameters;
        expect(sent.url.path, '/api/cod/places/');
        expect(query['keyword'], 'kopi');
        expect(query['kind'], 'cafe');
        expect(query['radius'], '2000');
        expect(query['page'], '1');
        expect(page.count, 15025);
        expect(page.hasNext, isTrue);
        expect(page.results.single.kindLabel, 'Kafe');
        expect(page.results.single.distanceLabel, '350 m');

        // kind "all" dan koordinat kosong tidak ikut dikirim.
        await api.searchPlaces(token: 'abc');
        expect(sent.url.queryParameters.containsKey('kind'), isFalse);
        expect(sent.url.queryParameters.containsKey('latitude'), isFalse);
      },
    );

    test(
      'fetchPlacesByUrl memaksa alamat halaman berikutnya memakai baseUrl',
      () async {
        late http.Request sent;
        final api = _api((request) async {
          sent = request;
          return _json({
            'count': 0,
            'next': null,
            'previous': null,
            'results': <Object>[],
          });
        });

        await api.fetchPlacesByUrl(
          token: 'abc',
          pageUrl: 'http://lain.test/api/cod/places/?page=2',
        );

        expect(
          sent.url.toString(),
          'https://contoh.test/api/cod/places/?page=2',
        );
      },
    );

    test(
      'galat 401 menjadi loginRequired dan 409 menjadi status 409',
      () async {
        final unauthorized = _api(
          (_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 401),
        );
        await expectLater(
          unauthorized.fetchLocations(token: ''),
          throwsA(
            isA<CodApiException>().having(
              (e) => e.loginRequired,
              'loginRequired',
              isTrue,
            ),
          ),
        );

        final conflict = _api((_) async => _json({'detail': 'dipakai'}, 409));
        await expectLater(
          conflict.deleteLocation(token: 'abc', locationId: 'x'),
          throwsA(
            isA<CodApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              409,
            ),
          ),
        );
      },
    );
  });

  group('CodScreen', () {
    testWidgets(
      'tamu melihat ajakan masuk tanpa memanggil API (lebar 320 px)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        var apiCalls = 0;
        var loginTapped = false;
        final api = CodApiClient(
          client: MockClient((_) async {
            apiCalls++;
            return _json([]);
          }),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CodScreen(
                apiClient: api,
                onLoginRequested: () => loginTapped = true,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Peta Lokasi COD'), findsOneWidget);
        expect(find.text('Masuk untuk melanjutkan'), findsOneWidget);
        expect(apiCalls, 0);
        expect(tester.takeException(), isNull);

        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        expect(loginTapped, isTrue);
      },
    );
  });
}
