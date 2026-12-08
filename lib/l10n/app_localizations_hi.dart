// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'क्रिकस्कोर';

  @override
  String get navHome => 'होम';

  @override
  String get navMatches => 'मैच';

  @override
  String get navTournaments => 'टूर्नामेंट';

  @override
  String get navTeams => 'टीमें';

  @override
  String get navGrounds => 'मैदान';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get btnCancel => 'रद्द करें';

  @override
  String get btnSave => 'सहेजें';

  @override
  String get btnDelete => 'हटाएं';

  @override
  String get btnRetry => 'पुनः प्रयास करें';

  @override
  String get btnEdit => 'संपादित करें';

  @override
  String get btnShare => 'शेयर करें';

  @override
  String get btnCopy => 'कॉपी करें';

  @override
  String get btnDone => 'पूर्ण';

  @override
  String get btnClose => 'बंद करें';

  @override
  String get btnConfirm => 'पुष्टि करें';

  @override
  String get btnBack => 'पीछे';

  @override
  String get btnNext => 'आगे';

  @override
  String get btnContinue => 'जारी रखें';

  @override
  String get btnSubmit => 'जमा करें';

  @override
  String get btnSearch => 'खोजें';

  @override
  String get btnFilter => 'फ़िल्टर';

  @override
  String get btnStart => 'शुरू करें';

  @override
  String get btnStartMatch => 'मैच शुरू करें';

  @override
  String get authSignIn => 'साइन इन';

  @override
  String get authSignUp => 'साइन अप';

  @override
  String get authSignOut => 'साइन आउट';

  @override
  String get authContinueWithGoogle => 'गूगल के साथ जारी रखें';

  @override
  String get authEmail => 'ईमेल';

  @override
  String get authPassword => 'पासवर्ड';

  @override
  String get authConfirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get authForgotPassword => 'पासवर्ड भूल गए?';

  @override
  String get authSendResetLink => 'रीसेट लिंक भेजें';

  @override
  String get authVerifyEmailTitle => 'अपना ईमेल सत्यापित करें';

  @override
  String get authVerifyEmailPrompt => 'हमने एक सत्यापन ईमेल भेजा है:';

  @override
  String get authVerifiedButton => 'मैंने सत्यापित कर लिया';

  @override
  String get authResendEmail => 'ईमेल पुनः भेजें';

  @override
  String authResendCooldown(int seconds) {
    return '$seconds सेकंड में पुनः भेज सकते हैं';
  }

  @override
  String get authSignOutDifferentEmail => 'दूसरे ईमेल का उपयोग करें / साइन आउट';

  @override
  String get cricketWide => 'वाइड';

  @override
  String get cricketNoBall => 'नो बॉल';

  @override
  String get cricketBye => 'बाई';

  @override
  String get cricketLegBye => 'लेग बाई';

  @override
  String get cricketFreeHit => 'फ्री हिट';

  @override
  String get cricketFreeHitDesc => 'फ्री हिट — केवल रन आउट संभव है';

  @override
  String get cricketWicket => 'विकेट';

  @override
  String get cricketOver => 'ओवर';

  @override
  String get cricketMaiden => 'मेडन';

  @override
  String get cricketExtras => 'अतिरिक्त';

  @override
  String get cricketTarget => 'लक्ष्य';

  @override
  String get cricketCrr => 'सीआरआर';

  @override
  String get cricketRrr => 'आरआरआर';

  @override
  String get cricketToss => 'टॉस';

  @override
  String get cricketElectedToBat => 'ने पहले बल्लेबाजी चुनी';

  @override
  String get cricketElectedToBowl => 'ने पहले गेंदबाजी चुनी';

  @override
  String get cricketBowled => 'बोल्ड';

  @override
  String get cricketCaught => 'कैच आउट';

  @override
  String get cricketLbw => 'एलपीडब्ल्यू';

  @override
  String get cricketRunOut => 'रन आउट';

  @override
  String get cricketStumped => 'स्टंप आउट';

  @override
  String get cricketHitWicket => 'हिट विकेट';

  @override
  String get cricketRetiredHurt => 'रिटायर्ड हर्ट';

  @override
  String get cricketStriker => 'स्ट्राइकर';

  @override
  String get cricketNonStriker => 'नॉन-स्ट्राइकर';

  @override
  String get cricketCurrentBowler => 'गेंदबाज';

  @override
  String get cricketInningsBreak => 'पारी विराम';

  @override
  String get cricketMatchTied => 'मैच टाई रहा';

  @override
  String get cricketNoResult => 'कोई परिणाम नहीं';

  @override
  String get cricketWalkover => 'वॉकओवर';

  @override
  String get cricketSuperOver => 'सुपर ओवर';

  @override
  String runsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count रन',
      one: '1 रन',
      zero: '0 रन',
    );
    return '$_temp0';
  }

  @override
  String wicketsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count विकेट',
      one: '1 विकेट',
      zero: '0 विकेट',
    );
    return '$_temp0';
  }

  @override
  String oversCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ओवर',
      one: '1 ओवर',
      zero: '0 ओवर',
    );
    return '$_temp0';
  }

  @override
  String ballsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गेंद',
      one: '1 गेंद',
      zero: '0 गेंद',
    );
    return '$_temp0';
  }

  @override
  String resultWonByRuns(String team, int count) {
    return '$team ने $count रन से जीता';
  }

  @override
  String resultWonByWickets(String team, int count) {
    return '$team ने $count विकेट से जीता';
  }

  @override
  String get scoringUndoBall => 'पिछली गेंद पूर्ववत करें';

  @override
  String get scoringEndInnings => 'पारी समाप्त करें';

  @override
  String get scoringEndMatch => 'मैच समाप्त करें';

  @override
  String get scoringChangeScorer => 'स्कोरर बदलें';

  @override
  String get scoringSelectBowler => 'अगला गेंदबाज चुनें';

  @override
  String get scoringSelectDismissal => 'आउट का प्रकार चुनें';

  @override
  String get scoringFielder => 'फील्डिंग खिलाड़ी';

  @override
  String get liveLive => 'लाइव';

  @override
  String get liveUpdatedJustNow => 'अभी अपडेट हुआ';

  @override
  String liveUpdatedSecondsAgo(int seconds) {
    return '$seconds सेकंड पहले अपडेट हुआ';
  }

  @override
  String get liveScorecard => 'स्कोरकार्ड';

  @override
  String get liveCommentary => 'कमेंट्री';

  @override
  String get liveSummary => 'सारांश';

  @override
  String get liveInfo => 'जानकारी';

  @override
  String get liveFollow => 'मैच फॉलो करें';

  @override
  String get liveFollowing => 'फॉलो किया जा रहा है';

  @override
  String get tournamentsTitle => 'टूर्नामेंट';

  @override
  String get tournamentsNew => 'नया टूर्नामेंट';

  @override
  String get tournamentsTable => 'अंक तालिका';

  @override
  String get tournamentsFixtures => 'मैच सूची';

  @override
  String get tournamentsBracket => 'नॉकआउट ब्रैकेट';

  @override
  String get tournamentsTeams => 'टीमें';

  @override
  String get tournamentsStats => 'आंकड़े';

  @override
  String get tournamentsOrangeCap => 'ऑरेंज कैप (सर्वाधिक रन)';

  @override
  String get tournamentsPurpleCap => 'पर्पल कैप (सर्वाधिक विकेट)';

  @override
  String get tournamentsNrr => 'एनआरआर';

  @override
  String get tournamentsPts => 'अंक';

  @override
  String get tournamentsPlayed => 'मैच';

  @override
  String get tournamentsWon => 'जीत';

  @override
  String get tournamentsLost => 'हार';

  @override
  String get tournamentsTied => 'टाई';

  @override
  String get tournamentsNoResult => 'बेपरिणाम';

  @override
  String get teamsTitle => 'टीमें';

  @override
  String get teamsCreate => 'टीम बनाएं';

  @override
  String get teamsJoin => 'टीम से जुड़ें';

  @override
  String get teamsMyTeams => 'मेरी टीमें';

  @override
  String get teamsAllTeams => 'सभी टीमें';

  @override
  String get teamsRoster => 'खिलाड़ी सूची';

  @override
  String get teamsAddPlayer => 'खिलाड़ी जोड़ें';

  @override
  String get teamsInviteCode => 'आमंत्रण कोड';

  @override
  String get teamsEnterCode => '6 अक्षरों का कोड दर्ज करें';

  @override
  String get teamsScanQr => 'क्यूआर कोड स्कैन करें';

  @override
  String get teamsGrantCameraPermission => 'कैमरा अनुमति दें';

  @override
  String get teamsOpenAppSettings => 'ऐप सेटिंग्स खोलें';

  @override
  String get teamsEnterCodeInstead => 'इसके बजाय कोड दर्ज करें';

  @override
  String get teamsRetryCamera => 'कैमरा पुनः प्रयास करें';

  @override
  String get teamsNoQrFound => 'चयनित छवि में कोई क्यूआर कोड नहीं मिला';

  @override
  String get teamsInvalidQr =>
      'अमान्य क्यूआर कोड: यह क्रिकस्कोर टीम लिंक नहीं है';

  @override
  String get profileTitle => 'प्रोफ़ाइल';

  @override
  String get profilePlayerId => 'खिलाड़ी आईडी';

  @override
  String get profileMyPlayerId => 'मेरी अद्वितीय खिलाड़ी आईडी';

  @override
  String get profileEdit => 'क्रिकेटर प्रोफ़ाइल संपादित करें';

  @override
  String get profileTheme => 'थीम';

  @override
  String get profileThemeLight => 'लाइट';

  @override
  String get profileThemeDark => 'डार्क';

  @override
  String get profileThemeSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get profileLanguage => 'भाषा (Language)';

  @override
  String get profileLanguageEnglish => 'English (अंग्रेज़ी)';

  @override
  String get profileLanguageHindi => 'हिंदी (Hindi)';

  @override
  String get profileLanguageSystem => 'सिस्टम डिफ़ॉल्ट (System default)';

  @override
  String get profileHelpRules => 'मदद और क्रिकेट नियम';

  @override
  String get profilePrivacyPolicy => 'गोपनीयता नीति (Privacy Policy)';

  @override
  String get profileTerms => 'सेवा की शर्तें (Terms of Service)';

  @override
  String get profileAbout => 'क्रिकस्कोर के बारे में';

  @override
  String get profileContactSupport => 'सहायता एवं संपर्क';

  @override
  String get profileRateApp => 'ऐप को रेट करें';

  @override
  String get profileLicenses => 'ओपन सोर्स लाइसेंस';

  @override
  String get profileShareUsageData => 'अनाम उपयोग डेटा साझा करें';

  @override
  String get profileShareUsageSubtitle =>
      'ऐप की स्थिरता और स्कोरिंग सुधारने में मदद करता है';

  @override
  String get profileDeleteAccount => 'खाता हटाएं (Delete Account)';

  @override
  String get profileDeleteWarning =>
      'यह आपकी क्रिकेटर प्रोफ़ाइल, खिलाड़ी कोड और सभी सदस्यताएं स्थायी रूप से हटा देगा। इसे वापस नहीं लाया जा सकता।';

  @override
  String get profileConfirmDelete => 'स्थायी रूप से हटाएं';

  @override
  String get offlineBanner =>
      'आप ऑफ़लाइन हैं। पुनः कनेक्ट होने पर स्कोर सिंक हो जाएंगे।';

  @override
  String get errorTimedOut => 'समय समाप्त हो गया (10 सेकंड)';

  @override
  String get errorGeneric => 'कुछ गलत हो गया। कृपया पुन: प्रयास करें।';

  @override
  String get errorNetwork =>
      'नेटवर्क त्रुटि। कृपया अपना इंटरनेट कनेक्शन जांचें।';

  @override
  String get emptyStateNoMatches => 'कोई मैच नहीं मिला';

  @override
  String get emptyStateNoTournaments => 'कोई टूर्नामेंट नहीं मिला';

  @override
  String get emptyStateNoTeams => 'कोई टीम नहीं मिली';

  @override
  String get emptyStateNoPlayers => 'अभी तक कोई खिलाड़ी नहीं जोड़ा गया';

  @override
  String get groundsTitle => 'मैदान';

  @override
  String get groundsSubtitle => 'स्थानीय क्रिकेट मैदान खोजें और बुक करें';

  @override
  String get groundsSearchHint => 'मैदान का नाम, शहर से खोजें...';

  @override
  String get groundsFilterCity => 'शहर';

  @override
  String get groundsFilterFacility => 'सुविधा';

  @override
  String get groundsFilterAll => 'सभी';

  @override
  String get groundsVerifiedBadge => 'सत्यापित';

  @override
  String get groundsNewBadge => 'नया';

  @override
  String groundsPerHour(int price) {
    return '₹$price/घंटा';
  }

  @override
  String get groundsEmpty => 'आपके फ़िल्टर से मेल खाता कोई मैदान नहीं मिला';

  @override
  String get groundsBookSlot => 'स्लॉट बुक करें';

  @override
  String get groundsOwnerDashboard => 'मालिक डैशबोर्ड';

  @override
  String get groundsBecomeOwner => 'अपना मैदान जोड़ें';

  @override
  String get groundsAdminReview => 'एडमिन समीक्षा';

  @override
  String get bookingUpcoming => 'आगामी';

  @override
  String get bookingPast => 'पिछला';

  @override
  String get bookingCancelled => 'रद्द';

  @override
  String get bookingConfirmed => 'पुष्ट';

  @override
  String get bookingPending => 'लंबित';

  @override
  String get bookingPayAtVenue => 'मैदान पर भुगतान करें';

  @override
  String get bookingPayOnlineSoon => 'ऑनलाइन भुगतान (जल्द उपलब्ध)';

  @override
  String get bookingCancelBtn => 'बुकिंग रद्द करें';

  @override
  String get bookingCancelPrompt =>
      'क्या आप वाकई यह बुकिंग रद्द करना चाहते हैं?';

  @override
  String get bookingDirections => 'दिशा-निर्देश';

  @override
  String get bookingShare => 'बुकिंग साझा करें';

  @override
  String get myBookingsTitle => 'मेरी बुकिंग्स';

  @override
  String get slotPickerTitle => 'तारीख और स्लॉट चुनें';

  @override
  String get slotPickerSelectDate => 'तारीख चुनें';

  @override
  String get slotPickerAvailableSlots => 'उपलब्ध स्लॉट';

  @override
  String get slotPickerNoSlots => 'इस तारीख के लिए कोई स्लॉट उपलब्ध नहीं है';

  @override
  String get slotPickerSlotTaken => 'बुक किया हुआ';

  @override
  String get slotPickerContinue => 'बुकिंग जारी रखें';

  @override
  String get bookingConfirmTitle => 'बुकिंग की पुष्टि करें';

  @override
  String get bookingConfirmGround => 'मैदान';

  @override
  String get bookingConfirmDate => 'तारीख';

  @override
  String get bookingConfirmTime => 'समय स्लॉट';

  @override
  String get bookingConfirmDuration => 'अवधि';

  @override
  String get bookingConfirmRate => 'प्रति घंटा दर';

  @override
  String get bookingConfirmTotal => 'कुल राशि';

  @override
  String get bookingConfirmPaymentMode => 'भुगतान का प्रकार';

  @override
  String get bookingConfirmPayAtVenueDesc =>
      'खेलने से पहले सीधे मैदान पर नकद या यूपीआई द्वारा भुगतान करें।';

  @override
  String get bookingConfirmNotesHint =>
      'मैदान मालिक के लिए कोई विशेष निर्देश (वैकल्पिक)';

  @override
  String get bookingConfirmBtn => 'पुष्टि करें और स्लॉट सुरक्षित करें';

  @override
  String get bookingSuccessMessage => 'स्लॉट सफलतापूर्वक बुक हो गया!';

  @override
  String get bookingDetailTitle => 'बुकिंग विवरण';

  @override
  String get bookingIdLabel => 'बुकिंग आईडी';

  @override
  String get bookingStatusLabel => 'स्थिति';

  @override
  String get bookingOwnerLabel => 'मालिक';

  @override
  String get bookingContactOwner => 'मालिक से संपर्क करें';

  @override
  String get bookingCancelSuccess => 'बुकिंग सफलतापूर्वक रद्द कर दी गई';

  @override
  String get bookingCannotCancel =>
      'मैच शुरू होने के 6 घंटे के भीतर रद्द नहीं किया जा सकता';

  @override
  String get bookingCancellationReason => 'रद्द करने का कारण';

  @override
  String get bookingCancellationReasonHint => 'आप क्यों रद्द कर रहे हैं?';

  @override
  String get groundApplyTitle => 'अपना मैदान जोड़ें';

  @override
  String get groundApplySubtitle =>
      'हजारों स्थानीय क्रिकेटरों तक पहुंचें और बुकिंग आसानी से प्रबंधित करें';

  @override
  String get groundApplyOwnerName => 'आपका पूरा नाम';

  @override
  String get groundApplyPhone => 'फ़ोन नंबर';

  @override
  String get groundApplyGroundName => 'मैदान का नाम';

  @override
  String get groundApplyCity => 'शहर';

  @override
  String get groundApplyAddress => 'पूरा पता';

  @override
  String get groundApplyDesc => 'विवरण';

  @override
  String get groundApplyPrice => 'प्रति घंटा दर (₹)';

  @override
  String get groundApplyPitchType => 'पिच का प्रकार';

  @override
  String get groundApplyFacilities => 'उपलब्ध सुविधाएं';

  @override
  String get groundApplyTerms =>
      'मैं पुष्टि करता हूं कि मैं इस मैदान का मालिक हूं या इसे किराए पर देने के लिए अधिकृत हूं और दी गई जानकारी सत्य है।';

  @override
  String get groundApplySubmit => 'मैदान आवेदन सबमिट करें';

  @override
  String get groundApplyPendingTitle => 'आवेदन सबमिट हुआ';

  @override
  String get groundApplyPendingDesc =>
      'आपका आवेदन समीक्षाधीन है। हमारी टीम 24-48 घंटों में सत्यापन कर आपसे संपर्क करेगी।';

  @override
  String get groundApplyApprovedTitle => 'आवेदन स्वीकृत!';

  @override
  String get groundApplyApprovedDesc =>
      'बधाई हो! आपका मैदान सूचीबद्ध हो गया है। स्लॉट प्रबंधित करने के लिए मालिक डैशबोर्ड पर जाएं।';

  @override
  String get groundApplyRejectedTitle => 'आवेदन में सुधार आवश्यक';

  @override
  String get ownerDashboardTitle => 'मालिक डैशबोर्ड';

  @override
  String get ownerStatsTotalBookings => 'कुल बुकिंग्स';

  @override
  String get ownerStatsCompleted => 'पूर्ण';

  @override
  String get ownerStatsEarnings => 'अनुमानित कमाई';

  @override
  String get ownerTabRequests => 'बुकिंग अनुरोध';

  @override
  String get ownerTabToday => 'आज का शेड्यूल';

  @override
  String get ownerTabMyGrounds => 'मेरे मैदान';

  @override
  String get ownerAcceptBooking => 'स्वीकार करें';

  @override
  String get ownerRejectBooking => 'अस्वीकार करें';

  @override
  String get ownerMarkCompleted => 'पूर्ण चिह्नित करें';

  @override
  String get ownerMarkNoShow => 'उपस्थित नहीं (No Show)';

  @override
  String get ownerManageAvailability => 'उपलब्धता प्रबंधित करें';

  @override
  String get ownerEditGround => 'मैदान संपादित करें';

  @override
  String get ownerBlockedDates => 'अवरुद्ध तारीखें';

  @override
  String get ownerBlockDate => 'तारीख अवरुद्ध करें';

  @override
  String get ownerUnblockDate => 'अनब्लॉक करें';

  @override
  String get ownerOpeningHour => 'शुरुआती समय (0-23)';

  @override
  String get ownerClosingHour => 'समाप्ति समय (0-23)';

  @override
  String get ownerSaveAvailability => 'उपलब्धता सहेजें';

  @override
  String get ownerSavedSuccess => 'सेटिंग्स सफलतापूर्वक सहेजी गईं';

  @override
  String get adminReviewTitle => 'मैदान सत्यापन और ऑडिट';

  @override
  String get adminPendingApplications => 'लंबित आवेदन';

  @override
  String get adminApproveAsNew => 'स्वीकृत करें (नया)';

  @override
  String get adminMarkVerified => 'सत्यापित चिह्नित करें';

  @override
  String get adminReject => 'अस्वीकार करें';

  @override
  String get adminSuspend => 'मैदान निलंबित करें';

  @override
  String get adminChecklistPhone => 'फ़ोन सत्यापन कॉल पूर्ण';

  @override
  String get adminChecklistPhoto => 'मैदान फ़ोटो और पिच सत्यापित';

  @override
  String get adminChecklistLocation => 'स्थान निर्देशांक मान्य';

  @override
  String get adminChecklistProof =>
      'स्वामित्व / किराया प्राधिकरण प्रमाण देखा गया';

  @override
  String get adminAuditLogged => 'एडमिन कार्रवाई ऑडिट ट्रेल में दर्ज की गई';

  @override
  String get matchPickGroundFromBookings => 'पुष्ट बुकिंग्स में से चुनें';

  @override
  String get matchNoConfirmedBookings => 'कोई आगामी पुष्ट बुकिंग नहीं मिली';

  @override
  String get pressBackAgainToExit => 'बाहर निकलने के लिए फिर से बैक दबाएं';

  @override
  String get accountDeletedSuccess => 'आपका खाता हटा दिया गया है';
}
