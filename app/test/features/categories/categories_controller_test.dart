import 'package:danasense/core/errors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/application/categories_controller.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  late FakeCategoryRepository categories;
  late ProviderContainer container;

  void start({bool signedIn = true}) {
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(signedIn: signedIn),
        ),
        categoryRepositoryProvider.overrideWithValue(categories),
      ],
    );
    addTearDown(container.dispose);
    container.listen(categoriesProvider, (_, _) {});
  }

  setUp(() {
    categories = FakeCategoryRepository(
      initial: [
        testCategory(),
        testCategory(id: 'c2', name: 'Transportasi'),
      ],
    );
  });

  test('signed out: empty', () async {
    start(signedIn: false);
    expect(await container.read(categoriesProvider.future), isEmpty);
  });

  test('createMany writes once and keeps the order', () async {
    start();
    await container.read(categoriesProvider.notifier).createMany([
      testCategoryDraft(name: 'A'),
      testCategoryDraft(name: 'B'),
      testCategoryDraft(name: 'C'),
    ]);

    expect(categories.calls, ['createMany:3']);
    expect(categories.lastCreated.map((d) => d.name), ['A', 'B', 'C']);
    expect(container.read(categoriesProvider).requireValue, hasLength(5));
  });

  test(
    'reorder, update, setArchived and delete reach the repository',
    () async {
      start();
      final controller = container.read(categoriesProvider.notifier);

      await controller.reorder({'c1': 1, 'c2': 0});
      await controller.edit('c1', testCategoryDraft(name: 'Makan'));
      await controller.setArchived('c1', true);
      await controller.delete('c2');

      expect(categories.lastReorder, {'c1': 1, 'c2': 0});
      expect(categories.calls, [
        'reorder',
        'update:c1',
        'setArchived:c1:true',
        'delete:c2',
      ]);
      final left = container.read(categoriesProvider).requireValue.single;
      expect((left.name, left.archived), ('Makan', true));
    },
  );

  test('a rejected write is rethrown', () async {
    start();
    const failure = AppFailure('ditolak', code: 'DS201');
    categories.failNext = failure;
    await expectLater(
      container.read(categoriesProvider.notifier).setArchived('c1', true),
      throwsA(failure),
    );
  });
}
