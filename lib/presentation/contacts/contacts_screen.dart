import 'package:advertisments_manager/advertisments_manager.dart';
import 'package:firebase_manager/firebase_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islam_app/domain/constants/app_constant.dart';
import 'package:islam_app/domain/extensions/share_origin.dart';
import 'package:islam_app/domain/usecase/open_mobile_setting_usecase.dart';
import 'package:islam_app/l10n/gen/app_localizations.dart';
import 'package:islam_app/presentation/contacts/bloc/contacts_bloc.dart';
import 'package:islam_app/presentation/contacts/widgets/contact_item_view.dart';
import 'package:islam_app/shared_widgets/appbar/custom_appbar.dart';
import 'package:islam_app/shared_widgets/custom_button.dart';
import 'package:islam_app/shared_widgets/custom_text.dart';

/// Screen for managing contacts and sharing Islamic content via SMS.
///
/// This screen provides Muslims with the ability to share Islamic content,
/// prayer reminders, and beneficial religious knowledge with their contacts
/// through SMS messaging. It features:
/// - **Contact list display** with device contacts and selection capabilities
/// - **Permission handling** for accessing user's contact information
/// - **Islamic content sharing** via SMS to selected contacts
/// - **App invitation** through the share sheet when nobody is selected
///
/// The contacts never leave the phone.
///
/// The screen supports the Islamic principle of sharing beneficial knowledge
/// (sharing good) by enabling users to invite others to use Islamic tools
/// and share prayer reminders, Quranic verses, and other religious content
/// with their family and friends.
class ContactsScreen extends StatefulWidget {
  /// Creates a [ContactsScreen] widget.
  ///
  /// This screen provides contact management and Islamic content sharing
  /// functionality through SMS messaging capabilities.
  const ContactsScreen({super.key});

  /// Creates the state for the contacts screen.
  ///
  /// Returns a [_ContactsScreenState] instance that manages the screen's
  /// lifecycle and handles contact loading, selection, and sharing operations.
  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalyticsRepository.logEvent(name: "ContactsScreen");
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ContactsBloc()..add(const ContactsEvent.fetchContacts()),
      child: BlocBuilder<ContactsBloc, ContactsState>(
        buildWhen: (previous, current) => previous.station != current.station,
        builder: _buildScaffold,
      ),
    );
  }

  /// Builds the main Scaffold widget
  Widget _buildScaffold(BuildContext context, ContactsState state) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF2E9),
      appBar: CustomAppBar(
        title: IslamMobLocalizations.of(context).invite_friends,
        actions: [_buildShareButton(context)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: switch (state.station) {
                ContactsProgressStateIdl() => const Center(
                  child: CircularProgressIndicator(color: Color(0xff008480)),
                ),
                ContactsProgressStateErrorPermission() => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CustomText(
                        title: IslamMobLocalizations.of(
                          context,
                        ).no_permission_for_contact,
                        fontSize: 18,
                        color: const Color(0xff292929),
                        textAlign: TextAlign.center,
                      ),
                      CustomButton(
                        isEnabled: true,
                        padding: const EdgeInsets.only(
                          top: 16,
                          left: 16,
                          right: 16,
                        ),
                        title: IslamMobLocalizations.of(
                          context,
                        ).noContactsPermissionButton,
                        onTap: () async =>
                            OpenMobileSettingUseCase.openAppSettings(),
                      ),
                    ],
                  ),
                ),
                ContactsProgressStateSuccess() => _buildListView(),
              },
            ),
            // The standard size: a full banner (468) is wider than a phone.
            const AddMobBanner(verticalPadding: 0),
          ],
        ),
      ),
    );
  }

  /// Builds the ListView for displaying contacts
  Widget _buildListView() {
    return BlocBuilder<ContactsBloc, ContactsState>(
      builder: (context, state) {
        if (state.listOfContacts.isEmpty) {
          return Center(
            child: CustomText(
              title: IslamMobLocalizations.of(context).no_contacts_to_show,
              fontSize: 18,
              color: const Color(0xff444444),
            ),
          );
        } else {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: ListView.builder(
              itemCount: state.listOfContacts.length,
              itemBuilder: (ctx, index) {
                return ContactItemView(contact: state.listOfContacts[index]);
              },
            ),
          );
        }
      },
    );
  }

  /// Builds the Share button in the AppBar
  Widget _buildShareButton(BuildContext context) {
    final String message =
        "${IslamMobLocalizations.of(context).shareMessageTitle}\n${IslamMobLocalizations.of(context).shareMessageBody} \n Android : ${AppConstant.androidInviteLink} \n iOS : ${AppConstant.iOSInviteLink}";

    // A Builder, so the share sheet opens from the button itself.
    return Builder(
      builder: (buttonContext) => IconButton(
        onPressed: () => buttonContext.read<ContactsBloc>().add(
          ContactsEvent.shareItem(
            message: message,
            origin: buttonContext.shareOrigin,
          ),
        ),
        icon: const Icon(Icons.ios_share_rounded),
      ),
    );
  }
}
