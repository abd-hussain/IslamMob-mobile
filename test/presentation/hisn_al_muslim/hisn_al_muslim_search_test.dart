import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:islam_app/presentation/hisn_al_muslim/main_list/bloc/hisn_al_muslim_list_bloc.dart';
import 'package:preferences/preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

/// The chapters the list shows after somebody types [text] in the search box.
Future<List<HisnAlMuslimModel>> _search(String text) async {
  final bloc = HisnAlMuslimListBloc();
  final found = bloc.stream.first;
  bloc.add(HisnAlMuslimListEvent.search(text));
  final list = (await found).list;
  await bloc.close();
  return list;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<IslamPreferences>(
      await IslamPreferencesImpl.create(),
    );
  });
  tearDown(locator.reset);

  test('titles typed with a hamza are found', () async {
    for (final (text, id) in [('أذكار الصباح', 29), ('أذكار المساء', 30)]) {
      expect((await _search(text)).map((chapter) => chapter.id), [
        id,
      ], reason: text);
    }
    expect(await _search('الآداب'), isNotEmpty);
    expect(await _search('الإيمان'), isNotEmpty);
    expect(await _search('رؤية'), isNotEmpty);
    expect(await _search('يئس'), isNotEmpty);
  });

  test('no title stores a hamza apart from its letter', () async {
    // What a keyboard never types: a hamza or madda as a mark of its own.
    final apart = RegExp(r'[\u0653-\u0655]');

    for (final chapter in await HisnAlMuslimUseCase.getHisnAlMuslimList()) {
      expect(chapter.title.ar, isNot(contains(apart)), reason: '${chapter.id}');
    }
  });
}
