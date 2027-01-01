import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/my_app/islam_mob_app/routes.dart';
import 'package:islam_app/shared_widgets/new_look/new_look.dart';

// Only in debug builds and the development app. The words of its own controls
// are in English and not translated; the samples are the app's own strings.

/// Whether this build has the page: every debug build and the development app,
/// never the app in the stores.
bool hasLookGallery({bool debug = kDebugMode, String? flavor = appFlavor}) =>
    debug || flavor == 'dev';

/// The button that opens the page of pieces. It is nothing in the store app.
class LookGalleryEntry extends StatelessWidget {
  /// Creates a [LookGalleryEntry].
  const LookGalleryEntry({
    super.key,
    this.debug = kDebugMode,
    this.flavor = appFlavor,
  });

  /// Whether this is a debug build.
  final bool debug;

  /// The app this is built as.
  final String? flavor;

  @override
  Widget build(BuildContext context) {
    if (!hasLookGallery(debug: debug, flavor: flavor)) {
      return const SizedBox.shrink();
    }
    return LookScope(
      child: Padding(
        padding: const EdgeInsets.all(LookSpace.s),
        child: LookButton(
          label: 'New look pieces (DEV)',
          kind: LookButtonKind.secondary,
          onPressed: () => Navigator.of(
            context,
            rootNavigator: true,
          ).pushNamed(RoutesConstants.lookGalleryScreen),
        ),
      ),
    );
  }
}

/// Every piece of the new look on one page, in either language, light or
/// dark, and with large text.
class LookGalleryPage extends StatefulWidget {
  /// Creates a [LookGalleryPage].
  const LookGalleryPage({super.key});

  @override
  State<LookGalleryPage> createState() => _LookGalleryPageState();
}

class _LookGalleryPageState extends State<LookGalleryPage> {
  // Null follows the app.
  bool? _arabic;
  bool _dark = false;
  bool _largeText = false;
  bool _teal = false;
  bool _switch = true;
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final bool arabic =
        _arabic ?? Localizations.localeOf(context).languageCode == 'ar';

    return LookPreview(
      locale: _arabic == null ? null : Locale(arabic ? 'ar' : 'en'),
      brightness: _dark ? Brightness.dark : null,
      // A phone set very large: each piece stops at its own limit.
      textScaler: _largeText ? const TextScaler.linear(2) : null,
      child: LookScope(
        child: Builder(builder: (context) => _page(context, arabic: arabic)),
      ),
    );
  }

  Widget _page(BuildContext context, {required bool arabic}) {
    final localize = IslamMobLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return LookPage(
      title: 'New look pieces',
      teal: _teal,
      bottomBar: LookTabBar(
        selectedIndex: _tab,
        onSelected: (index) => setState(() => _tab = index),
        tabs: [
          LookTab(label: localize.home, icon: _icon(Icons.home_outlined)),
          LookTab(label: localize.prayTimes, icon: _icon(Icons.schedule)),
          LookTab(label: localize.qurankareem, icon: _icon(Icons.menu_book)),
          LookTab(
            label: localize.settings,
            icon: _icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(LookSpace.l),
        children: [
          LookRowGroup(
            rows: [
              LookSwitchRow(
                title: 'Arabic',
                value: arabic,
                onChanged: (on) => setState(() => _arabic = on),
              ),
              LookSwitchRow(
                title: 'Dark',
                value: _dark,
                onChanged: (on) => setState(() => _dark = on),
              ),
              LookSwitchRow(
                title: 'Large text',
                value: _largeText,
                onChanged: (on) => setState(() => _largeText = on),
              ),
              LookSwitchRow(
                title: 'Teal header',
                value: _teal,
                onChanged: (on) => setState(() => _teal = on),
              ),
            ],
          ),
          const LookSectionTitle('Type'),
          Text('12:34', style: text.displayMedium),
          Text(localize.prayCalculationSettings, style: text.titleLarge),
          Text(localize.notificationSettings, style: text.titleMedium),
          Text(localize.intenetshouldbeenableforthispage, style: text.bodyLarge),
          Text(localize.downloadpopupmessage, style: text.bodySmall),
          const LookSectionTitle('Reading text'),
          LookScope.reading(
            child: Text(
              localize.qurankareem,
              style: LookType.scripture.copyWith(color: colors.onSurface),
            ),
          ),
          const LookSectionTitle('Colours'),
          Wrap(
            spacing: LookSpace.s,
            runSpacing: LookSpace.s,
            children: [
              for (final Color color in [
                colors.primary,
                colors.primaryContainer,
                colors.secondaryContainer,
                colors.surface,
                colors.surfaceContainerLow,
                colors.outlineVariant,
                colors.onSurface,
                colors.onSurfaceVariant,
                colors.error,
              ])
                Container(
                  width: LookSize.touch,
                  height: LookSize.touch,
                  decoration: BoxDecoration(
                    color: color,
                    border: Border.all(color: colors.outline),
                    borderRadius: BorderRadius.circular(LookSpace.s),
                  ),
                ),
            ],
          ),
          const LookSectionTitle('Buttons'),
          for (final (String label, LookButtonKind kind) in [
            (localize.sure, LookButtonKind.primary),
            (localize.shareapp, LookButtonKind.secondary),
            (localize.download, LookButtonKind.soft),
            (localize.cancel, LookButtonKind.quiet),
            (localize.quranSettingRemoveBookMark, LookButtonKind.danger),
          ]) ...[
            LookButton(label: label, kind: kind, onPressed: () {}),
            const SizedBox(height: LookSpace.s),
          ],
          LookButton(label: localize.download, onPressed: null),
          const SizedBox(height: LookSpace.s),
          LookButton(
            label: localize.shareapp,
            icon: Icons.share,
            onPressed: () {},
          ),
          const LookSectionTitle('Cards and rows'),
          LookCard(
            onTap: () {},
            child: Text(localize.aboutus, style: text.titleMedium),
          ),
          const SizedBox(height: LookSpace.s),
          LookCard(
            highlighted: true,
            child: Text(localize.prayTimes, style: text.titleMedium),
          ),
          const SizedBox(height: LookSpace.s),
          LookRowGroup(
            rows: [
              LookRow(
                icon: Icons.translate,
                title: localize.changeSelectedLanguage,
                onTap: () {},
              ),
              LookRow(title: localize.prayTimes, value: '12:34'),
              LookRow(
                title: localize.prayTimes,
                subtitle: localize.notificationSettings,
                value: '15:45',
                selected: true,
              ),
              LookSwitchRow(
                title: localize.notificationSettings,
                subtitle: localize.shareapp,
                value: _switch,
                onChanged: (on) => setState(() => _switch = on),
              ),
            ],
          ),
          const LookSectionTitle('Windows'),
          for (final (String label, VoidCallback open) in [
            ('Dialog', () => _openDialog(context)),
            ('Sheet', () => _openSheet(context)),
            ('Progress', () => _openProgress(context)),
            (
              'Message with a button',
              () => showLookMessage(
                context: context,
                icon: Icons.wifi_off,
                message: IslamMobLocalizations.of(context).internetconnection,
                actionLabel: IslamMobLocalizations.of(context).titleofretry,
                onAction: () {},
              ),
            ),
            (
              'Short message',
              () => showLookMessage(
                context: context,
                message: IslamMobLocalizations.of(context).downloading,
              ),
            ),
          ]) ...[
            LookButton(
              label: label,
              kind: LookButtonKind.secondary,
              onPressed: open,
            ),
            const SizedBox(height: LookSpace.s),
          ],
          const LookSectionTitle('States'),
          for (final Widget state in [
            const LookLoading(),
            LookEmpty(actionLabel: localize.download, onAction: () {}),
            LookNoInternet(onRetry: () {}),
            LookError(onRetry: () {}),
          ]) ...[
            // At its own height, so the page has one thing to scroll.
            LookCard(padding: EdgeInsets.zero, child: state),
            const SizedBox(height: LookSpace.s),
          ],
        ],
      ),
    );
  }

  Widget Function(Color) _icon(IconData icon) =>
      (color) => Icon(icon, color: color);

  Future<void> _openDialog(BuildContext context) async {
    final localize = IslamMobLocalizations.of(context);
    await showLookDialog(
      context: context,
      title: localize.quranSettingRemoveBookMark,
      message: localize.downloadpopupmessage,
      confirmLabel: localize.sure,
      cancelLabel: localize.cancel,
      danger: true,
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    await showLookSheet<void>(
      context: context,
      title: IslamMobLocalizations.of(context).changeSelectedLanguage,
      message: IslamMobLocalizations.of(context).downloadpopupmessage,
      builder: (context) {
        final localize = IslamMobLocalizations.of(context);
        return LookRowGroup(
          rows: [
            LookRow(title: localize.prayCalculationSettings, onTap: () {}),
            LookRow(title: localize.notificationSettings, onTap: () {}),
          ],
        );
      },
    );
  }

  void _openProgress(BuildContext context) {
    showLookProgress(
      context: context,
      message: IslamMobLocalizations.of(context).downloadpopupmessage,
      onCancel: () {},
    );
  }
}
