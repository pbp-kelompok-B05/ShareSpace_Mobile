import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/review/data/review_models.dart';
import 'package:sharespace_mobile/features/review/data/review_service.dart';

const _base = 'http://localhost:8000';
const _token = 'tok-123';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _page(List<Map<String, dynamic>> rows, {String? next}) => {
  'count': rows.length,
  'next': next,
  'previous': null,
  'results': rows,
};

final _myReview = {
  'id': 'r1',
  'loan_id': 'l1',
  'item_name': 'Raket',
  'reviewer': 'maxi',
  'reviewee': 'azka',
  'reviewer_role': 'borrower',
  'rating': 4,
  'comment': 'Ramah',
  'is_hidden': false,
  'can_edit': true,
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-01T10:00:00Z',
};

final _report = {
  'id': 'p1',
  'target_type': 'user',
  'target_id': '7',
  'target_label': 'azka',
  'reason': 'unresponsive',
  'reason_label': 'Pengguna tidak merespons',
  'description': 'Tidak membalas pesan selama tiga hari.',
  'status': 'pending',
  'status_label': 'Menunggu',
  'admin_note': '',
  'can_edit': true,
  'created_at': '2026-12-02T08:00:00Z',
  'updated_at': '2026-12-02T08:00:00Z',
};

ReviewService _service(MockClientHandler handler) =>
    ReviewService(client: MockClient(handler), baseUrl: _base);

void main() {
  group('ReviewService (GET)', () {
    test('fetchReputation memakai token dan mengurai ringkasan', () async {
      final service = _service((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.toString(),
          '$_base/api/review/users/azka/reputation/',
        );
        expect(request.headers['Authorization'], 'Token $_token');
        return _json({
          'username': 'azka',
          'average_rating': 4.5,
          'review_count': 2,
          'completed_count': 3,
          'score': 81,
          'level': {'key': 'good', 'label': 'Baik'},
          'distribution': [
            {'stars': 5, 'count': 1, 'percent': 50},
            {'stars': 4, 'count': 1, 'percent': 50},
          ],
        });
      });

      final reputation = await service.fetchReputation('azka', token: _token);

      expect(reputation.username, 'azka');
      expect(reputation.averageRating, 4.5);
      expect(reputation.score, 81);
      expect(reputation.level.label, 'Baik');
      expect(reputation.distribution.first.stars, 5);
    });

    test(
      'reputasi tanpa ulasan menerima average_rating dan score null',
      () async {
        final service = _service(
          (_) async => _json({
            'username': 'baru',
            'average_rating': null,
            'review_count': 0,
            'completed_count': 0,
            'score': null,
            'level': {'key': 'new', 'label': 'Pengguna baru'},
            'distribution': <Object>[],
          }),
        );

        final reputation = await service.fetchReputation('baru', token: _token);

        expect(reputation.averageRating, isNull);
        expect(reputation.score, isNull);
        expect(reputation.distribution, isEmpty);
      },
    );

    test(
      'fetchReceivedReviews mengirim nomor halaman dan membaca next',
      () async {
        final service = _service((request) async {
          expect(request.url.path, '/api/review/users/azka/reviews/');
          expect(request.url.queryParameters['page'], '2');
          return _json(
            _page([
              {
                'id': 'x',
                'reviewer': 'maxi',
                'rating': 5,
                'comment': '',
                'created_at': '2026-12-01T10:00:00Z',
              },
            ], next: '$_base/api/review/users/azka/reviews/?page=3'),
          );
        });

        final page = await service.fetchReceivedReviews(
          'azka',
          page: 2,
          token: _token,
        );

        expect(page.count, 1);
        expect(page.hasNext, isTrue);
        expect(page.results.single.reviewer, 'maxi');
        expect(page.results.single.createdAt, DateTime.utc(2026, 12, 1, 10));
      },
    );

    test('fetchMyReviews mengirim tab', () async {
      final service = _service((request) async {
        expect(request.url.path, '/api/review/reviews/mine/');
        expect(request.url.queryParameters['tab'], 'received');
        return _json(_page([_myReview]));
      });

      final page = await service.fetchMyReviews(
        ReviewTab.received,
        token: _token,
      );

      expect(page.results.single.reviewee, 'azka');
      expect(page.results.single.canEdit, isTrue);
      expect(page.hasNext, isFalse);
    });

    test('fetchPendingReviews membaca array transaksi', () async {
      final service = _service((request) async {
        expect(request.url.path, '/api/review/reviews/pending/');
        return _json([
          {
            'loan_id': 'l9',
            'item_name': 'Bor',
            'counterpart': 'fadhil',
            'role': 'lender',
          },
        ]);
      });

      final pending = await service.fetchPendingReviews(token: _token);

      expect(pending.single.loanId, 'l9');
      expect(pending.single.counterpart, 'fadhil');
      expect(pending.single.isBorrower, isFalse);
    });

    test('fetchReports mengirim filter status hanya jika dipilih', () async {
      final queries = <Map<String, String>>[];
      final service = _service((request) async {
        queries.add(request.url.queryParameters);
        return _json(_page([_report]));
      });

      final all = await service.fetchReports(token: _token);
      await service.fetchReports(status: 'pending', page: 2, token: _token);

      expect(all.results.single.reasonLabel, 'Pengguna tidak merespons');
      expect(queries.first, {'page': '1'});
      expect(queries.last, {'page': '2', 'status': 'pending'});
    });

    test('fetchReportChoices membaca alasan dan status', () async {
      final service = _service(
        (_) async => _json({
          'reasons': [
            {'value': 'other', 'label': 'Lainnya'},
          ],
          'statuses': [
            {'value': 'pending', 'label': 'Menunggu'},
          ],
        }),
      );

      final choices = await service.fetchReportChoices(token: _token);

      expect(choices.reasons.single.label, 'Lainnya');
      expect(choices.statuses.single.value, 'pending');
    });
  });

  group('ReviewService (tulis)', () {
    test('createReview mengirim rating dan komentar ke transaksi', () async {
      final service = _service((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/review/loans/l1/review/');
        expect(request.headers['Content-Type'], startsWith('application/json'));
        expect(jsonDecode(request.body), {'rating': 4, 'comment': 'Ramah'});
        return _json(_myReview, 201);
      });

      final review = await service.createReview(
        loanId: 'l1',
        rating: 4,
        comment: 'Ramah',
        token: _token,
      );

      expect(review.id, 'r1');
    });

    test(
      'updateReview memakai PATCH dan deleteReview memakai DELETE',
      () async {
        final calls = <String>[];
        final service = _service((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'DELETE') return http.Response('', 204);
          expect(jsonDecode(request.body), {'rating': 5, 'comment': 'Baik'});
          return _json(_myReview);
        });

        await service.updateReview(
          'r1',
          rating: 5,
          comment: 'Baik',
          token: _token,
        );
        await service.deleteReview('r1', token: _token);

        expect(calls, [
          'PATCH /api/review/reviews/r1/',
          'DELETE /api/review/reviews/r1/',
        ]);
      },
    );

    test('createReport, updateReport, dan deleteReport', () async {
      final calls = <String>[];
      final service = _service((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'DELETE') return http.Response('', 204);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.method == 'POST') {
          expect(body, {
            'target_type': 'user',
            'target_id': 'azka',
            'reason': 'unresponsive',
            'description': 'Tidak membalas pesan selama tiga hari.',
          });
          return _json(_report, 201);
        }
        expect(body, {
          'reason': 'other',
          'description': 'Deskripsi baru yang cukup panjang.',
        });
        return _json(_report);
      });

      final created = await service.createReport(
        targetType: ReportTargetType.user,
        targetId: 'azka',
        reason: 'unresponsive',
        description: 'Tidak membalas pesan selama tiga hari.',
        token: _token,
      );
      await service.updateReport(
        created.id,
        reason: 'other',
        description: 'Deskripsi baru yang cukup panjang.',
        token: _token,
      );
      await service.deleteReport(created.id, token: _token);

      expect(calls, [
        'POST /api/review/reports/',
        'PATCH /api/review/reports/p1/',
        'DELETE /api/review/reports/p1/',
      ]);
    });
  });

  group('ReviewService (galat)', () {
    test('400 memakai pesan validasi pertama dari server', () async {
      final service = _service(
        (_) async => _json({
          'description': ['Pastikan isian ini paling sedikit 20 karakter.'],
        }, 400),
      );

      await expectLater(
        service.createReport(
          targetType: ReportTargetType.item,
          targetId: '1',
          reason: 'other',
          description: 'pendek',
          token: _token,
        ),
        throwsA(
          isA<ReviewApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', contains('20 karakter')),
        ),
      );
    });

    test('401 ditandai sebagai sesi kedaluwarsa', () async {
      final service = _service(
        (_) async => _json({'detail': 'Token tidak valid.'}, 401),
      );

      await expectLater(
        service.fetchPendingReviews(token: _token),
        throwsA(
          isA<ReviewApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );
    });

    test('500 dengan body HTML memakai pesan umum', () async {
      final service = _service(
        (_) async => http.Response('<html>error</html>', 500),
      );

      await expectLater(
        service.fetchReportChoices(token: _token),
        throwsA(
          isA<ReviewApiException>().having(
            (e) => e.message,
            'message',
            contains('server'),
          ),
        ),
      );
    });

    test('gangguan jaringan menjadi ReviewApiException', () async {
      final service = _service(
        (_) async => throw http.ClientException('offline'),
      );

      await expectLater(
        service.fetchMyReviews(ReviewTab.written, token: _token),
        throwsA(
          isA<ReviewApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            0,
          ),
        ),
      );
    });
  });
}
