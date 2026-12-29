import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/constants/argument_constant.dart';
import 'package:islam_app/domain/extensions/share_origin.dart';
import 'package:islam_app/domain/model/hisn_al_muslim.dart';
import 'package:islam_app/domain/usecase/hisn_al_muslim_share_text.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/hisn_al_muslim/details/bloc/hisn_al_muslim_details_bloc.dart';
import 'package:islam_app/presentation/hisn_al_muslim/details/widgets/hisn_al_muslim_text_view.dart';
import 'package:islam_app/presentation/hisn_al_muslim/details/widgets/hisn_al_muslim_with_counter_view.dart';
import 'package:islam_app/shared_widgets/appbar/custom_appbar.dart';

/// Screen for displaying detailed view of Hisn Al-Muslim supplications.
///
/// This screen provides Muslims with comprehensive access to individual
/// Islamic supplications from Hisn Al-Muslim (Fortress of the Muslim),
/// a renowned collection of authentic Islamic prayers and remembrances.
/// It features:
/// - **Detailed supplication display** with Arabic text and translations
/// - **Favorite management** for bookmarking important supplications
/// - **Content sharing** via social platforms and messaging
/// - **Counter functionality** for supplications with repetition counts
/// - **Page navigation** for multi-part supplications
///
/// The screen adapts its interface based on the supplication type,
/// providing either simple text display or interactive counter functionality
/// for supplications that should be recited multiple times, supporting
/// Muslims in their daily spiritual practices and dhikr routines.
class HisnAlMuslimDetailsScreen extends StatefulWidget {
  /// Creates a [HisnAlMuslimDetailsScreen] widget.
  ///
  /// This screen displays detailed Islamic supplication content with
  /// interactive features for favorites, sharing, and counter functionality.
  const HisnAlMuslimDetailsScreen({super.key});

  /// Creates the state for the Hisn Al-Muslim details screen.
  ///
  /// Returns a [_HisnAlMuslimDetailsScreenState] instance that manages
  /// the screen's lifecycle, page controller, and supplication interactions.
  @override
  State<HisnAlMuslimDetailsScreen> createState() =>
      _HisnAlMuslimDetailsScreenState();
}

class _HisnAlMuslimDetailsScreenState extends State<HisnAlMuslimDetailsScreen> {
  PageController controller = PageController();
  @override
  void initState() {
    super.initState();
    FirebaseAnalyticsRepository.logEvent(name: "HisnAlMuslimDetailsScreen");
  }

  /// Extract arguments safely
  HisnAlMuslimModel? _getHisnAlMuslimModel(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      return args[ArgumentConstant.hisnAlMuslimItem] as HisnAlMuslimModel?;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final hisnAlMuslimModel = _getHisnAlMuslimModel(context);

    return BlocProvider(
      create: (context) =>
          HisnAlMuslimDetailsBloc()
            ..add(HisnAlMuslimDetailsEvent.fillInitialValue(hisnAlMuslimModel)),
      child: BlocBuilder<HisnAlMuslimDetailsBloc, HisnAlMuslimDetailsState>(
        buildWhen: (previous, current) => previous.item != current.item,
        builder: _buildScaffold,
      ),
    );
  }

  /// Builds the main Scaffold widget
  Widget _buildScaffold(BuildContext context, HisnAlMuslimDetailsState state) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF2E9),
      appBar: CustomAppBar(
        title: state.isRtlLanguage
            ? state.item?.title.ar ?? ""
            : state.item?.title.en ?? "",
        actions: [
          _buildFavoriteButton(context, state),
          _buildShareButton(context, state),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: state.item != null
                  ? _buildPageView(state)
                  : const SizedBox(),
            ),
            const AddMobBanner(
              size: AdsBannerSize.fullBanner,
              verticalPadding: 0,
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the PageView for displaying content
  Widget _buildPageView(HisnAlMuslimDetailsState state) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: switch (state.item!.details) {
        HisnAlMuslimModelStateText(
          :final List<MultiLanguageString> list,
          :final List<MultiLanguageString> referance,
        ) =>
          HisnAlMuslimTextView(
            list: list
                .map((desc) => state.isRtlLanguage ? desc.ar : desc.en)
                .toList(),
            referance: referance
                .map((desc) => state.isRtlLanguage ? desc.ar : desc.en)
                .toList(),
          ),
        HisnAlMuslimModelStateCounter(
          :final List<HisnAlMuslimCounterDetailsModel> list,
        ) =>
          PageView.builder(
            itemCount: list.length,
            controller: controller,
            itemBuilder: (context, index) {
              return HisnAlMuslimWithCounterView(
                index: index + 1,
                isRtlLanguage: state.isRtlLanguage,
                totalLength: list.length,
                hisnAlMuslimDetailsModel: list[index],
                reachMaxCount: () {
                  controller.animateToPage(
                    controller.page!.toInt() + 1,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeIn,
                  );
                },
              );
            },
          ),
      },
    );
  }

  /// Builds the Favorite button in the AppBar
  Widget _buildFavoriteButton(
    BuildContext context,
    HisnAlMuslimDetailsState state,
  ) {
    final isFavorite = state.item?.isFavorite ?? false;

    return IconButton(
      onPressed: () => context.read<HisnAlMuslimDetailsBloc>().add(
        const HisnAlMuslimDetailsEvent.updateFavoriteItem(),
      ),
      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
    );
  }

  /// Shares what is on screen now. It is read at the tap, because the page view
  /// also builds the neighbouring pages.
  void _share(
    BuildContext context,
    HisnAlMuslimDetailsState state,
    Rect? origin,
  ) {
    final item = state.item;
    if (item == null) return;

    final localize = IslamMobLocalizations.of(context);
    context.read<HisnAlMuslimDetailsBloc>()
      ..add(
        HisnAlMuslimDetailsEvent.updateTextToShare(
          description: HisnAlMuslimShareText.build(
            item,
            isArabic: state.isRtlLanguage,
            page: controller.hasClients ? controller.page!.round() : 0,
            repetitionLabel: localize.repetition,
          ),
        ),
      )
      ..add(
        HisnAlMuslimDetailsEvent.shareItem(
          title: state.isRtlLanguage ? item.title.ar : item.title.en,
          origin: origin,
        ),
      );
  }

  /// Builds the Share button in the AppBar
  Widget _buildShareButton(
    BuildContext context,
    HisnAlMuslimDetailsState state,
  ) {
    // Builder: the context of the button itself, for its place on screen.
    return Builder(
      builder: (buttonContext) => IconButton(
        onPressed: () => _share(context, state, buttonContext.shareOrigin),
        icon: const Icon(Icons.ios_share_rounded),
      ),
    );
  }
}
