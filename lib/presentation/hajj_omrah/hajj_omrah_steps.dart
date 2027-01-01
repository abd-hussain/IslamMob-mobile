import 'package:islam_app/domain/model/hajj_omrah_data.dart';

/// The Umrah rites in their order, by their ids in `omrah.json`.
const omrahStepIds = [5, 1, 2, 3, 4];

/// The days every type of Hajj goes through in the same order (Mina to
/// al-Tashreeq), by their ids in `hajj.json`. What comes before and after them
/// depends on the type of Hajj, so those pages lead nowhere yet.
const hajjDayIds = [6, 7, 8, 9, 10];

/// The pages of [items] that follow one another, in the order of [ids].
List<HajjOmrahData> guideSteps(List<HajjOmrahData> items, List<int> ids) => [
  for (final id in ids) ...items.where((item) => item.id == id),
];
