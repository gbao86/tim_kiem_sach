import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tim_kiem_sach/models/book.dart';
import 'package:tim_kiem_sach/models/search_history.dart';
import 'package:tim_kiem_sach/models/stat_item.dart';
import 'package:tim_kiem_sach/models/user_model.dart';
import 'package:tim_kiem_sach/widgets/loading_indicator.dart';
import 'package:tim_kiem_sach/widgets/search_bar.dart';

void main() {
  group('Model parsing tests', () {
    test('Book.fromJson upgrades http thumbnail and handles empty authors', () {
      final book = Book.fromJson({
        'id': 'b1',
        'volumeInfo': {
          'title': 'Test Book',
          'authors': <String>[],
          'imageLinks': {
            'thumbnail': 'http://books.google.com/thumb.jpg',
          },
          'averageRating': 4.5,
        },
      });

      expect(book.id, 'b1');
      expect(book.authors, ['Không rõ tác giả']);
      expect(book.thumbnail, 'https://books.google.com/thumb.jpg');
      expect(book.rating, 4.5);
    });

    test('UserModel equality compares by uid', () {
      final u1 = UserModel(uid: 'u1', email: 'a@test.com', role: 'user');
      final u2 = UserModel(uid: 'u1', email: 'b@test.com', role: 'admin');
      final u3 = UserModel(uid: 'u2', email: 'a@test.com', role: 'user');

      expect(u1 == u2, isTrue);
      expect(u1.hashCode, u2.hashCode);
      expect(u1 == u3, isFalse);
    });

    test('SearchHistory.fromJson handles null fields safely', () {
      final item = SearchHistory.fromJson({'timestamp': null});
      expect(item.id, '');
      expect(item.query, '');
      expect(item.resultCount, 0);
    });

    test('StatItem.fromMap handles null and double count safely', () {
      final item = StatItem.fromMap({'name': null, 'count': 5.0});
      expect(item.name, '');
      expect(item.count, 5);
    });
  });

  group('Widget tests', () {
    testWidgets('LoadingIndicator renders optional message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: LoadingIndicator(message: 'Đang tải...')),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Đang tải...'), findsOneWidget);
    });

    testWidgets('CustomSearchBar shows clear button only when non-empty', (tester) async {
      final controller = TextEditingController();
      String searched = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomSearchBar(
              controller: controller,
              onSearch: (q) => searched = q,
              hintText: 'Tìm sách...',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.clear_rounded), findsNothing);
      await tester.enterText(find.byType(TextField), 'Doraemon');
      await tester.pump();
      expect(find.byIcon(Icons.clear_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      expect(searched, 'Doraemon');

      controller.dispose();
    });
  });
}
