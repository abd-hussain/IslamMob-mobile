# Hisn al-Muslim text corrections: done and not done

State of `assets/json/hisn_al_muslim.json` on 31 December 2026, against the Islamic
Reviewer's full list (`t1-islamic.md` of 30 December). The Reviewer still has to
compare the file. Don't lock or promote these texts until then.

Entry numbers are those of the Reviewer's list, from before chapter 26 entry 9 was
deleted (old entries 10 and 11 of chapter 26 are now 9 and 10).

## Done

| Part of the list | What |
|---|---|
| 3. Titles | All, including 13, 44, 55 and 75 |
| 4. Quran texts | All, copied by script from the list's table. No Tanzil file is on this Mac |
| 3, new entry 4 | آل عمران 190–200, with its source |
| 5. Corrections by chapter | Every row, chapters 3 to 135, including 30/4, 30/8 and 30/9 in Arabic, English and Latin letters, «حَسْبِيَ اللهُ», 31/9 English and the chapter 27 sources |
| 6. Counters | No counter in 18 to 26, 29/1 and 30/1. Count 1 in 132/1, 2, 6. 133/1 and 133/2 count the dhikr only; the hadith stands above it |
| 7. Wordings note | Every entry of 18, 19, 21, 22, 23, 25, 26 |
| 7. Latin-letters note | 27/5 and 27/6 |
| 8. Notes under single texts | All, each starting «ملاحظة من إسلام موب:» / "Note from IslamMob:" |
| 9. Table B, corrections only | Empty first line removed from 7, 9 and 10; repeated explanation removed from 77 |
| 11. Checks | All nine are tests (`test/domain/usecase/hisn_al_muslim_checks_test.dart`) |

Kept: saved favourites, rain as chapter 66, the deletion in chapter 26, the last page.

## Chapter 27, entries changed

| Entry | Change |
|---|---|
| 2 | English meaning of the last sentence |
| 4 | Latin letters; both sources, with the meaning of the hadith |
| 5 | البسملة and the three surahs; how often, in both languages; both sources; Latin-letters note |
| 6 | آية الكرسي; both sources, now with «صحيح الجامع» and the gradings; Latin-letters note |
| 7 | Both sources |
| 8 | English opening mark; both sources |

## Not done, on purpose

| Where | Why |
|---|---|
| "His Throne" in 27/6, 29/2, 30/2, 31/5 | Waits for a scholar |
| Grading note on 29/19 and 30/19 | Not verified |
| 7, the note under the list of groups and the next-chapter line | There are no groups and no next-chapter line in the app yet |
| 9, splitting lines into dua, source, virtue | Belongs to the screen's redesign |
| Azkar after prayer screen | Another screen, not part of this work |

## For the Reviewer to decide while comparing

- «(1:1)» stands after البسملة exactly as the list has it, and so shows on screen in
  27, 29, 30 and 31. Should it stay?
- 27/5 and 27/6: Arabic readers also see the Latin-letters note, though the Arabic
  screen shows no Latin letters. Keep it there, or show it in English only?
- 133/1 and 133/2: the English meaning under the dhikr is the sentence cut from the
  entry's earlier English text.
- 19/1 and 21/1 have "three times" only in English. Arabic readers see «التكرار : (3)»
  and no counter.
- 31/8 has no Arabic first source line (its pronunciation moved to the English one),
  and the new second source in 88 has no English. Each leaves an empty line in one
  language.
