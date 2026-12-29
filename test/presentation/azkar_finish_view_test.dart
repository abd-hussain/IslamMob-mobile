import 'package:azkar/model/azkar.dart';
import 'package:azkar/model/azkar_salah_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/azkar_after_salah/bloc/azkar_after_salah_bloc.dart';
import 'package:islam_app/presentation/azkar_after_salah/widget/finish_view.dart';

// The azkar screen itself has a banner ad, which cannot run in a widget test.
// This shows the finish card under the same condition as the screen does.
void main() {
  const Map<String, List<String>> texts = {
    'ar': ['لقد انتهيت من الأذكار', 'تفعيل مرة أخرى'],
    'en': ['You Finish Azkar', 'Activate Again'],
  };

  for (final MapEntry<String, List<String>> language in texts.entries) {
    testWidgets('only the message and the restart button after every count '
        '(${language.key})', (WidgetTester tester) async {
      final String message = language.value.first;
      final String restart = language.value.last;
      final AzkarAfterSalahBloc bloc = AzkarAfterSalahBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language.key),
          localizationsDelegates: IslamMobLocalizations.localizationsDelegates,
          supportedLocales: IslamMobLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<AzkarAfterSalahBloc>.value(
              value: bloc,
              child: BlocBuilder<AzkarAfterSalahBloc, AzkarAfterSalahState>(
                builder: (context, state) => bloc.isCounterFilled()
                    ? const AzkarFinishView()
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
      bloc.add(
        const AzkarAfterSalahEvent.fillInitialValue(
          state: AzkarSalahTimeState.fajir(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);

      void completeEveryCount() {
        for (final AzkarModel zeker in bloc.state.azkarList) {
          bloc.add(
            AzkarAfterSalahEvent.incrementCounter(
              zeker.copyWith(currentCount: zeker.maxCount),
            ),
          );
        }
      }

      // Twice, so the card is also checked after a restart.
      for (int round = 0; round < 2; round++) {
        completeEveryCount();
        await tester.pumpAndSettle();

        final List<String?> shown = tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => text.data)
            .toList();
        expect(shown, [message, restart]);

        await tester.tap(find.text(restart));
        await tester.pumpAndSettle();
        expect(find.text(message), findsNothing);
        expect(
          bloc.state.azkarList.every((zeker) => zeker.currentCount == 0),
          isTrue,
        );
      }
    });
  }
}
