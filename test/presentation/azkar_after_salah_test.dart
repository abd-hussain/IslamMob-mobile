import 'package:azkar/model/azkar.dart';
import 'package:azkar/model/azkar_salah_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/presentation/azkar_after_salah/bloc/azkar_after_salah_bloc.dart';

// The screen shows its finish message exactly when isCounterFilled() is true.
void main() {
  const List<AzkarSalahTimeState> prayers = [
    AzkarSalahTimeState.fajir(),
    AzkarSalahTimeState.sunrise(),
    AzkarSalahTimeState.zhur(),
    AzkarSalahTimeState.asr(),
    AzkarSalahTimeState.maghrib(),
    AzkarSalahTimeState.isha(),
    AzkarSalahTimeState.none(),
  ];

  test('nothing is finished before the list has loaded', () {
    final AzkarAfterSalahBloc bloc = AzkarAfterSalahBloc();
    addTearDown(bloc.close);

    expect(bloc.state.azkarList, isEmpty);
    expect(bloc.isCounterFilled(), isFalse);
  });

  for (final AzkarSalahTimeState prayer in prayers) {
    test('finished only when every count is complete ($prayer)', () async {
      final AzkarAfterSalahBloc bloc = AzkarAfterSalahBloc();
      addTearDown(bloc.close);

      bloc.add(AzkarAfterSalahEvent.fillInitialValue(state: prayer));
      await pumpEventQueue();
      final List<AzkarModel> list = bloc.state.azkarList;
      expect(list, isNotEmpty);
      expect(bloc.isCounterFilled(), isFalse);

      // Complete every item but the last one.
      for (final AzkarModel zeker in list.take(list.length - 1)) {
        bloc.add(
          AzkarAfterSalahEvent.incrementCounter(
            zeker.copyWith(currentCount: zeker.maxCount),
          ),
        );
      }
      await pumpEventQueue();
      expect(bloc.isCounterFilled(), isFalse);

      bloc.add(
        AzkarAfterSalahEvent.incrementCounter(
          list.last.copyWith(currentCount: list.last.maxCount),
        ),
      );
      await pumpEventQueue();
      expect(bloc.isCounterFilled(), isTrue);

      bloc.add(const AzkarAfterSalahEvent.resetCounter());
      await pumpEventQueue();
      expect(bloc.isCounterFilled(), isFalse);
    });
  }
}
