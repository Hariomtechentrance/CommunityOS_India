import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_as.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_brx.dart';
import 'app_localizations_doi.dart';
import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_kok.dart';
import 'app_localizations_ks.dart';
import 'app_localizations_mai.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_mni.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ne.dart';
import 'app_localizations_or.dart';
import 'app_localizations_pa.dart';
import 'app_localizations_sa.dart';
import 'app_localizations_sat.dart';
import 'app_localizations_sd.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';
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
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('as'),
    Locale('bn'),
    Locale('brx'),
    Locale('doi'),
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
    Locale('kn'),
    Locale('kok'),
    Locale('ks'),
    Locale('mai'),
    Locale('ml'),
    Locale('mni'),
    Locale('mr'),
    Locale('ne'),
    Locale('or'),
    Locale('pa'),
    Locale('sa'),
    Locale('sat'),
    Locale('sd'),
    Locale('ta'),
    Locale('te'),
    Locale('ur'),
  ];

  /// App name, shown on the landing screen and app bar
  ///
  /// In en, this message translates to:
  /// **'NIKAT'**
  String get appName;

  /// No description provided for @landingTagline.
  ///
  /// In en, this message translates to:
  /// **'The Operating System for Every Indian Locality'**
  String get landingTagline;

  /// No description provided for @landingDescription.
  ///
  /// In en, this message translates to:
  /// **'One verified digital space for every apartment, society, colony, and locality in India - replacing WhatsApp groups, paper notices, and phone calls with a single AI-powered community platform.'**
  String get landingDescription;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumberLabel;

  /// No description provided for @enterPhoneToContinue.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to continue'**
  String get enterPhoneToContinue;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @verifyOtp.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get verifyOtp;

  /// No description provided for @enterCodeSentToPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter the code sent to your phone'**
  String get enterCodeSentToPhone;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @didntReceiveCodeResend.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive the code? Resend'**
  String get didntReceiveCodeResend;

  /// No description provided for @cancelBackToMainPage.
  ///
  /// In en, this message translates to:
  /// **'Cancel and go back to main page'**
  String get cancelBackToMainPage;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navReels.
  ///
  /// In en, this message translates to:
  /// **'Reels'**
  String get navReels;

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get actionSubmit;

  /// No description provided for @actionShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get actionShare;

  /// No description provided for @actionComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get actionComment;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguage;

  /// Language picker option: follow the device language setting
  ///
  /// In en, this message translates to:
  /// **'Phone\'s language'**
  String get languageFollowDevice;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिंदी (Hindi)'**
  String get languageHindi;

  /// No description provided for @pillarsHeadline.
  ///
  /// In en, this message translates to:
  /// **'Everything your locality needs, in one app'**
  String get pillarsHeadline;

  /// No description provided for @pillarsSubheadline.
  ///
  /// In en, this message translates to:
  /// **'A growing set of modules built for Indian communities.'**
  String get pillarsSubheadline;

  /// No description provided for @badgeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get badgeLive;

  /// No description provided for @badgeComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get badgeComingSoon;

  /// No description provided for @pillarSocietyTitle.
  ///
  /// In en, this message translates to:
  /// **'Society Management'**
  String get pillarSocietyTitle;

  /// No description provided for @pillarSocietyDesc.
  ///
  /// In en, this message translates to:
  /// **'Notices, complaints, and verified membership approval for your society.'**
  String get pillarSocietyDesc;

  /// No description provided for @pillarSocietyFeature1.
  ///
  /// In en, this message translates to:
  /// **'Notices & announcements'**
  String get pillarSocietyFeature1;

  /// No description provided for @pillarSocietyFeature2.
  ///
  /// In en, this message translates to:
  /// **'Complaint tracking'**
  String get pillarSocietyFeature2;

  /// No description provided for @pillarSocietyFeature3.
  ///
  /// In en, this message translates to:
  /// **'Member approval workflow'**
  String get pillarSocietyFeature3;

  /// No description provided for @pillarCommunityTitle.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get pillarCommunityTitle;

  /// No description provided for @pillarCommunityDesc.
  ///
  /// In en, this message translates to:
  /// **'Posts, questions, recommendations, polls, events, lost & found.'**
  String get pillarCommunityDesc;

  /// No description provided for @pillarCommunityFeature1.
  ///
  /// In en, this message translates to:
  /// **'Posts & discussions'**
  String get pillarCommunityFeature1;

  /// No description provided for @pillarCommunityFeature2.
  ///
  /// In en, this message translates to:
  /// **'Polls & events'**
  String get pillarCommunityFeature2;

  /// No description provided for @pillarCommunityFeature3.
  ///
  /// In en, this message translates to:
  /// **'Lost & found'**
  String get pillarCommunityFeature3;

  /// No description provided for @pillarMarketplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Hyperlocal Marketplace'**
  String get pillarMarketplaceTitle;

  /// No description provided for @pillarMarketplaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Buy, sell, rent, donate and exchange within your locality.'**
  String get pillarMarketplaceDesc;

  /// No description provided for @pillarMarketplaceFeature1.
  ///
  /// In en, this message translates to:
  /// **'Buy & sell'**
  String get pillarMarketplaceFeature1;

  /// No description provided for @pillarMarketplaceFeature2.
  ///
  /// In en, this message translates to:
  /// **'Rent & donate'**
  String get pillarMarketplaceFeature2;

  /// No description provided for @pillarMarketplaceFeature3.
  ///
  /// In en, this message translates to:
  /// **'Second-hand goods'**
  String get pillarMarketplaceFeature3;

  /// No description provided for @pillarCommerceTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Commerce'**
  String get pillarCommerceTitle;

  /// No description provided for @pillarCommerceDesc.
  ///
  /// In en, this message translates to:
  /// **'Every local business gets a page - residents book directly.'**
  String get pillarCommerceDesc;

  /// No description provided for @pillarCommerceFeature1.
  ///
  /// In en, this message translates to:
  /// **'Business directory'**
  String get pillarCommerceFeature1;

  /// No description provided for @pillarCommerceFeature2.
  ///
  /// In en, this message translates to:
  /// **'Direct booking'**
  String get pillarCommerceFeature2;

  /// No description provided for @pillarCommerceFeature3.
  ///
  /// In en, this message translates to:
  /// **'Ratings & reviews'**
  String get pillarCommerceFeature3;

  /// No description provided for @pillarAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get pillarAiTitle;

  /// No description provided for @pillarAiDesc.
  ///
  /// In en, this message translates to:
  /// **'Ask instead of searching - \"Find me a trusted plumber.\"'**
  String get pillarAiDesc;

  /// No description provided for @pillarAiFeature1.
  ///
  /// In en, this message translates to:
  /// **'Natural-language search'**
  String get pillarAiFeature1;

  /// No description provided for @pillarAiFeature2.
  ///
  /// In en, this message translates to:
  /// **'Trusted recommendations'**
  String get pillarAiFeature2;

  /// No description provided for @pillarAiFeature3.
  ///
  /// In en, this message translates to:
  /// **'Availability lookup'**
  String get pillarAiFeature3;

  /// No description provided for @pillarFestivalTitle.
  ///
  /// In en, this message translates to:
  /// **'Festival Module'**
  String get pillarFestivalTitle;

  /// No description provided for @pillarFestivalDesc.
  ///
  /// In en, this message translates to:
  /// **'Digitize festival donations, volunteering, and schedules.'**
  String get pillarFestivalDesc;

  /// No description provided for @pillarFestivalFeature1.
  ///
  /// In en, this message translates to:
  /// **'Donation tracking'**
  String get pillarFestivalFeature1;

  /// No description provided for @pillarFestivalFeature2.
  ///
  /// In en, this message translates to:
  /// **'Volunteer sign-up'**
  String get pillarFestivalFeature2;

  /// No description provided for @pillarFestivalFeature3.
  ///
  /// In en, this message translates to:
  /// **'Event schedules'**
  String get pillarFestivalFeature3;

  /// No description provided for @pillarEmergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get pillarEmergencyTitle;

  /// No description provided for @pillarEmergencyDesc.
  ///
  /// In en, this message translates to:
  /// **'One button to alert family, neighbors, and security.'**
  String get pillarEmergencyDesc;

  /// No description provided for @pillarEmergencyFeature1.
  ///
  /// In en, this message translates to:
  /// **'One-tap SOS'**
  String get pillarEmergencyFeature1;

  /// No description provided for @pillarEmergencyFeature2.
  ///
  /// In en, this message translates to:
  /// **'Neighbor alerts'**
  String get pillarEmergencyFeature2;

  /// No description provided for @pillarEmergencyFeature3.
  ///
  /// In en, this message translates to:
  /// **'Security notification'**
  String get pillarEmergencyFeature3;

  /// No description provided for @pillarHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Domestic Help'**
  String get pillarHelpTitle;

  /// No description provided for @pillarHelpDesc.
  ///
  /// In en, this message translates to:
  /// **'Find trusted cooks, drivers, maids, and more.'**
  String get pillarHelpDesc;

  /// No description provided for @pillarHelpFeature1.
  ///
  /// In en, this message translates to:
  /// **'Verified helpers'**
  String get pillarHelpFeature1;

  /// No description provided for @pillarHelpFeature2.
  ///
  /// In en, this message translates to:
  /// **'Availability status'**
  String get pillarHelpFeature2;

  /// No description provided for @pillarHelpFeature3.
  ///
  /// In en, this message translates to:
  /// **'Direct contact'**
  String get pillarHelpFeature3;

  /// No description provided for @pillarJobsTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Jobs'**
  String get pillarJobsTitle;

  /// No description provided for @pillarJobsDesc.
  ///
  /// In en, this message translates to:
  /// **'Hire and get hired within your locality.'**
  String get pillarJobsDesc;

  /// No description provided for @pillarJobsFeature1.
  ///
  /// In en, this message translates to:
  /// **'Post a need'**
  String get pillarJobsFeature1;

  /// No description provided for @pillarJobsFeature2.
  ///
  /// In en, this message translates to:
  /// **'Local hiring'**
  String get pillarJobsFeature2;

  /// No description provided for @pillarJobsFeature3.
  ///
  /// In en, this message translates to:
  /// **'Quick responses'**
  String get pillarJobsFeature3;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// UI text in lib/core/widgets/ai_generated_badge.dart
  ///
  /// In en, this message translates to:
  /// **'Our AI detector thinks this text may be AI-generated. This is an automated guess, not a verified fact.'**
  String get ourAiDetectorThinksThisText;

  /// UI text in lib/core/widgets/ai_generated_badge.dart
  ///
  /// In en, this message translates to:
  /// **'Possibly AI-written'**
  String get possiblyAiWritten2;

  /// UI text in lib/core/widgets/dictation_button.dart
  ///
  /// In en, this message translates to:
  /// **'Speak to type'**
  String get speakToType;

  /// UI text in lib/core/widgets/dictation_button.dart
  ///
  /// In en, this message translates to:
  /// **'Speech recognition unavailable'**
  String get speechRecognitionUnavailable;

  /// UI text in lib/core/widgets/upload_progress_label.dart
  ///
  /// In en, this message translates to:
  /// **'Compressing video… {percent}%'**
  String compressingVideo(Object percent);

  /// UI text in lib/core/widgets/upload_progress_label.dart
  ///
  /// In en, this message translates to:
  /// **'Uploading… {percent}%'**
  String uploading(Object percent);

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Title and description are required.'**
  String get titleAndDescriptionAreRequired;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Headline'**
  String get headline;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pincode'**
  String get pincode;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{value} km'**
  String km(Object value);

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'This ad will be shown to users across India.'**
  String get thisAdWillBeShownTo;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Total budget (₹)'**
  String get totalBudget;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Minimum ₹100. Paid once via Razorpay before the campaign goes live.'**
  String get minimum100PaidOnceViaRazorpay;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get continueToPayment;

  /// UI text in lib/features/ads/my_campaigns_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My ad campaigns'**
  String get myAdCampaigns;

  /// UI text in lib/features/ads/my_campaigns_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New campaign'**
  String get newCampaign;

  /// UI text in lib/features/ads/my_campaigns_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{value} · ₹{value2} budget'**
  String budget2(Object value, Object value2);

  /// UI text in lib/features/ads/my_campaigns_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Complete payment'**
  String get completePayment;

  /// UI text in lib/features/ads/sponsored_post_card.dart
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get sponsored;

  /// UI text in lib/features/ads/sponsored_post_card.dart
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get learnMore;

  /// UI text in lib/features/ai/community_assistant_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Ask the community'**
  String get askTheCommunity;

  /// UI text in lib/features/ai/community_assistant_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Ask anything about this community\'s recent notices, events, and posts - e.g. \"Any meetups this week?\"'**
  String get askAnythingAboutThisCommunityS;

  /// UI text in lib/features/ai/community_assistant_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Ask a question...'**
  String get askAQuestion;

  /// UI text in lib/features/ai/translate_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get translateTo;

  /// UI text in lib/features/ai/translate_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translate;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Looking for'**
  String get lookingFor;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Reacted'**
  String get reacted;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get react;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'See who reacted'**
  String get seeWhoReacted;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'People who can help ({interestCount})'**
  String peopleWhoCanHelp(Object interestCount);

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Interested ({interestCount})'**
  String interested(Object interestCount);

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No one has offered to help yet.'**
  String get noOneHasOfferedToHelp;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No one yet - check back soon.'**
  String get noOneYetCheckBackSoon;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Comments ({value})'**
  String comments(Object value);

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get noCommentsYet;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get addAComment;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNote;

  /// UI text in lib/features/area/area_post_reactors_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Reactions ({value})'**
  String reactions(Object value);

  /// UI text in lib/features/area/area_post_reactors_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'No reactions yet.'**
  String get noReactionsYet;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get choosePhoto;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Generate avatar'**
  String get generateAvatar;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Professional profile'**
  String get professionalProfile;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Software Developer'**
  String get softwareDeveloper;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Skills (comma-separated)'**
  String get skillsCommaSeparated;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'React, Flutter, Node.js'**
  String get reactFlutterNodeJs;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Available for (comma-separated)'**
  String get availableForCommaSeparated;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Freelance, Jobs, Collaboration'**
  String get freelanceJobsCollaboration;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get savedPosts;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Ad campaigns'**
  String get adCampaigns;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Edit address / area'**
  String get editAddressArea;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get newPost;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Share my profile'**
  String get shareMyProfile;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Edit skills / availability'**
  String get editSkillsAvailability;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Neighbours ({value})'**
  String neighbours(Object value);

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No one else has joined this area yet.'**
  String get noOneElseHasJoinedThis;

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My posts ({value})'**
  String myPosts(Object value);

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t posted anything yet.'**
  String get youHavenTPostedAnythingYet;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is needed to record a voice note.'**
  String get microphonePermissionIsNeededToRecord;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get locationOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Near Satpur MIDC signal'**
  String get nearSatpurMidcSignal;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Badminton'**
  String get badminton;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get timeOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'6:00 PM - 7:00 PM'**
  String get text600Pm700Pm;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Partners needed'**
  String get partnersNeeded;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Service needed'**
  String get serviceNeeded;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Maid / Driver / Housekeeping'**
  String get maidDriverHousekeeping;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business category (optional)'**
  String get businessCategoryOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Restaurant / Clinic / Grocery'**
  String get restaurantClinicGrocery;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Ongoing offer (optional)'**
  String get ongoingOfferOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'20% off this week'**
  String get text20OffThisWeek;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business hours (optional)'**
  String get businessHoursOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'8 AM - 10 PM'**
  String get text8Am10Pm;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Visible to'**
  String get visibleTo;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Visible to anyone within {value} km'**
  String visibleToAnyoneWithinKm(Object value);

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t saved a pincode yet, so this will behave like \"Nearby\" until you add one in My Profile.'**
  String get youHavenTSavedAPincode;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Visible to every user across India, not just your area.'**
  String get visibleToEveryUserAcrossIndia;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Attach media (optional)'**
  String get attachMediaOptional;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get addPhotos;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{value} photo(s) selected'**
  String photoSSelected(Object value);

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get addVideo;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Remove video'**
  String get removeVideo;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Record voice note'**
  String get recordVoiceNote;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Trim: {value}s - {value2}s'**
  String trimSS(Object value, Object value2);

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Voice note recorded'**
  String get voiceNoteRecorded;

  /// UI text in lib/features/auth/google_auth.dart
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed. Please try again.'**
  String get googleSignInFailedPleaseTry;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Google sign-in unavailable: {e}'**
  String googleSignInUnavailable(Object e);

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Please log out and sign in again, then add your number.'**
  String get pleaseLogOutAndSignIn;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add your mobile number'**
  String get addYourMobileNumber;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Welcome to NIKAT'**
  String get welcomeToNikat;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Optional - lets neighbours and shops reach you, and lets you sign in with an OTP too. We\'ll text you a code.'**
  String get optionalLetsNeighboursAndShopsReach;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign in to post, chat and connect with people around you.'**
  String get signInToPostChatAnd;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Use phone number instead'**
  String get usePhoneNumberInstead;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// UI text in lib/features/auth/otp_request_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Browse without signing in'**
  String get browseWithoutSigningIn;

  /// UI text in lib/features/auth/otp_verify_screen.dart
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get text6DigitCode;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'Mobile number added to your account'**
  String get mobileNumberAddedToYourAccount;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'This number already belongs to another NIKAT account. To use that account, log out and sign in with this phone number instead.'**
  String get thisNumberAlreadyBelongsToAnother;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'A mobile number is already linked to this account.'**
  String get aMobileNumberIsAlreadyLinked;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'That phone number looks wrong - include the country code, e.g. +919876543210.'**
  String get thatPhoneNumberLooksWrongInclude;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check the SMS and try again.'**
  String get thatCodeIsnTRightCheck;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'The code expired. Go back and request a new one.'**
  String get theCodeExpiredGoBackAnd;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a while and try again.'**
  String get tooManyAttemptsPleaseWaitA;

  /// UI text in lib/features/auth/phone_verification.dart
  ///
  /// In en, this message translates to:
  /// **'Verification failed. Please try again.'**
  String get verificationFailedPleaseTryAgain;

  /// UI text in lib/features/blocks/blocked_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts'**
  String get blockedAccounts;

  /// UI text in lib/features/blocks/blocked_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// UI text in lib/features/blocks/blocked_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Profile views'**
  String get profileViews;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followers;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Catalog items'**
  String get catalogItems;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Catalog views'**
  String get catalogViews;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Broadcasts sent'**
  String get broadcastsSent;

  /// UI text in lib/features/business/business_analytics_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Total reach'**
  String get totalReach;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Title and message are required.'**
  String get titleAndMessageAreRequired;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sent to {recipientCount} followers.'**
  String sentToFollowers(Object recipientCount);

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Broadcasts'**
  String get broadcasts;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Weekend offer'**
  String get weekendOffer;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'20% off on all vegetables this weekend!'**
  String get text20OffOnAllVegetablesThis;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Goes to every follower as a push notification. Limited to one broadcast per day.'**
  String get goesToEveryFollowerAsA;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Send broadcast'**
  String get sendBroadcast;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Past broadcasts'**
  String get pastBroadcasts;

  /// UI text in lib/features/business/business_broadcast_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No broadcasts sent yet.'**
  String get noBroadcastsSentYet;

  /// UI text in lib/features/business/business_catalog_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Remove item?'**
  String get removeItem;

  /// UI text in lib/features/business/business_catalog_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" from your catalog?'**
  String deleteFromYourCatalog(Object name);

  /// UI text in lib/features/business/business_catalog_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My catalog'**
  String get myCatalog;

  /// UI text in lib/features/business/business_catalog_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// UI text in lib/features/business/business_catalog_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No catalog items yet. Add your first product or service.'**
  String get noCatalogItemsYetAddYour;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Niikat Business'**
  String get niikatBusiness;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'A storefront for your business, free of per-message pricing'**
  String get aStorefrontForYourBusinessFree;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Set up a verified business profile: list your products or services, broadcast offers to your followers, and see how many people you reach - all without paying per conversation.'**
  String get setUpAVerifiedBusinessProfile;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Set up my business profile'**
  String get setUpMyBusinessProfile;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalog;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{catalogItemCount} items'**
  String items(Object catalogItemCount);

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{broadcastCount} sent'**
  String sent(Object broadcastCount);

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Reach and engagement'**
  String get reachAndEngagement;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'View public storefront'**
  String get viewPublicStorefront;

  /// UI text in lib/features/business/business_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What customers see'**
  String get whatCustomersSee;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Item name is required.'**
  String get itemNameIsRequired;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add catalog item'**
  String get addCatalogItem;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Alphonso Mango (1kg)'**
  String get alphonsoMango1kg;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Price (₹, optional)'**
  String get priceOptional;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// UI text in lib/features/business/catalog_item_form_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business name and category are required.'**
  String get businessNameAndCategoryAreRequired;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business profile'**
  String get businessProfile;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get businessName;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Satpur Fresh Mart'**
  String get satpurFreshMart;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Grocery, Salon, Tuition classes...'**
  String get grocerySalonTuitionClasses;

  /// UI text in lib/features/business/edit_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Website / social link (optional)'**
  String get websiteSocialLinkOptional;

  /// UI text in lib/features/business/public_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// UI text in lib/features/business/public_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get business;

  /// UI text in lib/features/business/public_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// UI text in lib/features/business/public_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Follow for offers'**
  String get followForOffers;

  /// UI text in lib/features/business/public_business_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No items listed yet.'**
  String get noItemsListedYet;

  /// UI text in lib/features/calls/call_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// UI text in lib/features/calls/call_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// UI text in lib/features/calls/call_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'Hang up'**
  String get hangUp;

  /// UI text in lib/features/community/community_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get feed;

  /// UI text in lib/features/community/community_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Polls'**
  String get polls;

  /// UI text in lib/features/community/community_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// UI text in lib/features/community/community_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Today\'s community summary'**
  String get todaySCommunitySummary;

  /// UI text in lib/features/community/create_event_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get newEvent;

  /// UI text in lib/features/community/create_event_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sunday Morning Cricket'**
  String get sundayMorningCricket;

  /// UI text in lib/features/community/create_event_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// UI text in lib/features/community/create_event_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get dateTime;

  /// UI text in lib/features/community/create_event_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get createEvent;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add at least 2 options.'**
  String get addAtLeast2Options;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New poll'**
  String get newPoll;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Any cricket this Sunday?'**
  String get anyCricketThisSunday;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Option {value}'**
  String option(Object value);

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get addOption;

  /// UI text in lib/features/community/create_poll_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create poll'**
  String get createPoll;

  /// UI text in lib/features/community/create_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get titleOptional;

  /// UI text in lib/features/community/create_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What do you want to share?'**
  String get whatDoYouWantToShare;

  /// UI text in lib/features/community/event_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event;

  /// UI text in lib/features/community/event_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your RSVP'**
  String get yourRsvp;

  /// UI text in lib/features/community/event_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{value} going · {value2} maybe · {value3} not going'**
  String goingMaybeNotGoing(Object value, Object value2, Object value3);

  /// UI text in lib/features/community/events_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{value} going'**
  String going(Object value);

  /// UI text in lib/features/community/post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments2;

  /// UI text in lib/features/community/posts_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// UI text in lib/features/complaints/complaints_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Update status'**
  String get updateStatus;

  /// UI text in lib/features/complaints/complaints_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get complaints;

  /// UI text in lib/features/complaints/complaints_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Raise complaint'**
  String get raiseComplaint;

  /// UI text in lib/features/complaints/create_complaint_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Raise a complaint'**
  String get raiseAComplaint;

  /// UI text in lib/features/complaints/create_complaint_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Plumbing, Electrical, Security...'**
  String get plumbingElectricalSecurity;

  /// UI text in lib/features/complaints/create_complaint_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Submit complaint'**
  String get submitComplaint;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your interests'**
  String get yourInterests;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Niikat Connect'**
  String get niikatConnect;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Get matched with someone nearby who shares your interests - opt-in only, and Block/Report work exactly as everywhere else.'**
  String get getMatchedWithSomeoneNearbyWho;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enable Niikat Connect'**
  String get enableNiikatConnect;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'None yet - tap to add'**
  String get noneYetTapToAdd;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Finding someone...'**
  String get findingSomeone;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Find someone to talk to'**
  String get findSomeoneToTalkTo;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No match found.'**
  String get noMatchFound;

  /// UI text in lib/features/connect/connect_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// UI text in lib/features/emergency/emergency_alert_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY NEAR YOU'**
  String get emergencyNearYou;

  /// UI text in lib/features/emergency/emergency_alert_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// UI text in lib/features/emergency/emergency_alert_overlay.dart
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'We need an area/locality to alert people nearby.'**
  String get weNeedAnAreaLocalityTo;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What kind of emergency?'**
  String get whatKindOfEmergency;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get detailsOptional;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Where exactly, what happened, what help is needed'**
  String get whereExactlyWhatHappenedWhatHelp;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No area set'**
  String get noAreaSet;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get useCurrentLocation;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'SEND EMERGENCY ALERT'**
  String get sendEmergencyAlert;

  /// UI text in lib/features/events/events_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Events around you'**
  String get eventsAroundYou;

  /// UI text in lib/features/events/events_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'We don\'t have exact coordinates for your area yet. Use \"Use my current location\" from your profile setup.'**
  String get weDonTHaveExactCoordinates;

  /// UI text in lib/features/events/events_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No events nearby right now.'**
  String get noEventsNearbyRightNow;

  /// UI text in lib/features/explore/explore_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nearby businesses on map'**
  String get nearbyBusinessesOnMap;

  /// UI text in lib/features/explore/explore_screen.dart
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// UI text in lib/features/feedback/feedback_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Report a bug'**
  String get reportABug;

  /// UI text in lib/features/feedback/feedback_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Suggest a feature'**
  String get suggestAFeature;

  /// UI text in lib/features/feedback/feedback_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Leave a review'**
  String get leaveAReview;

  /// UI text in lib/features/feedback/feedback_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get somethingElse;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Please write a bit more detail.'**
  String get pleaseWriteABitMoreDetail;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your feedback has been sent to our team.'**
  String get thanksYourFeedbackHasBeenSent;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What is this about?'**
  String get whatIsThisAbout;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get yourRating;

  /// UI text in lib/features/feedback/send_feedback_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened, or what you\'d like to see...'**
  String get tellUsWhatHappenedOrWhat;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Start a goal community'**
  String get startAGoalCommunity;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'100 Days Coding Challenge'**
  String get text100DaysCodingChallenge;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What counts as a check-in?'**
  String get whatCountsAsACheckIn;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get categoryOptional;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Coding, Fitness, Reading...'**
  String get codingFitnessReading;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Duration: {durationDays} days'**
  String durationDays(Object durationDays);

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{durationDays} days'**
  String days(Object durationDays);

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Join cost (🪙 coins, optional)'**
  String get joinCostCoinsOptional;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'0 = free to join'**
  String get text0FreeToJoin;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Paid once when someone joins, goes to your Niikat Coins wallet.'**
  String get paidOnceWhenSomeoneJoinsGoes;

  /// UI text in lib/features/goals/create_goal_community_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// UI text in lib/features/goals/goal_communities_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Goal communities'**
  String get goalCommunities;

  /// UI text in lib/features/goals/goal_communities_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Start a goal'**
  String get startAGoal;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Join this community?'**
  String get joinThisCommunity;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'This costs 🪙 {joinCostCoins} coins, paid once to the creator.'**
  String thisCostsCoinsPaidOnceTo(Object joinCostCoins);

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pay & join'**
  String get payJoin;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Goal community'**
  String get goalCommunity;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'🔥 {value} day streak'**
  String dayStreak(Object value);

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Best: {value} days'**
  String bestDays(Object value);

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Checked in today'**
  String get checkedInToday;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Check in today'**
  String get checkInToday;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No check-ins yet.'**
  String get noCheckInsYet;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign in to share posts and reels with people around you.'**
  String get signInToSharePostsAnd;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign in to chat with neighbours, shops and friends.'**
  String get signInToChatWithNeighbours;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign in to set up your profile.'**
  String get signInToSetUpYour;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No posts here yet. Sign in and be the first to post in your area!'**
  String get noPostsHereYetSignIn;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Happening near you'**
  String get happeningNearYou;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Popular across India'**
  String get popularAcrossIndia;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Posts from within 25 km'**
  String get postsFromWithin25Km;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Turn on location to see posts from your area'**
  String get turnOnLocationToSeePosts;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nothing posted near you yet - here\'s what\'s happening elsewhere'**
  String get nothingPostedNearYouYetHere;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{interestCount} interested'**
  String interested2(Object interestCount);

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your locality, in one app'**
  String get yourLocalityInOneApp;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post updates, find shops and services, chat with neighbours and get emergency alerts.'**
  String get postUpdatesFindShopsAndServices;

  /// UI text in lib/features/guest/guest_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Join NIKAT - it\'s free'**
  String get joinNikatItSFree;

  /// UI text in lib/features/guest/sign_in_prompt.dart
  ///
  /// In en, this message translates to:
  /// **'Join NIKAT'**
  String get joinNikat;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Go live'**
  String get goLive;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No posts match \"{query}\".'**
  String noPostsMatch(Object query);

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Be the first to post.'**
  String get nothingHereYetBeTheFirst;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Voice note attached'**
  String get voiceNoteAttached;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You\'re in!'**
  String get youReIn;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'I\'m Available'**
  String get iMAvailable;

  /// UI text in lib/features/home/home_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nearby on map'**
  String get nearbyOnMap;

  /// UI text in lib/features/home/home_map_screen.dart
  ///
  /// In en, this message translates to:
  /// **'We don\'t have exact coordinates for your area yet. Use \"Use my current location\" from your profile setup, or just keep browsing - posts are still visible by area name from the feed.'**
  String get weDonTHaveExactCoordinates2;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your role: {value}'**
  String yourRole(Object value);

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get marketplace;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get notices;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Manage members'**
  String get manageMembers;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Committee Admin'**
  String get committeeAdmin;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get superAdmin;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// UI text in lib/features/home/society_home_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Resident'**
  String get resident;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Job posted!'**
  String get jobPosted;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post a job'**
  String get postAJob;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delivery staff needed'**
  String get deliveryStaffNeeded;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Company / business name (optional)'**
  String get companyBusinessNameOptional;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Salary min (₹, optional)'**
  String get salaryMinOptional;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Salary max (₹, optional)'**
  String get salaryMaxOptional;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Salary period'**
  String get salaryPeriod;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Contact phone (optional)'**
  String get contactPhoneOptional;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post job'**
  String get postJob;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Apply to this job'**
  String get applyToThisJob;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add a short message (optional)'**
  String get addAShortMessageOptional;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Application sent!'**
  String get applicationSent;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get job;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Call poster'**
  String get callPoster;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Close job'**
  String get closeJob;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Reopen job'**
  String get reopenJob;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Applicants ({value})'**
  String applicants(Object value);

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No applications yet.'**
  String get noApplicationsYet;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Applicant'**
  String get applicant;

  /// UI text in lib/features/jobs/job_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Mark {s}'**
  String mark(Object s);

  /// UI text in lib/features/jobs/jobs_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My applications'**
  String get myApplications;

  /// UI text in lib/features/live/go_live_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Live now'**
  String get liveNow;

  /// UI text in lib/features/live/go_live_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Could not start camera/mic: {e}'**
  String couldNotStartCameraMic(Object e);

  /// UI text in lib/features/live/go_live_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What are you streaming?'**
  String get whatAreYouStreaming;

  /// UI text in lib/features/live/go_live_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{count} watching'**
  String watching(Object count);

  /// UI text in lib/features/live/go_live_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Starting...'**
  String get starting;

  /// UI text in lib/features/live/live_now_bar.dart
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get live;

  /// UI text in lib/features/marketplace/create_listing_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New listing'**
  String get newListing;

  /// UI text in lib/features/marketplace/create_listing_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Price (₹)'**
  String get price;

  /// UI text in lib/features/marketplace/create_listing_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post listing'**
  String get postListing;

  /// UI text in lib/features/marketplace/listing_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get listing;

  /// UI text in lib/features/marketplace/listing_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Seller: {name}'**
  String seller(Object name);

  /// UI text in lib/features/marketplace/listing_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Mark as closed'**
  String get markAsClosed;

  /// UI text in lib/features/marketplace/listing_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Reactivate listing'**
  String get reactivateListing;

  /// UI text in lib/features/marketplace/listings_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sell / Rent / Give away'**
  String get sellRentGiveAway;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Join {name}'**
  String join2(Object name);

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'A Committee Admin will approve your request.'**
  String get aCommitteeAdminWillApproveYour;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter your unit details. A Committee Admin will approve your request.'**
  String get enterYourUnitDetailsACommittee;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'College email'**
  String get collegeEmail;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Unit / Flat number'**
  String get unitFlatNumber;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'A-1203'**
  String get a1203;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Block / Tower (optional)'**
  String get blockTowerOptional;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Tower A'**
  String get towerA;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Request to join'**
  String get requestToJoin;

  /// UI text in lib/features/membership/manage_members_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No unit specified'**
  String get noUnitSpecified;

  /// UI text in lib/features/membership/manage_members_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// UI text in lib/features/membership/pending_approval_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get waitingForApproval;

  /// UI text in lib/features/membership/pending_approval_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your request to join {societyName} is pending. A Committee Admin needs to approve it before you can access the community.'**
  String yourRequestToJoinIsPending(Object societyName);

  /// UI text in lib/features/membership/pending_approval_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// UI text in lib/features/membership/pending_approval_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Choose a different society'**
  String get chooseADifferentSociety;

  /// UI text in lib/features/messages/chat_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get emoji;

  /// UI text in lib/features/messages/chat_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get stickers;

  /// UI text in lib/features/mutes/muted_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Muted accounts'**
  String get mutedAccounts;

  /// UI text in lib/features/mutes/muted_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// UI text in lib/features/notices/create_notice_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New notice'**
  String get newNotice;

  /// UI text in lib/features/notices/create_notice_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get pinToTop;

  /// UI text in lib/features/notices/create_notice_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post notice'**
  String get postNotice;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Could not detect your area automatically yet - please type it in below.'**
  String get couldNotDetectYourAreaAutomatically;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Location is turned off on this phone - turn it on, or type your area below.'**
  String get locationIsTurnedOffOnThis;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Location permission is off for NIKAT - allow it in Settings, or type your area below.'**
  String get locationPermissionIsOffForNikat;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Getting your location is taking too long - check GPS/location is on, or type your area in below.'**
  String get gettingYourLocationIsTakingToo;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get completeYourProfile;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Just once - this lets you see updates, shops, and neighbours near you.'**
  String get justOnceThisLetsYouSee;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Amit K.'**
  String get amitK;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Flat / house / street'**
  String get flatHouseStreet;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Locality / area name'**
  String get localityAreaName;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nashik Satpur'**
  String get nashikSatpur;

  /// UI text in lib/features/onboarding/location_setup_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useMyCurrentLocation;

  /// UI text in lib/features/profile/avatar_picker_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Generate an avatar'**
  String get generateAnAvatar;

  /// UI text in lib/features/profile/avatar_picker_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// UI text in lib/features/profile/avatar_picker_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get style;

  /// UI text in lib/features/profile/avatar_picker_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Use this avatar'**
  String get useThisAvatar;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Name and description are required.'**
  String get nameAndDescriptionAreRequired;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Start a project'**
  String get startAProject;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectName;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My Startup Journey'**
  String get myStartupJourney;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What are you building?'**
  String get whatAreYouBuilding;

  /// UI text in lib/features/projects/create_project_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Startup, Coding, Fitness...'**
  String get startupCodingFitness;

  /// UI text in lib/features/projects/professional_profile_section.dart
  ///
  /// In en, this message translates to:
  /// **'Available for {a}'**
  String availableFor(Object a);

  /// UI text in lib/features/projects/professional_profile_section.dart
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projects;

  /// UI text in lib/features/projects/professional_profile_section.dart
  ///
  /// In en, this message translates to:
  /// **'{updateCount} updates'**
  String updates(Object updateCount);

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New update'**
  String get newUpdate;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Day number (optional)'**
  String get dayNumberOptional;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get whatHappened;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post update'**
  String get postUpdate;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add update'**
  String get addUpdate;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No updates yet.'**
  String get noUpdatesYet;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You don\'t have any Shop posts to link yet.'**
  String get youDonTHaveAnyShop;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Reels are limited to {inSeconds} seconds. Pick a shorter clip.'**
  String reelsAreLimitedToSecondsPick(Object inSeconds);

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pick a video first.'**
  String get pickAVideoFirst;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New reel'**
  String get newReel;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Tap to pick a video'**
  String get tapToPickAVideo;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Caption (optional)'**
  String get captionOptional;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Shopping: {title}'**
  String shopping(Object title);

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Link a shop post (optional)'**
  String get linkAShopPostOptional;

  /// UI text in lib/features/reels/create_reel_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Post reel'**
  String get postReel;

  /// UI text in lib/features/reels/reel_likes_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Liked by ({value})'**
  String likedBy(Object value);

  /// UI text in lib/features/reels/reel_likes_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'No likes yet.'**
  String get noLikesYet;

  /// UI text in lib/features/reels/reels_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign in to post your own reels.'**
  String get signInToPostYourOwn;

  /// UI text in lib/features/reels/reels_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No reels yet - be the first to post one!'**
  String get noReelsYetBeTheFirst;

  /// UI text in lib/features/reels/reels_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// UI text in lib/features/reels/reels_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Shop: {title}'**
  String shop(Object title);

  /// UI text in lib/features/reels/reels_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete this reel?'**
  String get deleteThisReel;

  /// UI text in lib/features/reports/report_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Thanks for letting us know. We\'ll review this.'**
  String get thanksForLettingUsKnowWe;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get spam;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Harassment or bullying'**
  String get harassmentOrBullying;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get inappropriateContent;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Fake account'**
  String get fakeAccount;

  /// UI text in lib/features/reputation/reputation_badges.dart
  ///
  /// In en, this message translates to:
  /// **'Reputation: {score}'**
  String reputation(Object score);

  /// UI text in lib/features/search/search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search people, communities, posts, goals...'**
  String get searchPeopleCommunitiesPostsGoals;

  /// UI text in lib/features/search/search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Start typing to search everything.'**
  String get startTypingToSearchEverything;

  /// UI text in lib/features/search/search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No results.'**
  String get noResults;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Email us at {supportEmail}'**
  String emailUsAt(Object supportEmail);

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Change location'**
  String get changeLocation;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Updates automatically when location is on'**
  String get updatesAutomaticallyWhenLocationIsOn;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add mobile number'**
  String get addMobileNumber;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumber;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Allow messages from anyone'**
  String get allowMessagesFromAnyone;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Turn this off to stop new people from DMing you. Existing chats still work, and blocked users can never reach you either way.'**
  String get turnThisOffToStopNew;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Activity notifications'**
  String get activityNotifications;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Updates from people you follow'**
  String get updatesFromPeopleYouFollow;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Data saver'**
  String get dataSaver;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Don\'t auto-play reels while scrolling'**
  String get donTAutoPlayReelsWhile;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Hide like counts on my posts'**
  String get hideLikeCountsOnMyPosts;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Others see \"liked by a few people\" instead of a number. You can still see the real count yourself.'**
  String get othersSeeLikedByAFew;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Niikat Coins'**
  String get niikatCoins;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Report a bug, suggest a feature, or leave a review'**
  String get reportABugSuggestAFeature;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Permanently removes your profile, posts, and data'**
  String get permanentlyRemovesYourProfilePostsAnd;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteYourAccount;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your profile, posts, messages, wallet, and everything else tied to your account. This can\'t be undone.'**
  String get thisPermanentlyDeletesYourProfilePosts;

  /// Account deletion dialog, settings_screen.dart. Keep the word DELETE in English capitals - the user must type exactly DELETE to confirm.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get typeDeleteToConfirm;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create a society'**
  String get createASociety;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You will become this society\'s Committee Admin automatically.'**
  String get youWillBecomeThisSocietyS;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'College email domain (optional)'**
  String get collegeEmailDomainOptional;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'sandipuniversity.edu.in'**
  String get sandipuniversityEduIn;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Shown to joiners as what their college email should end with. Not independently verified - you still approve each request.'**
  String get shownToJoinersAsWhatTheir;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create society'**
  String get createSociety;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Find your society'**
  String get findYourSociety;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'College name'**
  String get collegeName;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Society name'**
  String get societyName;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No societies found. Try creating one.'**
  String get noSocietiesFoundTryCreatingOne;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create a new society'**
  String get createANewSociety;

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Story videos are limited to {inSeconds} seconds.'**
  String storyVideosAreLimitedToSeconds(Object inSeconds);

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'New story'**
  String get newStory;

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Stickers and voice notes aren\'t supported on video stories yet.'**
  String get stickersAndVoiceNotesArenT;

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add voice note'**
  String get addVoiceNote;

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// UI text in lib/features/stories/create_story_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// UI text in lib/features/stories/stories_bar.dart
  ///
  /// In en, this message translates to:
  /// **'Your story'**
  String get yourStory;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get addText;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Add stickers'**
  String get addStickers;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// UI text in lib/features/stories/story_sticker_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// UI text in lib/features/stories/story_viewers_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Viewers ({value})'**
  String viewers(Object value);

  /// UI text in lib/features/stories/story_viewers_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'No views yet.'**
  String get noViewsYet;

  /// UI text in lib/features/users/follow_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No followers yet.'**
  String get noFollowersYet;

  /// UI text in lib/features/users/follow_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Not following anyone yet.'**
  String get notFollowingAnyoneYet;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Block this account?'**
  String get blockThisAccount;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'{name} won\'t be able to message you or see your posts, and you won\'t see theirs.'**
  String wonTBeAbleToMessage(Object name);

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Blocked {name}.'**
  String blocked(Object name);

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Muted {name}. You won\'t see their posts in your feed.'**
  String mutedYouWonTSeeTheir(Object name);

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Amount (🪙)'**
  String get amount;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Call (no number shared)'**
  String get callNoNumberShared;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Gift coins'**
  String get giftCoins;

  /// UI text in lib/features/users/user_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search by @username or name'**
  String get searchByUsernameOrName;

  /// UI text in lib/features/users/user_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search for people by their @username or name.'**
  String get searchForPeopleByTheirUsername;

  /// UI text in lib/features/users/user_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No one found.'**
  String get noOneFound;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Request a payout'**
  String get requestAPayout;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Complete the payment in your browser, then pull to refresh here.'**
  String get completeThePaymentInYourBrowser;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Purchased coins'**
  String get purchasedCoins;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Gift sent'**
  String get giftSent;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Gift received'**
  String get giftReceived;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get payout;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your balance'**
  String get yourBalance;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Buy coins'**
  String get buyCoins;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Purchased coins are spent only inside Niikat and can\'t be withdrawn. Coins you earn from gifts and tips can be cashed out below.'**
  String get purchasedCoinsAreSpentOnlyInside;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// UI text in lib/features/wallet/wallet_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get noTransactionsYet;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop2;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Sports Invite'**
  String get sportsInvite;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Help Request'**
  String get helpRequest;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Social Event'**
  String get socialEvent;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Safety Alert'**
  String get safetyAlert;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Local Service'**
  String get localService;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Area Update'**
  String get areaUpdate;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get accident;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get medical;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get fire;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Women\'s Safety'**
  String get womenSSafety;

  /// UI text in lib/models/area_post.dart
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// UI text in lib/models/campaign.dart
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// UI text in lib/models/campaign.dart
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get awaitingPayment;

  /// UI text in lib/models/campaign.dart
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// UI text in lib/models/campaign.dart
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// UI text in lib/models/campaign.dart
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// UI text in lib/models/complaint.dart
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get inProgress;

  /// UI text in lib/models/complaint.dart
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get resolved;

  /// UI text in lib/models/complaint.dart
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// UI text in lib/models/event.dart
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get going2;

  /// UI text in lib/models/event.dart
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get maybe;

  /// UI text in lib/models/event.dart
  ///
  /// In en, this message translates to:
  /// **'Not going'**
  String get notGoing;

  /// UI text in lib/models/job.dart
  ///
  /// In en, this message translates to:
  /// **'Full-time'**
  String get fullTime;

  /// UI text in lib/models/job.dart
  ///
  /// In en, this message translates to:
  /// **'Part-time'**
  String get partTime;

  /// UI text in lib/models/job.dart
  ///
  /// In en, this message translates to:
  /// **'Internship'**
  String get internship;

  /// UI text in lib/models/job.dart
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get freelance;

  /// UI text in lib/models/job.dart
  ///
  /// In en, this message translates to:
  /// **'Daily wage'**
  String get dailyWage;

  /// UI text in lib/models/listing.dart
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// UI text in lib/models/listing.dart
  ///
  /// In en, this message translates to:
  /// **'For Rent'**
  String get forRent;

  /// UI text in lib/models/listing.dart
  ///
  /// In en, this message translates to:
  /// **'Property - Sale'**
  String get propertySale;

  /// UI text in lib/models/listing.dart
  ///
  /// In en, this message translates to:
  /// **'Property - Rent'**
  String get propertyRent;

  /// UI text in lib/models/listing.dart
  ///
  /// In en, this message translates to:
  /// **'For Sale'**
  String get forSale;

  /// UI text in lib/models/post.dart
  ///
  /// In en, this message translates to:
  /// **'Recommendation'**
  String get recommendation;

  /// UI text in lib/models/post.dart
  ///
  /// In en, this message translates to:
  /// **'Lost & Found'**
  String get lostFound;

  /// UI text in lib/models/post.dart
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// UI text in lib/app.dart
  ///
  /// In en, this message translates to:
  /// **'📍 Location updated to {area}'**
  String locationUpdatedTo(Object area);

  /// UI text in lib/core/widgets/ai_generated_badge.dart
  ///
  /// In en, this message translates to:
  /// **'Possibly AI-written · {confidence}%'**
  String possiblyAiWritten(Object confidence);

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Minimum budget is ₹100.'**
  String get minimumBudgetIs100;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter a pincode to target.'**
  String get enterAPincodeToTarget;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pick at least one state.'**
  String get pickAtLeastOneState;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Set your location in your profile before targeting a nearby radius.'**
  String get setYourLocationInYourProfile;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Create ad campaign'**
  String get createAdCampaign;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Objective'**
  String get objective;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Creative'**
  String get creative;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Add an image (optional)'**
  String get addAnImageOptional;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Link when tapped (optional)'**
  String get linkWhenTappedOptional;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Who should see this?'**
  String get whoShouldSeeThis;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearby;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'States'**
  String get states;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'All India'**
  String get allIndia;

  /// UI text in lib/features/ads/create_campaign_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Radius: {value} km around your location'**
  String radiusKmAroundYourLocation(Object value);

  /// UI text in lib/features/ads/my_campaigns_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t run any ad campaigns yet. Tap \"New campaign\" to reach nearby customers, your pincode, chosen states, or all of India.'**
  String get youHavenTRunAnyAd;

  /// UI text in lib/features/ai/translate_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Translated to {value}'**
  String translatedTo(Object value);

  /// UI text in lib/features/area/area_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Find me on NIKAT: @{username}'**
  String findMeOnNikat(Object username);

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My pincode only'**
  String get myPincodeOnly;

  /// UI text in lib/features/area/create_area_post_screen.dart
  ///
  /// In en, this message translates to:
  /// **'All over India'**
  String get allOverIndia;

  /// UI text in lib/features/area/saved_posts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet - tap the bookmark icon on any post.'**
  String get nothingSavedYetTapTheBookmark;

  /// UI text in lib/features/blocks/blocked_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone.'**
  String get youHavenTBlockedAnyone;

  /// UI text in lib/features/community/events_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No events yet.'**
  String get noEventsYet;

  /// UI text in lib/features/community/polls_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No polls yet.'**
  String get noPollsYet;

  /// UI text in lib/features/community/posts_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Be the first to share something.'**
  String get noPostsYetBeTheFirst;

  /// UI text in lib/features/complaints/complaints_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No complaints yet.'**
  String get noComplaintsYet;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'This instantly alerts everyone nearby (same pincode) with a real-time alert and a push notification.'**
  String get thisInstantlyAlertsEveryoneNearbySame;

  /// UI text in lib/features/emergency/emergency_sos_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Alerting: {area}'**
  String alerting(Object area);

  /// UI text in lib/features/explore/explore_screen.dart
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get viewOnMap;

  /// UI text in lib/features/explore/explore_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No new businesses posted here yet.'**
  String get noNewBusinessesPostedHereYet;

  /// UI text in lib/features/goals/goal_communities_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No goal communities yet. Start one - a 100-day coding challenge, a 30-day fitness streak, anything with a daily check-in.'**
  String get noGoalCommunitiesYetStartOne;

  /// UI text in lib/features/goals/goal_community_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Checked in! Streak: {myStreak} 🔥'**
  String checkedInStreak(Object myStreak);

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search everything'**
  String get searchEverything;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Find people'**
  String get findPeople;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'My society'**
  String get mySociety;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get jobs;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Search posts, shops, people...'**
  String get searchPostsShopsPeople;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get latest;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get forYou;

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Activity: {sportName}'**
  String activity2(Object sportName);

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Time: {activityTime}'**
  String time2(Object activityTime);

  /// UI text in lib/features/home/home_feed_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Looking for: {partnersNeeded} partner(s)'**
  String lookingForPartnerS(Object partnersNeeded);

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// UI text in lib/features/jobs/create_job_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Per project'**
  String get perProject;

  /// UI text in lib/features/jobs/jobs_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No jobs posted here yet. Be the first to post one.'**
  String get noJobsPostedHereYetBe;

  /// UI text in lib/features/jobs/my_applications_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t applied to any jobs yet.'**
  String get youHavenTAppliedToAny;

  /// UI text in lib/features/marketplace/listings_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No listings yet. Post the first one.'**
  String get noListingsYetPostTheFirst;

  /// UI text in lib/features/membership/join_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'you@{emailDomain}'**
  String you2(Object emailDomain);

  /// UI text in lib/features/membership/manage_members_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No pending join requests.'**
  String get noPendingJoinRequests;

  /// UI text in lib/features/membership/manage_members_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Claimed college email: {collegeEmail}'**
  String claimedCollegeEmail(Object collegeEmail);

  /// UI text in lib/features/membership/manage_members_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Unit {unitNumber}'**
  String unit(Object unitNumber);

  /// UI text in lib/features/messages/chat_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No conversations yet.'**
  String get noConversationsYet;

  /// UI text in lib/features/mutes/muted_accounts_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You haven\'t muted anyone.'**
  String get youHavenTMutedAnyone;

  /// UI text in lib/features/notices/notices_list_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No notices yet.'**
  String get noNoticesYet;

  /// UI text in lib/features/projects/project_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Day {dayNumber}'**
  String day(Object dayNumber);

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Apartment / Society'**
  String get apartmentSociety;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'College'**
  String get college;

  /// UI text in lib/features/societies/create_society_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Local community'**
  String get localCommunity;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Apartments'**
  String get apartments;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Colleges'**
  String get colleges;

  /// UI text in lib/features/societies/society_search_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// UI text in lib/features/users/public_profile_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Minimum payout is {minPayoutCoins} coins (₹{value}).'**
  String minimumPayoutIsCoins(Object minPayoutCoins, Object value);

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter the name on your bank/UPI account.'**
  String get enterTheNameOnYourBank;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter your UPI ID.'**
  String get enterYourUpiId;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter your account number and IFSC code.'**
  String get enterYourAccountNumberAndIfsc;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Payout requested. We\'ll process it within a few business days.'**
  String get payoutRequestedWeLlProcessIt;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Available balance'**
  String get availableBalance;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Minimum payout is {minPayoutCoins} coins (₹{value}). Payouts are reviewed and paid out by our team within a few business days.'**
  String minimumPayoutIsCoinsPayoutsAre(Object minPayoutCoins, Object value);

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Amount (coins)'**
  String get amountCoins;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Name on account'**
  String get nameOnAccount;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get upi;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get bankAccount;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get upiId;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'yourname@okaxis'**
  String get yournameOkaxis;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumber;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'IFSC code'**
  String get ifscCode;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Submit request'**
  String get submitRequest;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Payout history'**
  String get payoutHistory;

  /// UI text in lib/features/wallet/payout_screen.dart
  ///
  /// In en, this message translates to:
  /// **'No payout requests yet.'**
  String get noPayoutRequestsYet;

  /// Coin pack button in the wallet, e.g. '₹10 · 100 coins'
  ///
  /// In en, this message translates to:
  /// **'₹{rupees} · {coins} coins'**
  String coinPackLabel(Object rupees, Object coins);

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Log out of all devices'**
  String get logOutOfAllDevices;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Use this if you lost your phone or think someone else is signed in'**
  String get useThisIfYouLostYour;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Log out of all devices?'**
  String get logOutOfAllDevices2;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'You will be signed out everywhere, including this phone. Sign in again with Google or your phone number.'**
  String get youWillBeSignedOutEverywhere;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Log out everywhere'**
  String get logOutEverywhere;

  /// UI text in lib/core/legal.dart
  ///
  /// In en, this message translates to:
  /// **'By continuing, you confirm you are 18 or older and agree to our Terms of Service and Privacy Policy.'**
  String get byContinuingYouConfirmYouAre;

  /// UI text in lib/core/legal.dart
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// UI text in lib/core/legal.dart
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// UI text in lib/features/area/area_post_detail_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Hate speech'**
  String get hateSpeech;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Violence or threats'**
  String get violenceOrThreats;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Child sexual abuse or exploitation'**
  String get childSexualAbuseOrExploitation;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Scam or fraud'**
  String get scamOrFraud;

  /// UI text in lib/features/reports/reports_repository.dart
  ///
  /// In en, this message translates to:
  /// **'Pretending to be someone else'**
  String get pretendingToBeSomeoneElse;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Community Guidelines'**
  String get communityGuidelines;

  /// UI text in lib/features/settings/settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Child Safety Standards'**
  String get childSafetyStandards;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Can\'t connect to NIKAT. Check your internet connection and try again.'**
  String get canTConnectToNikatCheck;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'NIKAT is taking too long to respond. Please try again in a moment.'**
  String get nikatIsTakingTooLongTo;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get cancelled;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get yourSessionHasEndedPleaseSign;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a minute and try again.'**
  String get tooManyAttemptsPleaseWaitA2;

  /// UI text in lib/core/api_client.dart
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again in a moment.'**
  String get somethingWentWrongOnOurSide;

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Messages are end-to-end encrypted. Only you and {name} can read them, not even NIKAT. Tap to verify.'**
  String e2eOnBanner(String name);

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Messages to {name} aren\'t end-to-end encrypted yet. They will be once {name} updates NIKAT.'**
  String e2eOffBanner(String name);

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'This message can\'t be opened on this phone. It was sent before you signed in here.'**
  String get e2eCantOpenHere;

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Encrypted message'**
  String get e2eEncryptedMessage;

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Security code'**
  String get e2eSecurityCode;

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Verify encryption'**
  String get e2eVerifyEncryption;

  /// End-to-end encrypted chat (lib/features/messages/chat_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Compare this code with the one on {name}\'s phone, in person or on a call. If they match, your chat is end-to-end encrypted and no one is in between. The code changes when either of you signs in on a new phone.'**
  String e2eSecurityCodeHelp(String name);

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Choose your username'**
  String get chooseYourUsername;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Change username'**
  String get changeUsername;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Your username is how people find and mention you on NIKAT, like @rahul_vlogs or @hariom_003.'**
  String get usernameIntro;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'3 to 30 characters: letters, numbers, underscores (_) and full stops (.). You can change it again after 14 days.'**
  String get usernameRules;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get usernameChecking;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'@{username} is available'**
  String usernameAvailable(String username);

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'This is your current username'**
  String get usernameIsYours;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'@{username} is already taken'**
  String usernameTaken(String username);

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Available:'**
  String get usernameTryThese;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Use at least 3 characters.'**
  String get usernameTooShort;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Use 30 characters or fewer.'**
  String get usernameTooLong;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, underscores (_) and full stops (.) are allowed.'**
  String get usernameInvalidChars;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Include at least one letter.'**
  String get usernameNeedsLetter;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'It can\'t start or end with a full stop, or have two in a row.'**
  String get usernameBadDots;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'This username is reserved. Please choose another.'**
  String get usernameReserved;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'You can change your username again on {date}.'**
  String usernameCooldown(String date);

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Your username is now @{username}'**
  String usernameSaved(String username);

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'Pick your username'**
  String get pickUsernameTitle;

  /// Choosing your own username (lib/features/users/choose_username_screen.dart)
  ///
  /// In en, this message translates to:
  /// **'You\'re @{username} right now. Choose a name people will remember.'**
  String pickUsernameBody(String username);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'as',
    'bn',
    'brx',
    'doi',
    'en',
    'gu',
    'hi',
    'kn',
    'kok',
    'ks',
    'mai',
    'ml',
    'mni',
    'mr',
    'ne',
    'or',
    'pa',
    'sa',
    'sat',
    'sd',
    'ta',
    'te',
    'ur',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'as':
      return AppLocalizationsAs();
    case 'bn':
      return AppLocalizationsBn();
    case 'brx':
      return AppLocalizationsBrx();
    case 'doi':
      return AppLocalizationsDoi();
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
    case 'kok':
      return AppLocalizationsKok();
    case 'ks':
      return AppLocalizationsKs();
    case 'mai':
      return AppLocalizationsMai();
    case 'ml':
      return AppLocalizationsMl();
    case 'mni':
      return AppLocalizationsMni();
    case 'mr':
      return AppLocalizationsMr();
    case 'ne':
      return AppLocalizationsNe();
    case 'or':
      return AppLocalizationsOr();
    case 'pa':
      return AppLocalizationsPa();
    case 'sa':
      return AppLocalizationsSa();
    case 'sat':
      return AppLocalizationsSat();
    case 'sd':
      return AppLocalizationsSd();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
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
