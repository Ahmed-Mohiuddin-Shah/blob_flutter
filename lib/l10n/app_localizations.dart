import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'BLOB'**
  String get appTitle;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get errorOffline;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'This is taking too long. Try again.'**
  String get errorTimeout;

  /// No description provided for @errorSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to do this.'**
  String get errorSignIn;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your account can\'t do this.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'It may have been removed, or the link is wrong.'**
  String get errorNotFound;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'BLOB has a problem right now. Try again in a minute.'**
  String get errorServer;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get offlineTitle;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Not here'**
  String get notFoundTitle;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work'**
  String get errorTitle;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to see your stickers and favourites.'**
  String get signOutBody;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in first'**
  String get signInTitle;

  /// No description provided for @signInBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to keep favourites, build collections and upload stickers.'**
  String get signInBody;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in didn\'t finish. Try again.'**
  String get signInFailed;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Sign in again to go on.'**
  String get sessionExpired;

  /// No description provided for @membersOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'For members'**
  String get membersOnlyTitle;

  /// No description provided for @membersOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Your account can browse and collect. Ask an admin for member access to make stickers.'**
  String get membersOnlyBody;

  /// No description provided for @inactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get inactiveTitle;

  /// No description provided for @inactiveBody.
  ///
  /// In en, this message translates to:
  /// **'An admin has to approve your account before you can use this.'**
  String get inactiveBody;

  /// No description provided for @stickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get stickers;

  /// No description provided for @blobbers.
  ///
  /// In en, this message translates to:
  /// **'Blobbers'**
  String get blobbers;

  /// No description provided for @prints.
  ///
  /// In en, this message translates to:
  /// **'Prints'**
  String get prints;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collections;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @sticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get sticker;

  /// No description provided for @collection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collection;

  /// No description provided for @sheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get sheet;

  /// No description provided for @pack.
  ///
  /// In en, this message translates to:
  /// **'Pack'**
  String get pack;

  /// No description provided for @sheets.
  ///
  /// In en, this message translates to:
  /// **'Sheets'**
  String get sheets;

  /// No description provided for @packs.
  ///
  /// In en, this message translates to:
  /// **'Packs'**
  String get packs;

  /// No description provided for @favourite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get favourite;

  /// No description provided for @unfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get unfavourite;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @printFailed.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t print'**
  String get printFailed;

  /// No description provided for @printFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The files could not be made. Try again.'**
  String get printFailedBody;

  /// No description provided for @printPending.
  ///
  /// In en, this message translates to:
  /// **'Being made'**
  String get printPending;

  /// No description provided for @printPendingBody.
  ///
  /// In en, this message translates to:
  /// **'The PDF and PNG are on their way. You can leave this page.'**
  String get printPendingBody;

  /// No description provided for @typeCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get typeCollection;

  /// No description provided for @typeSheet.
  ///
  /// In en, this message translates to:
  /// **'Sticker sheet'**
  String get typeSheet;

  /// No description provided for @typePack.
  ///
  /// In en, this message translates to:
  /// **'Sheet pack'**
  String get typePack;

  /// No description provided for @addToCollection.
  ///
  /// In en, this message translates to:
  /// **'Add to collection'**
  String get addToCollection;

  /// No description provided for @remix.
  ///
  /// In en, this message translates to:
  /// **'Remix'**
  String get remix;

  /// No description provided for @shareLink.
  ///
  /// In en, this message translates to:
  /// **'Share link'**
  String get shareLink;

  /// No description provided for @newCollection.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get newCollection;

  /// No description provided for @collectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Reactions for the family group'**
  String get collectionNameHint;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @collectionFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get collectionFull;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tagsHelp.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas.'**
  String get tagsHelp;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get addTag;

  /// No description provided for @findBlobber.
  ///
  /// In en, this message translates to:
  /// **'Find a blobber'**
  String get findBlobber;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @uploadSticker.
  ///
  /// In en, this message translates to:
  /// **'Upload sticker'**
  String get uploadSticker;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @noStickersTitle.
  ///
  /// In en, this message translates to:
  /// **'No stickers'**
  String get noStickersTitle;

  /// No description provided for @noStickersInCategory.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this category yet. Pick another one.'**
  String get noStickersInCategory;

  /// No description provided for @noStickersToPick.
  ///
  /// In en, this message translates to:
  /// **'Try another search, or pick from all stickers.'**
  String get noStickersToPick;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get statusPending;

  /// No description provided for @statusNeedsEdit.
  ///
  /// In en, this message translates to:
  /// **'Needs changes'**
  String get statusNeedsEdit;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get statusProcessing;

  /// No description provided for @statusHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get statusHidden;

  /// No description provided for @statusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get statusLive;

  /// No description provided for @pendingBody.
  ///
  /// In en, this message translates to:
  /// **'Only you can see it until a moderator approves it.'**
  String get pendingBody;

  /// No description provided for @originalSource.
  ///
  /// In en, this message translates to:
  /// **'Original source'**
  String get originalSource;

  /// No description provided for @creditWrong.
  ///
  /// In en, this message translates to:
  /// **'Credit wrong or missing?'**
  String get creditWrong;

  /// No description provided for @creditWrongBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us who made it.'**
  String get creditWrongBody;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetails;

  /// No description provided for @editPicture.
  ///
  /// In en, this message translates to:
  /// **'Edit picture'**
  String get editPicture;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @whoMadeIt.
  ///
  /// In en, this message translates to:
  /// **'Who made it?'**
  String get whoMadeIt;

  /// No description provided for @madeByMe.
  ///
  /// In en, this message translates to:
  /// **'I did'**
  String get madeByMe;

  /// No description provided for @madeByOther.
  ///
  /// In en, this message translates to:
  /// **'Someone else'**
  String get madeByOther;

  /// No description provided for @blobber.
  ///
  /// In en, this message translates to:
  /// **'Blobber'**
  String get blobber;

  /// No description provided for @creditHelp.
  ///
  /// In en, this message translates to:
  /// **'Their name appears on the sticker page.'**
  String get creditHelp;

  /// No description provided for @sourceLink.
  ///
  /// In en, this message translates to:
  /// **'Link to the original'**
  String get sourceLink;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @whoCanSee.
  ///
  /// In en, this message translates to:
  /// **'Who can see it?'**
  String get whoCanSee;

  /// No description provided for @publicHelp.
  ///
  /// In en, this message translates to:
  /// **'Everyone, in lists and search.'**
  String get publicHelp;

  /// No description provided for @unlistedHelp.
  ///
  /// In en, this message translates to:
  /// **'Only people with the link.'**
  String get unlistedHelp;

  /// No description provided for @privateHelp.
  ///
  /// In en, this message translates to:
  /// **'Only you.'**
  String get privateHelp;

  /// No description provided for @public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get public;

  /// No description provided for @unlisted.
  ///
  /// In en, this message translates to:
  /// **'Unlisted'**
  String get unlisted;

  /// No description provided for @private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get private;

  /// No description provided for @savedForReview.
  ///
  /// In en, this message translates to:
  /// **'Sent for review'**
  String get savedForReview;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardEditBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed here will be lost.'**
  String get discardEditBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @editSendsToReview.
  ///
  /// In en, this message translates to:
  /// **'Saving sends this sticker back to review. It\'s hidden until a moderator approves it.'**
  String get editSendsToReview;

  /// No description provided for @fixCredit.
  ///
  /// In en, this message translates to:
  /// **'Fix the credit'**
  String get fixCredit;

  /// No description provided for @claimSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks. A moderator will check it.'**
  String get claimSent;

  /// No description provided for @sendClaim.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendClaim;

  /// No description provided for @whatIsWrong.
  ///
  /// In en, this message translates to:
  /// **'What\'s wrong?'**
  String get whatIsWrong;

  /// No description provided for @creditMissing.
  ///
  /// In en, this message translates to:
  /// **'No one is credited'**
  String get creditMissing;

  /// No description provided for @creditMislabeled.
  ///
  /// In en, this message translates to:
  /// **'The wrong person is credited'**
  String get creditMislabeled;

  /// No description provided for @proofLink.
  ///
  /// In en, this message translates to:
  /// **'Link to the original'**
  String get proofLink;

  /// No description provided for @proofLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Helps us check it. Optional.'**
  String get proofLinkHelp;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @yourEmail.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get yourEmail;

  /// No description provided for @yourEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'Only used to reply about this.'**
  String get yourEmailHelp;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Stickers, blobbers, prints'**
  String get searchHint;

  /// No description provided for @searchHintAgent.
  ///
  /// In en, this message translates to:
  /// **'Describe what you want'**
  String get searchHintAgent;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @searchByImage.
  ///
  /// In en, this message translates to:
  /// **'Search by picture'**
  String get searchByImage;

  /// No description provided for @modeKeywords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get modeKeywords;

  /// No description provided for @modeKeywordsHelp.
  ///
  /// In en, this message translates to:
  /// **'Matches titles, tags and names.'**
  String get modeKeywordsHelp;

  /// No description provided for @modeMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get modeMeaning;

  /// No description provided for @modeMeaningHelp.
  ///
  /// In en, this message translates to:
  /// **'Finds stickers about the same thing.'**
  String get modeMeaningHelp;

  /// No description provided for @modeBest.
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get modeBest;

  /// No description provided for @modeBestHelp.
  ///
  /// In en, this message translates to:
  /// **'Words and meaning together.'**
  String get modeBestHelp;

  /// No description provided for @modeLooks.
  ///
  /// In en, this message translates to:
  /// **'Looks'**
  String get modeLooks;

  /// No description provided for @modeLooksHelp.
  ///
  /// In en, this message translates to:
  /// **'Finds stickers that look like your words.'**
  String get modeLooksHelp;

  /// No description provided for @modeAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get modeAsk;

  /// No description provided for @modeAskHelp.
  ///
  /// In en, this message translates to:
  /// **'Searches several ways for you. Slower.'**
  String get modeAskHelp;

  /// No description provided for @howToSearch.
  ///
  /// In en, this message translates to:
  /// **'How to search'**
  String get howToSearch;

  /// No description provided for @searchTakesTime.
  ///
  /// In en, this message translates to:
  /// **'This can take up to a minute.'**
  String get searchTakesTime;

  /// No description provided for @searchStartTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you after?'**
  String get searchStartTitle;

  /// No description provided for @searchStartBody.
  ///
  /// In en, this message translates to:
  /// **'Try a mood, a phrase, or someone\'s name.'**
  String get searchStartBody;

  /// No description provided for @noResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get noResultsTitle;

  /// No description provided for @noResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try fewer words, or another way to search.'**
  String get noResultsBody;

  /// No description provided for @searchingByImage.
  ///
  /// In en, this message translates to:
  /// **'Looking for similar stickers'**
  String get searchingByImage;

  /// No description provided for @removeImage.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get removeImage;

  /// No description provided for @howISearched.
  ///
  /// In en, this message translates to:
  /// **'How I searched'**
  String get howISearched;

  /// No description provided for @searchStickers.
  ///
  /// In en, this message translates to:
  /// **'Search stickers'**
  String get searchStickers;

  /// No description provided for @favourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favourites;

  /// No description provided for @mine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get mine;

  /// No description provided for @noCollectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No collections yet'**
  String get noCollectionsTitle;

  /// No description provided for @noCollectionsBody.
  ///
  /// In en, this message translates to:
  /// **'A collection keeps stickers together, ready to share or print.'**
  String get noCollectionsBody;

  /// No description provided for @emptyCollectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty so far'**
  String get emptyCollectionTitle;

  /// No description provided for @emptyCollectionOwnerBody.
  ///
  /// In en, this message translates to:
  /// **'Open a sticker and choose Add to collection.'**
  String get emptyCollectionOwnerBody;

  /// No description provided for @emptyCollectionBody.
  ///
  /// In en, this message translates to:
  /// **'Its owner hasn\'t added anything.'**
  String get emptyCollectionBody;

  /// No description provided for @browseStickers.
  ///
  /// In en, this message translates to:
  /// **'Browse stickers'**
  String get browseStickers;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @makePack.
  ///
  /// In en, this message translates to:
  /// **'Make a sheet pack'**
  String get makePack;

  /// No description provided for @editCollection.
  ///
  /// In en, this message translates to:
  /// **'Edit collection'**
  String get editCollection;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @myPrints.
  ///
  /// In en, this message translates to:
  /// **'My prints'**
  String get myPrints;

  /// No description provided for @newSheet.
  ///
  /// In en, this message translates to:
  /// **'New sheet'**
  String get newSheet;

  /// No description provided for @newPack.
  ///
  /// In en, this message translates to:
  /// **'New pack'**
  String get newPack;

  /// No description provided for @noSheetsTitle.
  ///
  /// In en, this message translates to:
  /// **'No sheets yet'**
  String get noSheetsTitle;

  /// No description provided for @noSheetsBody.
  ///
  /// In en, this message translates to:
  /// **'A sheet puts up to 20 stickers on one A4 page.'**
  String get noSheetsBody;

  /// No description provided for @noPacksTitle.
  ///
  /// In en, this message translates to:
  /// **'No packs yet'**
  String get noPacksTitle;

  /// No description provided for @noPacksBody.
  ///
  /// In en, this message translates to:
  /// **'A pack joins two or more sheets into one file.'**
  String get noPacksBody;

  /// No description provided for @sheetsInPack.
  ///
  /// In en, this message translates to:
  /// **'Sheets in this pack'**
  String get sheetsInPack;

  /// No description provided for @stickersOnSheet.
  ///
  /// In en, this message translates to:
  /// **'Stickers on this sheet'**
  String get stickersOnSheet;

  /// No description provided for @openFullSize.
  ///
  /// In en, this message translates to:
  /// **'Open full size'**
  String get openFullSize;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @getPdf.
  ///
  /// In en, this message translates to:
  /// **'Get PDF'**
  String get getPdf;

  /// No description provided for @getPng.
  ///
  /// In en, this message translates to:
  /// **'Get PNG'**
  String get getPng;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @arrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get arrange;

  /// No description provided for @sheetIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Put at least one sticker on the sheet.'**
  String get sheetIsEmpty;

  /// No description provided for @nonPublicTitle.
  ///
  /// In en, this message translates to:
  /// **'Some stickers aren\'t public'**
  String get nonPublicTitle;

  /// No description provided for @nonPublicBody.
  ///
  /// In en, this message translates to:
  /// **'Sheets are public. Anyone will be able to see these stickers on it.'**
  String get nonPublicBody;

  /// No description provided for @makePublicSheet.
  ///
  /// In en, this message translates to:
  /// **'Make the sheet'**
  String get makePublicSheet;

  /// No description provided for @createSheet.
  ///
  /// In en, this message translates to:
  /// **'Create sheet'**
  String get createSheet;

  /// No description provided for @sheetPreview.
  ///
  /// In en, this message translates to:
  /// **'Sheet preview'**
  String get sheetPreview;

  /// No description provided for @encodingBody.
  ///
  /// In en, this message translates to:
  /// **'Making the files takes about a minute.'**
  String get encodingBody;

  /// No description provided for @printsArePublic.
  ///
  /// In en, this message translates to:
  /// **'Everyone can see and download prints.'**
  String get printsArePublic;

  /// No description provided for @pickTwoSheets.
  ///
  /// In en, this message translates to:
  /// **'Pick at least two'**
  String get pickTwoSheets;

  /// No description provided for @createPack.
  ///
  /// In en, this message translates to:
  /// **'Create pack'**
  String get createPack;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutBlob.
  ///
  /// In en, this message translates to:
  /// **'About BLOB'**
  String get aboutBlob;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Open source licences'**
  String get licences;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @followPhone.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get followPhone;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @menuSide.
  ///
  /// In en, this message translates to:
  /// **'Menu side'**
  String get menuSide;

  /// No description provided for @menuSideHelp.
  ///
  /// In en, this message translates to:
  /// **'When you hold the phone sideways.'**
  String get menuSideHelp;

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get left;

  /// No description provided for @right.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get right;

  /// No description provided for @syncedFromSignIn.
  ///
  /// In en, this message translates to:
  /// **'Name and email come from your sign-in account.'**
  String get syncedFromSignIn;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @usernameHelp.
  ///
  /// In en, this message translates to:
  /// **'Your avatar is drawn from it, so it changes too.'**
  String get usernameHelp;

  /// No description provided for @uploads.
  ///
  /// In en, this message translates to:
  /// **'Uploads'**
  String get uploads;

  /// No description provided for @nothingHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHereYet;

  /// No description provided for @noUploadsBody.
  ///
  /// In en, this message translates to:
  /// **'Stickers you upload show up here, with their review status.'**
  String get noUploadsBody;

  /// No description provided for @noFavouritesTitle.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get noFavouritesTitle;

  /// No description provided for @noFavouritesBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a sticker, collection or print to keep it here.'**
  String get noFavouritesBody;

  /// No description provided for @noBlobbersTitle.
  ///
  /// In en, this message translates to:
  /// **'No blobbers found'**
  String get noBlobbersTitle;

  /// No description provided for @noBlobbersBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name.'**
  String get noBlobbersBody;

  /// No description provided for @myBlobber.
  ///
  /// In en, this message translates to:
  /// **'My blobber page'**
  String get myBlobber;

  /// No description provided for @sendForReview.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get sendForReview;

  /// No description provided for @sendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get sendAgain;

  /// No description provided for @blobberLocked.
  ///
  /// In en, this message translates to:
  /// **'You can edit again once a moderator has looked at it.'**
  String get blobberLocked;

  /// No description provided for @blobberIntro.
  ///
  /// In en, this message translates to:
  /// **'The public page people see when they tap your name. Changes go live after review.'**
  String get blobberIntro;

  /// No description provided for @seePublicPage.
  ///
  /// In en, this message translates to:
  /// **'See public page'**
  String get seePublicPage;

  /// No description provided for @linkBlobber.
  ///
  /// In en, this message translates to:
  /// **'Link a blobber'**
  String get linkBlobber;

  /// No description provided for @linkBlobberBody.
  ///
  /// In en, this message translates to:
  /// **'Were you credited under another name? Ask to link that blobber to your account. Its stickers move to your page once an admin agrees.'**
  String get linkBlobberBody;

  /// No description provided for @linkBlobberHint.
  ///
  /// In en, this message translates to:
  /// **'How can we tell it\'s you?'**
  String get linkBlobberHint;

  /// No description provided for @linkRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. An admin will look at it.'**
  String get linkRequestSent;

  /// No description provided for @sendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// No description provided for @picture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get picture;

  /// No description provided for @banner.
  ///
  /// In en, this message translates to:
  /// **'Banner'**
  String get banner;

  /// No description provided for @choosePicture.
  ///
  /// In en, this message translates to:
  /// **'Choose picture'**
  String get choosePicture;

  /// No description provided for @replacePicture.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replacePicture;

  /// No description provided for @showOnPage.
  ///
  /// In en, this message translates to:
  /// **'Show on the page'**
  String get showOnPage;

  /// No description provided for @links.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get links;

  /// No description provided for @addLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get addLink;

  /// No description provided for @editLink.
  ///
  /// In en, this message translates to:
  /// **'Edit link'**
  String get editLink;

  /// No description provided for @linkWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get linkWebsite;

  /// No description provided for @linkShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get linkShop;

  /// No description provided for @linkOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get linkOther;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @linkText.
  ///
  /// In en, this message translates to:
  /// **'Link text'**
  String get linkText;

  /// No description provided for @linkTextHelp.
  ///
  /// In en, this message translates to:
  /// **'Your handle, for example. Empty shows the address.'**
  String get linkTextHelp;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @whatsappPack.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp pack'**
  String get whatsappPack;

  /// No description provided for @whatsappAdded.
  ///
  /// In en, this message translates to:
  /// **'The pack is in WhatsApp'**
  String get whatsappAdded;

  /// No description provided for @whatsappMissing.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp isn\'t installed on this phone.'**
  String get whatsappMissing;

  /// No description provided for @whatsappFailed.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp didn\'t take the pack. Update WhatsApp and try again.'**
  String get whatsappFailed;

  /// No description provided for @sendPackAgain.
  ///
  /// In en, this message translates to:
  /// **'Send to WhatsApp again'**
  String get sendPackAgain;

  /// No description provided for @waitingForWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Waiting for WhatsApp'**
  String get waitingForWhatsapp;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @updateSuggested.
  ///
  /// In en, this message translates to:
  /// **'A newer version of BLOB is out.'**
  String get updateSuggested;

  /// No description provided for @updateNeeded.
  ///
  /// In en, this message translates to:
  /// **'Update BLOB'**
  String get updateNeeded;

  /// No description provided for @updateNeededBody.
  ///
  /// In en, this message translates to:
  /// **'This version no longer works. Get the new one to go on.'**
  String get updateNeededBody;

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Empty} one{1 item} other{{n} items}}'**
  String itemCount(int n);

  /// No description provided for @sheetCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 sheet} other{{n} sheets}}'**
  String sheetCount(int n);

  /// No description provided for @stickerCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 sticker} other{{n} stickers}}'**
  String stickerCount(int n);

  /// No description provided for @fileTooBig.
  ///
  /// In en, this message translates to:
  /// **'That file is over {n} MB. Pick a smaller one.'**
  String fileTooBig(int n);

  /// No description provided for @pickLimit.
  ///
  /// In en, this message translates to:
  /// **'{n} is the most you can pick.'**
  String pickLimit(int n);

  /// No description provided for @pickForSheet.
  ///
  /// In en, this message translates to:
  /// **'Pick up to {n} stickers for one A4 page.'**
  String pickForSheet(int n);

  /// No description provided for @arrangeCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Arrange 1 sticker} other{Arrange {n} stickers}}'**
  String arrangeCount(int n);

  /// No description provided for @continueCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, other{Continue with {n} sheets}}'**
  String continueCount(int n);

  /// No description provided for @pickMore.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Pick 1 more} other{Pick {n} more}}'**
  String pickMore(int n);

  /// No description provided for @addToWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, other{Add {n} to WhatsApp}}'**
  String addToWhatsapp(int n);

  /// No description provided for @preparingStickers.
  ///
  /// In en, this message translates to:
  /// **'Preparing {done} of {total}'**
  String preparingStickers(int done, int total);

  /// No description provided for @removeNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeNamed(String name);

  /// No description provided for @useNewBlobber.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” as a new blobber'**
  String useNewBlobber(String name);

  /// No description provided for @moreInCategory.
  ///
  /// In en, this message translates to:
  /// **'More in {name}'**
  String moreInCategory(String name);

  /// No description provided for @byAuthor.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String byAuthor(String name);

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {name}'**
  String version(String name);

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @newSticker.
  ///
  /// In en, this message translates to:
  /// **'New sticker'**
  String get newSticker;

  /// No description provided for @madeByUnknown.
  ///
  /// In en, this message translates to:
  /// **'I don\'t know'**
  String get madeByUnknown;

  /// No description provided for @uploadedForReview.
  ///
  /// In en, this message translates to:
  /// **'Uploaded. A moderator will look at it.'**
  String get uploadedForReview;

  /// No description provided for @noDesignTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t open this one'**
  String get noDesignTitle;

  /// No description provided for @noRemixBody.
  ///
  /// In en, this message translates to:
  /// **'This sticker has no design that can be remixed.'**
  String get noRemixBody;

  /// No description provided for @noDesignBody.
  ///
  /// In en, this message translates to:
  /// **'The original design of this sticker isn\'t stored, so its picture can\'t be changed.'**
  String get noDesignBody;

  /// No description provided for @pickMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with a picture, GIF or video'**
  String get pickMediaTitle;

  /// No description provided for @pickMediaBody.
  ///
  /// In en, this message translates to:
  /// **'It stays on your phone until you send it. GIFs up to 3 MB. MP4 videos up to 12 MB and 20 seconds.'**
  String get pickMediaBody;

  /// No description provided for @chooseMedia.
  ///
  /// In en, this message translates to:
  /// **'Choose from phone'**
  String get chooseMedia;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @mediaUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be used. Try a PNG, JPEG, WebP, GIF or MP4.'**
  String get mediaUnsupported;

  /// No description provided for @unsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet'**
  String get unsentTitle;

  /// No description provided for @discardDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this sticker?'**
  String get discardDraftTitle;

  /// No description provided for @discardDraftBody.
  ///
  /// In en, this message translates to:
  /// **'It was never sent, so it can\'t be brought back.'**
  String get discardDraftBody;

  /// No description provided for @stickerPreview.
  ///
  /// In en, this message translates to:
  /// **'Your sticker'**
  String get stickerPreview;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get saving;

  /// No description provided for @uploadingFile.
  ///
  /// In en, this message translates to:
  /// **'Uploading {n} of {total}'**
  String uploadingFile(int n, int total);

  /// No description provided for @remixOf.
  ///
  /// In en, this message translates to:
  /// **'Remix of {name}'**
  String remixOf(String name);

  /// No description provided for @offlineBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get offlineBody;

  /// No description provided for @remixedFrom.
  ///
  /// In en, this message translates to:
  /// **'Remixed from'**
  String get remixedFrom;

  /// No description provided for @stillNeeded.
  ///
  /// In en, this message translates to:
  /// **'Still needed: {fields}'**
  String stillNeeded(String fields);

  /// No description provided for @listComma.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listComma;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @likesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 like} other{{n} likes}}'**
  String likesCount(int n);

  /// No description provided for @favouriteNamed.
  ///
  /// In en, this message translates to:
  /// **'Favourite {name}'**
  String favouriteNamed(String name);

  /// No description provided for @removedNamed.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String removedNamed(String name);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @titleUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get titleUpload;

  /// No description provided for @titleCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get titleCredit;

  /// No description provided for @titleName.
  ///
  /// In en, this message translates to:
  /// **'Name it'**
  String get titleName;

  /// No description provided for @titleDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get titleDetails;

  /// No description provided for @titleLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get titleLink;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'{slug, select, memes{Memes} reactions{Reactions} animals{Animals} people{People} gaming{Gaming} anime{Anime} movies{Movies} internet{Internet} miscellaneous{Miscellaneous} other{}}'**
  String categoryLabel(String slug);

  /// No description provided for @collectionsArePacksTitle.
  ///
  /// In en, this message translates to:
  /// **'Your collections are WhatsApp sticker packs too'**
  String get collectionsArePacksTitle;

  /// No description provided for @collectionsArePacksBody.
  ///
  /// In en, this message translates to:
  /// **'Put 3 or more stickers in one, then tap its chat icon to add it to WhatsApp.'**
  String get collectionsArePacksBody;

  /// No description provided for @noPackCollectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with a collection'**
  String get noPackCollectionsTitle;

  /// No description provided for @noPackCollectionsBody.
  ///
  /// In en, this message translates to:
  /// **'Collect at least 3 stickers you like. Then send them to WhatsApp as a pack.'**
  String get noPackCollectionsBody;

  /// No description provided for @inWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'In WhatsApp'**
  String get inWhatsapp;

  /// No description provided for @earlierPacks.
  ///
  /// In en, this message translates to:
  /// **'Earlier packs'**
  String get earlierPacks;

  /// No description provided for @updateInWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Update in WhatsApp'**
  String get updateInWhatsapp;

  /// No description provided for @addToWhatsappPack.
  ///
  /// In en, this message translates to:
  /// **'Add to a WhatsApp pack'**
  String get addToWhatsappPack;

  /// No description provided for @addToWhatsappPackBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the collection your pack is made from.'**
  String get addToWhatsappPackBody;

  /// No description provided for @packNeedsMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 more sticker needed} other{{n} more stickers needed}}'**
  String packNeedsMoreTitle(int n);

  /// No description provided for @packNeedsMoreOwnerBody.
  ///
  /// In en, this message translates to:
  /// **'A WhatsApp pack needs at least 3 stickers. Add more to this collection, then come back.'**
  String get packNeedsMoreOwnerBody;

  /// No description provided for @packNeedsMoreBody.
  ///
  /// In en, this message translates to:
  /// **'A WhatsApp pack needs at least 3 stickers. Make your own collection with the ones you like.'**
  String get packNeedsMoreBody;

  /// No description provided for @printsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 print is left out. Packs only hold stickers.} other{{n} prints are left out. Packs only hold stickers.}}'**
  String printsLeftOut(int n);

  /// No description provided for @packHoldsThirty.
  ///
  /// In en, this message translates to:
  /// **'A pack holds 30 stickers. Tap to choose which ones.'**
  String get packHoldsThirty;

  /// No description provided for @trimNamed.
  ///
  /// In en, this message translates to:
  /// **'Trim {name}'**
  String trimNamed(String name);

  /// No description provided for @trimTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the part'**
  String get trimTitle;

  /// No description provided for @trimBody.
  ///
  /// In en, this message translates to:
  /// **'A WhatsApp sticker can be up to 10 seconds long. Shorter clips look smoother.'**
  String get trimBody;

  /// No description provided for @soundInPack.
  ///
  /// In en, this message translates to:
  /// **'Sound in the pack'**
  String get soundInPack;

  /// No description provided for @useThisPart.
  ///
  /// In en, this message translates to:
  /// **'Use this part'**
  String get useThisPart;

  /// No description provided for @clipSeconds.
  ///
  /// In en, this message translates to:
  /// **'{s} s'**
  String clipSeconds(String s);

  /// No description provided for @clipRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} s'**
  String clipRange(String from, String to);

  /// No description provided for @packSounds.
  ///
  /// In en, this message translates to:
  /// **'Only send sounds you have the rights to. Older versions of WhatsApp show the stickers without sound.'**
  String get packSounds;

  /// No description provided for @stickersFailed.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 sticker couldn\'t be prepared. Try again, or tap it to leave it out.} other{{n} stickers couldn\'t be prepared. Try again, or tap them to leave them out.}}'**
  String stickersFailed(int n);

  /// No description provided for @stickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t be prepared'**
  String get stickerFailed;

  /// No description provided for @packKeepsOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep this page open. Clips take a few seconds each.'**
  String get packKeepsOpen;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
