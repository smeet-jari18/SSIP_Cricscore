import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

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
    Locale('en'),
    Locale('hi'),
  ];

  /// App Name
  ///
  /// In en, this message translates to:
  /// **'CricScore'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navMatches.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get navMatches;

  /// No description provided for @navTournaments.
  ///
  /// In en, this message translates to:
  /// **'Tournaments'**
  String get navTournaments;

  /// No description provided for @navTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get navTeams;

  /// No description provided for @navGrounds.
  ///
  /// In en, this message translates to:
  /// **'Grounds'**
  String get navGrounds;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @btnCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get btnCancel;

  /// No description provided for @btnSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get btnSave;

  /// No description provided for @btnDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get btnDelete;

  /// No description provided for @btnRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get btnRetry;

  /// No description provided for @btnEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get btnEdit;

  /// No description provided for @btnShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get btnShare;

  /// No description provided for @btnCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get btnCopy;

  /// No description provided for @btnDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get btnDone;

  /// No description provided for @btnClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get btnClose;

  /// No description provided for @btnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get btnConfirm;

  /// No description provided for @btnBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get btnBack;

  /// No description provided for @btnNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get btnNext;

  /// No description provided for @btnContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get btnContinue;

  /// No description provided for @btnSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get btnSubmit;

  /// No description provided for @btnSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get btnSearch;

  /// No description provided for @btnFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get btnFilter;

  /// No description provided for @btnStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get btnStart;

  /// No description provided for @btnStartMatch.
  ///
  /// In en, this message translates to:
  /// **'Start Match'**
  String get btnStartMatch;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUp;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOut;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get authForgotPassword;

  /// No description provided for @authSendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get authSendResetLink;

  /// No description provided for @authVerifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get authVerifyEmailTitle;

  /// No description provided for @authVerifyEmailPrompt.
  ///
  /// In en, this message translates to:
  /// **'We have sent a verification email to:'**
  String get authVerifyEmailPrompt;

  /// No description provided for @authVerifiedButton.
  ///
  /// In en, this message translates to:
  /// **'I\'ve verified'**
  String get authVerifiedButton;

  /// No description provided for @authResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get authResendEmail;

  /// No description provided for @authResendCooldown.
  ///
  /// In en, this message translates to:
  /// **'Resend available in {seconds}s'**
  String authResendCooldown(int seconds);

  /// No description provided for @authSignOutDifferentEmail.
  ///
  /// In en, this message translates to:
  /// **'Use a different email / Sign out'**
  String get authSignOutDifferentEmail;

  /// No description provided for @cricketWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get cricketWide;

  /// No description provided for @cricketNoBall.
  ///
  /// In en, this message translates to:
  /// **'No Ball'**
  String get cricketNoBall;

  /// No description provided for @cricketBye.
  ///
  /// In en, this message translates to:
  /// **'Bye'**
  String get cricketBye;

  /// No description provided for @cricketLegBye.
  ///
  /// In en, this message translates to:
  /// **'Leg Bye'**
  String get cricketLegBye;

  /// No description provided for @cricketFreeHit.
  ///
  /// In en, this message translates to:
  /// **'FREE HIT'**
  String get cricketFreeHit;

  /// No description provided for @cricketFreeHitDesc.
  ///
  /// In en, this message translates to:
  /// **'FREE HIT — only run out is possible'**
  String get cricketFreeHitDesc;

  /// No description provided for @cricketWicket.
  ///
  /// In en, this message translates to:
  /// **'Wicket'**
  String get cricketWicket;

  /// No description provided for @cricketOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get cricketOver;

  /// No description provided for @cricketMaiden.
  ///
  /// In en, this message translates to:
  /// **'Maiden'**
  String get cricketMaiden;

  /// No description provided for @cricketExtras.
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get cricketExtras;

  /// No description provided for @cricketTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get cricketTarget;

  /// No description provided for @cricketCrr.
  ///
  /// In en, this message translates to:
  /// **'CRR'**
  String get cricketCrr;

  /// No description provided for @cricketRrr.
  ///
  /// In en, this message translates to:
  /// **'RRR'**
  String get cricketRrr;

  /// No description provided for @cricketToss.
  ///
  /// In en, this message translates to:
  /// **'Toss'**
  String get cricketToss;

  /// No description provided for @cricketElectedToBat.
  ///
  /// In en, this message translates to:
  /// **'elected to bat'**
  String get cricketElectedToBat;

  /// No description provided for @cricketElectedToBowl.
  ///
  /// In en, this message translates to:
  /// **'elected to bowl'**
  String get cricketElectedToBowl;

  /// No description provided for @cricketBowled.
  ///
  /// In en, this message translates to:
  /// **'Bowled'**
  String get cricketBowled;

  /// No description provided for @cricketCaught.
  ///
  /// In en, this message translates to:
  /// **'Caught'**
  String get cricketCaught;

  /// No description provided for @cricketLbw.
  ///
  /// In en, this message translates to:
  /// **'LBW'**
  String get cricketLbw;

  /// No description provided for @cricketRunOut.
  ///
  /// In en, this message translates to:
  /// **'Run Out'**
  String get cricketRunOut;

  /// No description provided for @cricketStumped.
  ///
  /// In en, this message translates to:
  /// **'Stumped'**
  String get cricketStumped;

  /// No description provided for @cricketHitWicket.
  ///
  /// In en, this message translates to:
  /// **'Hit Wicket'**
  String get cricketHitWicket;

  /// No description provided for @cricketRetiredHurt.
  ///
  /// In en, this message translates to:
  /// **'Retired Hurt'**
  String get cricketRetiredHurt;

  /// No description provided for @cricketStriker.
  ///
  /// In en, this message translates to:
  /// **'Striker'**
  String get cricketStriker;

  /// No description provided for @cricketNonStriker.
  ///
  /// In en, this message translates to:
  /// **'Non-Striker'**
  String get cricketNonStriker;

  /// No description provided for @cricketCurrentBowler.
  ///
  /// In en, this message translates to:
  /// **'Bowler'**
  String get cricketCurrentBowler;

  /// No description provided for @cricketInningsBreak.
  ///
  /// In en, this message translates to:
  /// **'Innings Break'**
  String get cricketInningsBreak;

  /// No description provided for @cricketMatchTied.
  ///
  /// In en, this message translates to:
  /// **'Match Tied'**
  String get cricketMatchTied;

  /// No description provided for @cricketNoResult.
  ///
  /// In en, this message translates to:
  /// **'No Result'**
  String get cricketNoResult;

  /// No description provided for @cricketWalkover.
  ///
  /// In en, this message translates to:
  /// **'Walkover'**
  String get cricketWalkover;

  /// No description provided for @cricketSuperOver.
  ///
  /// In en, this message translates to:
  /// **'Super Over'**
  String get cricketSuperOver;

  /// No description provided for @runsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 runs} =1{1 run} other{{count} runs}}'**
  String runsCount(int count);

  /// No description provided for @wicketsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 wickets} =1{1 wicket} other{{count} wickets}}'**
  String wicketsCount(int count);

  /// No description provided for @oversCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 overs} =1{1 over} other{{count} overs}}'**
  String oversCount(num count);

  /// No description provided for @ballsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 balls} =1{1 ball} other{{count} balls}}'**
  String ballsCount(int count);

  /// No description provided for @resultWonByRuns.
  ///
  /// In en, this message translates to:
  /// **'{team} won by {count, plural, =1{1 run} other{{count} runs}}'**
  String resultWonByRuns(String team, int count);

  /// No description provided for @resultWonByWickets.
  ///
  /// In en, this message translates to:
  /// **'{team} won by {count, plural, =1{1 wicket} other{{count} wickets}}'**
  String resultWonByWickets(String team, int count);

  /// No description provided for @scoringUndoBall.
  ///
  /// In en, this message translates to:
  /// **'Undo last ball'**
  String get scoringUndoBall;

  /// No description provided for @scoringEndInnings.
  ///
  /// In en, this message translates to:
  /// **'End Innings'**
  String get scoringEndInnings;

  /// No description provided for @scoringEndMatch.
  ///
  /// In en, this message translates to:
  /// **'End Match'**
  String get scoringEndMatch;

  /// No description provided for @scoringChangeScorer.
  ///
  /// In en, this message translates to:
  /// **'Transfer Scorer'**
  String get scoringChangeScorer;

  /// No description provided for @scoringSelectBowler.
  ///
  /// In en, this message translates to:
  /// **'Select Next Bowler'**
  String get scoringSelectBowler;

  /// No description provided for @scoringSelectDismissal.
  ///
  /// In en, this message translates to:
  /// **'Select Dismissal Type'**
  String get scoringSelectDismissal;

  /// No description provided for @scoringFielder.
  ///
  /// In en, this message translates to:
  /// **'Fielder'**
  String get scoringFielder;

  /// No description provided for @liveLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveLive;

  /// No description provided for @liveUpdatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get liveUpdatedJustNow;

  /// No description provided for @liveUpdatedSecondsAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {seconds}s ago'**
  String liveUpdatedSecondsAgo(int seconds);

  /// No description provided for @liveScorecard.
  ///
  /// In en, this message translates to:
  /// **'Scorecard'**
  String get liveScorecard;

  /// No description provided for @liveCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get liveCommentary;

  /// No description provided for @liveSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get liveSummary;

  /// No description provided for @liveInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get liveInfo;

  /// No description provided for @liveFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow match'**
  String get liveFollow;

  /// No description provided for @liveFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get liveFollowing;

  /// No description provided for @tournamentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tournaments'**
  String get tournamentsTitle;

  /// No description provided for @tournamentsNew.
  ///
  /// In en, this message translates to:
  /// **'New Tournament'**
  String get tournamentsNew;

  /// No description provided for @tournamentsTable.
  ///
  /// In en, this message translates to:
  /// **'Points Table'**
  String get tournamentsTable;

  /// No description provided for @tournamentsFixtures.
  ///
  /// In en, this message translates to:
  /// **'Fixtures'**
  String get tournamentsFixtures;

  /// No description provided for @tournamentsBracket.
  ///
  /// In en, this message translates to:
  /// **'Bracket'**
  String get tournamentsBracket;

  /// No description provided for @tournamentsTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get tournamentsTeams;

  /// No description provided for @tournamentsStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get tournamentsStats;

  /// No description provided for @tournamentsOrangeCap.
  ///
  /// In en, this message translates to:
  /// **'Orange Cap (Most Runs)'**
  String get tournamentsOrangeCap;

  /// No description provided for @tournamentsPurpleCap.
  ///
  /// In en, this message translates to:
  /// **'Purple Cap (Most Wickets)'**
  String get tournamentsPurpleCap;

  /// No description provided for @tournamentsNrr.
  ///
  /// In en, this message translates to:
  /// **'NRR'**
  String get tournamentsNrr;

  /// No description provided for @tournamentsPts.
  ///
  /// In en, this message translates to:
  /// **'Pts'**
  String get tournamentsPts;

  /// No description provided for @tournamentsPlayed.
  ///
  /// In en, this message translates to:
  /// **'P'**
  String get tournamentsPlayed;

  /// No description provided for @tournamentsWon.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get tournamentsWon;

  /// No description provided for @tournamentsLost.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get tournamentsLost;

  /// No description provided for @tournamentsTied.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get tournamentsTied;

  /// No description provided for @tournamentsNoResult.
  ///
  /// In en, this message translates to:
  /// **'NR'**
  String get tournamentsNoResult;

  /// No description provided for @teamsTitle.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get teamsTitle;

  /// No description provided for @teamsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create Team'**
  String get teamsCreate;

  /// No description provided for @teamsJoin.
  ///
  /// In en, this message translates to:
  /// **'Join Team'**
  String get teamsJoin;

  /// No description provided for @teamsMyTeams.
  ///
  /// In en, this message translates to:
  /// **'My Teams'**
  String get teamsMyTeams;

  /// No description provided for @teamsAllTeams.
  ///
  /// In en, this message translates to:
  /// **'All Teams'**
  String get teamsAllTeams;

  /// No description provided for @teamsRoster.
  ///
  /// In en, this message translates to:
  /// **'Roster'**
  String get teamsRoster;

  /// No description provided for @teamsAddPlayer.
  ///
  /// In en, this message translates to:
  /// **'Add Player'**
  String get teamsAddPlayer;

  /// No description provided for @teamsInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite Code'**
  String get teamsInviteCode;

  /// No description provided for @teamsEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-character code'**
  String get teamsEnterCode;

  /// No description provided for @teamsScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR Code'**
  String get teamsScanQr;

  /// No description provided for @teamsGrantCameraPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Camera Permission'**
  String get teamsGrantCameraPermission;

  /// No description provided for @teamsOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open App Settings'**
  String get teamsOpenAppSettings;

  /// No description provided for @teamsEnterCodeInstead.
  ///
  /// In en, this message translates to:
  /// **'Enter Code Instead'**
  String get teamsEnterCodeInstead;

  /// No description provided for @teamsRetryCamera.
  ///
  /// In en, this message translates to:
  /// **'Retry Camera'**
  String get teamsRetryCamera;

  /// No description provided for @teamsNoQrFound.
  ///
  /// In en, this message translates to:
  /// **'No QR code found in the selected image'**
  String get teamsNoQrFound;

  /// No description provided for @teamsInvalidQr.
  ///
  /// In en, this message translates to:
  /// **'Invalid QR code: not a CricScore team link or code'**
  String get teamsInvalidQr;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profilePlayerId.
  ///
  /// In en, this message translates to:
  /// **'Player ID'**
  String get profilePlayerId;

  /// No description provided for @profileMyPlayerId.
  ///
  /// In en, this message translates to:
  /// **'MY UNIQUE PLAYER ID'**
  String get profileMyPlayerId;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Cricketer Profile'**
  String get profileEdit;

  /// No description provided for @profileTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get profileTheme;

  /// No description provided for @profileThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get profileThemeLight;

  /// No description provided for @profileThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get profileThemeDark;

  /// No description provided for @profileThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get profileThemeSystem;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get profileLanguageEnglish;

  /// No description provided for @profileLanguageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिंदी (Hindi)'**
  String get profileLanguageHindi;

  /// No description provided for @profileLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get profileLanguageSystem;

  /// No description provided for @profileHelpRules.
  ///
  /// In en, this message translates to:
  /// **'Help & Cricket Rules'**
  String get profileHelpRules;

  /// No description provided for @profilePrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get profilePrivacyPolicy;

  /// No description provided for @profileTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get profileTerms;

  /// No description provided for @profileAbout.
  ///
  /// In en, this message translates to:
  /// **'About CricScore'**
  String get profileAbout;

  /// No description provided for @profileContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get profileContactSupport;

  /// No description provided for @profileRateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate CricScore'**
  String get profileRateApp;

  /// No description provided for @profileLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get profileLicenses;

  /// No description provided for @profileShareUsageData.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage data'**
  String get profileShareUsageData;

  /// No description provided for @profileShareUsageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Helps improve stability and scoring features'**
  String get profileShareUsageSubtitle;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get profileDeleteAccount;

  /// No description provided for @profileDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete your cricketer profile, player code, memberships, and cannot be undone.'**
  String get profileDeleteWarning;

  /// No description provided for @profileConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Permanently Delete'**
  String get profileConfirmDelete;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Scores will sync when reconnected.'**
  String get offlineBanner;

  /// No description provided for @errorTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Request timed out (10s)'**
  String get errorTimedOut;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Please check your internet connection.'**
  String get errorNetwork;

  /// No description provided for @emptyStateNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get emptyStateNoMatches;

  /// No description provided for @emptyStateNoTournaments.
  ///
  /// In en, this message translates to:
  /// **'No tournaments found'**
  String get emptyStateNoTournaments;

  /// No description provided for @emptyStateNoTeams.
  ///
  /// In en, this message translates to:
  /// **'No teams found'**
  String get emptyStateNoTeams;

  /// No description provided for @emptyStateNoPlayers.
  ///
  /// In en, this message translates to:
  /// **'No players added yet'**
  String get emptyStateNoPlayers;

  /// No description provided for @groundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Grounds'**
  String get groundsTitle;

  /// No description provided for @groundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find and book local cricket grounds'**
  String get groundsSubtitle;

  /// No description provided for @groundsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by ground name, city...'**
  String get groundsSearchHint;

  /// No description provided for @groundsFilterCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get groundsFilterCity;

  /// No description provided for @groundsFilterFacility.
  ///
  /// In en, this message translates to:
  /// **'Facility'**
  String get groundsFilterFacility;

  /// No description provided for @groundsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get groundsFilterAll;

  /// No description provided for @groundsVerifiedBadge.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get groundsVerifiedBadge;

  /// No description provided for @groundsNewBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get groundsNewBadge;

  /// No description provided for @groundsPerHour.
  ///
  /// In en, this message translates to:
  /// **'₹{price}/hr'**
  String groundsPerHour(int price);

  /// No description provided for @groundsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No grounds found matching your filters'**
  String get groundsEmpty;

  /// No description provided for @groundsBookSlot.
  ///
  /// In en, this message translates to:
  /// **'Book Slot'**
  String get groundsBookSlot;

  /// No description provided for @groundsOwnerDashboard.
  ///
  /// In en, this message translates to:
  /// **'Owner Dashboard'**
  String get groundsOwnerDashboard;

  /// No description provided for @groundsBecomeOwner.
  ///
  /// In en, this message translates to:
  /// **'List your Ground'**
  String get groundsBecomeOwner;

  /// No description provided for @groundsAdminReview.
  ///
  /// In en, this message translates to:
  /// **'Admin Review'**
  String get groundsAdminReview;

  /// No description provided for @bookingUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingUpcoming;

  /// No description provided for @bookingPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get bookingPast;

  /// No description provided for @bookingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingCancelled;

  /// No description provided for @bookingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingConfirmed;

  /// No description provided for @bookingPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get bookingPending;

  /// No description provided for @bookingPayAtVenue.
  ///
  /// In en, this message translates to:
  /// **'Pay at Ground'**
  String get bookingPayAtVenue;

  /// No description provided for @bookingPayOnlineSoon.
  ///
  /// In en, this message translates to:
  /// **'Pay Online (Coming Soon)'**
  String get bookingPayOnlineSoon;

  /// No description provided for @bookingCancelBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel Booking'**
  String get bookingCancelBtn;

  /// No description provided for @bookingCancelPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this booking?'**
  String get bookingCancelPrompt;

  /// No description provided for @bookingDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get bookingDirections;

  /// No description provided for @bookingShare.
  ///
  /// In en, this message translates to:
  /// **'Share Booking'**
  String get bookingShare;

  /// No description provided for @myBookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Bookings'**
  String get myBookingsTitle;

  /// No description provided for @slotPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Date & Slot'**
  String get slotPickerTitle;

  /// No description provided for @slotPickerSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select Date'**
  String get slotPickerSelectDate;

  /// No description provided for @slotPickerAvailableSlots.
  ///
  /// In en, this message translates to:
  /// **'Available Slots'**
  String get slotPickerAvailableSlots;

  /// No description provided for @slotPickerNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No slots available for this date'**
  String get slotPickerNoSlots;

  /// No description provided for @slotPickerSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get slotPickerSlotTaken;

  /// No description provided for @slotPickerContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to Booking'**
  String get slotPickerContinue;

  /// No description provided for @bookingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Booking'**
  String get bookingConfirmTitle;

  /// No description provided for @bookingConfirmGround.
  ///
  /// In en, this message translates to:
  /// **'Ground'**
  String get bookingConfirmGround;

  /// No description provided for @bookingConfirmDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get bookingConfirmDate;

  /// No description provided for @bookingConfirmTime.
  ///
  /// In en, this message translates to:
  /// **'Time Slot'**
  String get bookingConfirmTime;

  /// No description provided for @bookingConfirmDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get bookingConfirmDuration;

  /// No description provided for @bookingConfirmRate.
  ///
  /// In en, this message translates to:
  /// **'Hourly Rate'**
  String get bookingConfirmRate;

  /// No description provided for @bookingConfirmTotal.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get bookingConfirmTotal;

  /// No description provided for @bookingConfirmPaymentMode.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get bookingConfirmPaymentMode;

  /// No description provided for @bookingConfirmPayAtVenueDesc.
  ///
  /// In en, this message translates to:
  /// **'Pay cash or UPI directly at the venue before playing.'**
  String get bookingConfirmPayAtVenueDesc;

  /// No description provided for @bookingConfirmNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Any special instructions or note for the ground owner (optional)'**
  String get bookingConfirmNotesHint;

  /// No description provided for @bookingConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Reserve Slot'**
  String get bookingConfirmBtn;

  /// No description provided for @bookingSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Slot reserved successfully!'**
  String get bookingSuccessMessage;

  /// No description provided for @bookingDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking Details'**
  String get bookingDetailTitle;

  /// No description provided for @bookingIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Booking ID'**
  String get bookingIdLabel;

  /// No description provided for @bookingStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get bookingStatusLabel;

  /// No description provided for @bookingOwnerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get bookingOwnerLabel;

  /// No description provided for @bookingContactOwner.
  ///
  /// In en, this message translates to:
  /// **'Contact Owner'**
  String get bookingContactOwner;

  /// No description provided for @bookingCancelSuccess.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled successfully'**
  String get bookingCancelSuccess;

  /// No description provided for @bookingCannotCancel.
  ///
  /// In en, this message translates to:
  /// **'Cannot cancel within 6 hours of match start'**
  String get bookingCannotCancel;

  /// No description provided for @bookingCancellationReason.
  ///
  /// In en, this message translates to:
  /// **'Cancellation Reason'**
  String get bookingCancellationReason;

  /// No description provided for @bookingCancellationReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Why are you cancelling?'**
  String get bookingCancellationReasonHint;

  /// No description provided for @groundApplyTitle.
  ///
  /// In en, this message translates to:
  /// **'List Your Ground'**
  String get groundApplyTitle;

  /// No description provided for @groundApplySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reach thousands of local cricketers and manage bookings easily'**
  String get groundApplySubtitle;

  /// No description provided for @groundApplyOwnerName.
  ///
  /// In en, this message translates to:
  /// **'Your Full Name'**
  String get groundApplyOwnerName;

  /// No description provided for @groundApplyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get groundApplyPhone;

  /// No description provided for @groundApplyGroundName.
  ///
  /// In en, this message translates to:
  /// **'Ground Name'**
  String get groundApplyGroundName;

  /// No description provided for @groundApplyCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get groundApplyCity;

  /// No description provided for @groundApplyAddress.
  ///
  /// In en, this message translates to:
  /// **'Full Address'**
  String get groundApplyAddress;

  /// No description provided for @groundApplyDesc.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get groundApplyDesc;

  /// No description provided for @groundApplyPrice.
  ///
  /// In en, this message translates to:
  /// **'Price per Hour (₹)'**
  String get groundApplyPrice;

  /// No description provided for @groundApplyPitchType.
  ///
  /// In en, this message translates to:
  /// **'Pitch Type'**
  String get groundApplyPitchType;

  /// No description provided for @groundApplyFacilities.
  ///
  /// In en, this message translates to:
  /// **'Facilities Available'**
  String get groundApplyFacilities;

  /// No description provided for @groundApplyTerms.
  ///
  /// In en, this message translates to:
  /// **'I confirm I own or am authorised to rent out this ground and the information is true.'**
  String get groundApplyTerms;

  /// No description provided for @groundApplySubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Ground Application'**
  String get groundApplySubmit;

  /// No description provided for @groundApplyPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Application Submitted'**
  String get groundApplyPendingTitle;

  /// No description provided for @groundApplyPendingDesc.
  ///
  /// In en, this message translates to:
  /// **'Your application is under review. Our team will verify details and reach out within 24-48 hours.'**
  String get groundApplyPendingDesc;

  /// No description provided for @groundApplyApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Application Approved!'**
  String get groundApplyApprovedTitle;

  /// No description provided for @groundApplyApprovedDesc.
  ///
  /// In en, this message translates to:
  /// **'Congratulations! Your ground is listed. Go to Owner Dashboard to manage slots.'**
  String get groundApplyApprovedDesc;

  /// No description provided for @groundApplyRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Application Needs Revision'**
  String get groundApplyRejectedTitle;

  /// No description provided for @ownerDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Owner Dashboard'**
  String get ownerDashboardTitle;

  /// No description provided for @ownerStatsTotalBookings.
  ///
  /// In en, this message translates to:
  /// **'Total Bookings'**
  String get ownerStatsTotalBookings;

  /// No description provided for @ownerStatsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get ownerStatsCompleted;

  /// No description provided for @ownerStatsEarnings.
  ///
  /// In en, this message translates to:
  /// **'Estimated Earnings'**
  String get ownerStatsEarnings;

  /// No description provided for @ownerTabRequests.
  ///
  /// In en, this message translates to:
  /// **'Booking Requests'**
  String get ownerTabRequests;

  /// No description provided for @ownerTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Schedule'**
  String get ownerTabToday;

  /// No description provided for @ownerTabMyGrounds.
  ///
  /// In en, this message translates to:
  /// **'My Grounds'**
  String get ownerTabMyGrounds;

  /// No description provided for @ownerAcceptBooking.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get ownerAcceptBooking;

  /// No description provided for @ownerRejectBooking.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get ownerRejectBooking;

  /// No description provided for @ownerMarkCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark Completed'**
  String get ownerMarkCompleted;

  /// No description provided for @ownerMarkNoShow.
  ///
  /// In en, this message translates to:
  /// **'No Show'**
  String get ownerMarkNoShow;

  /// No description provided for @ownerManageAvailability.
  ///
  /// In en, this message translates to:
  /// **'Manage Availability'**
  String get ownerManageAvailability;

  /// No description provided for @ownerEditGround.
  ///
  /// In en, this message translates to:
  /// **'Edit Ground'**
  String get ownerEditGround;

  /// No description provided for @ownerBlockedDates.
  ///
  /// In en, this message translates to:
  /// **'Blocked Dates'**
  String get ownerBlockedDates;

  /// No description provided for @ownerBlockDate.
  ///
  /// In en, this message translates to:
  /// **'Block a Date'**
  String get ownerBlockDate;

  /// No description provided for @ownerUnblockDate.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get ownerUnblockDate;

  /// No description provided for @ownerOpeningHour.
  ///
  /// In en, this message translates to:
  /// **'Opening Hour (0-23)'**
  String get ownerOpeningHour;

  /// No description provided for @ownerClosingHour.
  ///
  /// In en, this message translates to:
  /// **'Closing Hour (0-23)'**
  String get ownerClosingHour;

  /// No description provided for @ownerSaveAvailability.
  ///
  /// In en, this message translates to:
  /// **'Save Availability'**
  String get ownerSaveAvailability;

  /// No description provided for @ownerSavedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get ownerSavedSuccess;

  /// No description provided for @adminReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Ground Verification & Audits'**
  String get adminReviewTitle;

  /// No description provided for @adminPendingApplications.
  ///
  /// In en, this message translates to:
  /// **'Pending Applications'**
  String get adminPendingApplications;

  /// No description provided for @adminApproveAsNew.
  ///
  /// In en, this message translates to:
  /// **'Approve (New)'**
  String get adminApproveAsNew;

  /// No description provided for @adminMarkVerified.
  ///
  /// In en, this message translates to:
  /// **'Mark Verified'**
  String get adminMarkVerified;

  /// No description provided for @adminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminReject;

  /// No description provided for @adminSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend Ground'**
  String get adminSuspend;

  /// No description provided for @adminChecklistPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone verification call completed'**
  String get adminChecklistPhone;

  /// No description provided for @adminChecklistPhoto.
  ///
  /// In en, this message translates to:
  /// **'Ground photos & pitch verified'**
  String get adminChecklistPhoto;

  /// No description provided for @adminChecklistLocation.
  ///
  /// In en, this message translates to:
  /// **'Location coordinates validated'**
  String get adminChecklistLocation;

  /// No description provided for @adminChecklistProof.
  ///
  /// In en, this message translates to:
  /// **'Ownership / rental authorization proof seen'**
  String get adminChecklistProof;

  /// No description provided for @adminAuditLogged.
  ///
  /// In en, this message translates to:
  /// **'Admin action logged in audit trail'**
  String get adminAuditLogged;

  /// No description provided for @matchPickGroundFromBookings.
  ///
  /// In en, this message translates to:
  /// **'Pick from confirmed bookings'**
  String get matchPickGroundFromBookings;

  /// No description provided for @matchNoConfirmedBookings.
  ///
  /// In en, this message translates to:
  /// **'No upcoming confirmed bookings found'**
  String get matchNoConfirmedBookings;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @accountDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted'**
  String get accountDeletedSuccess;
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
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
