// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'CricScore';

  @override
  String get navHome => 'Home';

  @override
  String get navMatches => 'Matches';

  @override
  String get navTournaments => 'Tournaments';

  @override
  String get navTeams => 'Teams';

  @override
  String get navGrounds => 'Grounds';

  @override
  String get navProfile => 'Profile';

  @override
  String get btnCancel => 'Cancel';

  @override
  String get btnSave => 'Save';

  @override
  String get btnDelete => 'Delete';

  @override
  String get btnRetry => 'Retry';

  @override
  String get btnEdit => 'Edit';

  @override
  String get btnShare => 'Share';

  @override
  String get btnCopy => 'Copy';

  @override
  String get btnDone => 'Done';

  @override
  String get btnClose => 'Close';

  @override
  String get btnConfirm => 'Confirm';

  @override
  String get btnBack => 'Back';

  @override
  String get btnNext => 'Next';

  @override
  String get btnContinue => 'Continue';

  @override
  String get btnSubmit => 'Submit';

  @override
  String get btnSearch => 'Search';

  @override
  String get btnFilter => 'Filter';

  @override
  String get btnStart => 'Start';

  @override
  String get btnStartMatch => 'Start Match';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authSignUp => 'Sign Up';

  @override
  String get authSignOut => 'Sign Out';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm Password';

  @override
  String get authForgotPassword => 'Forgot Password?';

  @override
  String get authSendResetLink => 'Send Reset Link';

  @override
  String get authVerifyEmailTitle => 'Verify your email';

  @override
  String get authVerifyEmailPrompt => 'We have sent a verification email to:';

  @override
  String get authVerifiedButton => 'I\'ve verified';

  @override
  String get authResendEmail => 'Resend email';

  @override
  String authResendCooldown(int seconds) {
    return 'Resend available in ${seconds}s';
  }

  @override
  String get authSignOutDifferentEmail => 'Use a different email / Sign out';

  @override
  String get cricketWide => 'Wide';

  @override
  String get cricketNoBall => 'No Ball';

  @override
  String get cricketBye => 'Bye';

  @override
  String get cricketLegBye => 'Leg Bye';

  @override
  String get cricketFreeHit => 'FREE HIT';

  @override
  String get cricketFreeHitDesc => 'FREE HIT — only run out is possible';

  @override
  String get cricketWicket => 'Wicket';

  @override
  String get cricketOver => 'Over';

  @override
  String get cricketMaiden => 'Maiden';

  @override
  String get cricketExtras => 'Extras';

  @override
  String get cricketTarget => 'Target';

  @override
  String get cricketCrr => 'CRR';

  @override
  String get cricketRrr => 'RRR';

  @override
  String get cricketToss => 'Toss';

  @override
  String get cricketElectedToBat => 'elected to bat';

  @override
  String get cricketElectedToBowl => 'elected to bowl';

  @override
  String get cricketBowled => 'Bowled';

  @override
  String get cricketCaught => 'Caught';

  @override
  String get cricketLbw => 'LBW';

  @override
  String get cricketRunOut => 'Run Out';

  @override
  String get cricketStumped => 'Stumped';

  @override
  String get cricketHitWicket => 'Hit Wicket';

  @override
  String get cricketRetiredHurt => 'Retired Hurt';

  @override
  String get cricketStriker => 'Striker';

  @override
  String get cricketNonStriker => 'Non-Striker';

  @override
  String get cricketCurrentBowler => 'Bowler';

  @override
  String get cricketInningsBreak => 'Innings Break';

  @override
  String get cricketMatchTied => 'Match Tied';

  @override
  String get cricketNoResult => 'No Result';

  @override
  String get cricketWalkover => 'Walkover';

  @override
  String get cricketSuperOver => 'Super Over';

  @override
  String runsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs',
      one: '1 run',
      zero: '0 runs',
    );
    return '$_temp0';
  }

  @override
  String wicketsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wickets',
      one: '1 wicket',
      zero: '0 wickets',
    );
    return '$_temp0';
  }

  @override
  String oversCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overs',
      one: '1 over',
      zero: '0 overs',
    );
    return '$_temp0';
  }

  @override
  String ballsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count balls',
      one: '1 ball',
      zero: '0 balls',
    );
    return '$_temp0';
  }

  @override
  String resultWonByRuns(String team, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs',
      one: '1 run',
    );
    return '$team won by $_temp0';
  }

  @override
  String resultWonByWickets(String team, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wickets',
      one: '1 wicket',
    );
    return '$team won by $_temp0';
  }

  @override
  String get scoringUndoBall => 'Undo last ball';

  @override
  String get scoringEndInnings => 'End Innings';

  @override
  String get scoringEndMatch => 'End Match';

  @override
  String get scoringChangeScorer => 'Transfer Scorer';

  @override
  String get scoringSelectBowler => 'Select Next Bowler';

  @override
  String get scoringSelectDismissal => 'Select Dismissal Type';

  @override
  String get scoringFielder => 'Fielder';

  @override
  String get liveLive => 'LIVE';

  @override
  String get liveUpdatedJustNow => 'Updated just now';

  @override
  String liveUpdatedSecondsAgo(int seconds) {
    return 'Updated ${seconds}s ago';
  }

  @override
  String get liveScorecard => 'Scorecard';

  @override
  String get liveCommentary => 'Commentary';

  @override
  String get liveSummary => 'Summary';

  @override
  String get liveInfo => 'Info';

  @override
  String get liveFollow => 'Follow match';

  @override
  String get liveFollowing => 'Following';

  @override
  String get tournamentsTitle => 'Tournaments';

  @override
  String get tournamentsNew => 'New Tournament';

  @override
  String get tournamentsTable => 'Points Table';

  @override
  String get tournamentsFixtures => 'Fixtures';

  @override
  String get tournamentsBracket => 'Bracket';

  @override
  String get tournamentsTeams => 'Teams';

  @override
  String get tournamentsStats => 'Stats';

  @override
  String get tournamentsOrangeCap => 'Orange Cap (Most Runs)';

  @override
  String get tournamentsPurpleCap => 'Purple Cap (Most Wickets)';

  @override
  String get tournamentsNrr => 'NRR';

  @override
  String get tournamentsPts => 'Pts';

  @override
  String get tournamentsPlayed => 'P';

  @override
  String get tournamentsWon => 'W';

  @override
  String get tournamentsLost => 'L';

  @override
  String get tournamentsTied => 'T';

  @override
  String get tournamentsNoResult => 'NR';

  @override
  String get teamsTitle => 'Teams';

  @override
  String get teamsCreate => 'Create Team';

  @override
  String get teamsJoin => 'Join Team';

  @override
  String get teamsMyTeams => 'My Teams';

  @override
  String get teamsAllTeams => 'All Teams';

  @override
  String get teamsRoster => 'Roster';

  @override
  String get teamsAddPlayer => 'Add Player';

  @override
  String get teamsInviteCode => 'Invite Code';

  @override
  String get teamsEnterCode => 'Enter 6-character code';

  @override
  String get teamsScanQr => 'Scan QR Code';

  @override
  String get teamsGrantCameraPermission => 'Grant Camera Permission';

  @override
  String get teamsOpenAppSettings => 'Open App Settings';

  @override
  String get teamsEnterCodeInstead => 'Enter Code Instead';

  @override
  String get teamsRetryCamera => 'Retry Camera';

  @override
  String get teamsNoQrFound => 'No QR code found in the selected image';

  @override
  String get teamsInvalidQr =>
      'Invalid QR code: not a CricScore team link or code';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePlayerId => 'Player ID';

  @override
  String get profileMyPlayerId => 'MY UNIQUE PLAYER ID';

  @override
  String get profileEdit => 'Edit Cricketer Profile';

  @override
  String get profileTheme => 'Theme';

  @override
  String get profileThemeLight => 'Light';

  @override
  String get profileThemeDark => 'Dark';

  @override
  String get profileThemeSystem => 'System default';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String get profileLanguageHindi => 'हिंदी (Hindi)';

  @override
  String get profileLanguageSystem => 'System default';

  @override
  String get profileHelpRules => 'Help & Cricket Rules';

  @override
  String get profilePrivacyPolicy => 'Privacy Policy';

  @override
  String get profileTerms => 'Terms of Service';

  @override
  String get profileAbout => 'About CricScore';

  @override
  String get profileContactSupport => 'Contact Support';

  @override
  String get profileRateApp => 'Rate CricScore';

  @override
  String get profileLicenses => 'Open Source Licenses';

  @override
  String get profileShareUsageData => 'Share anonymous usage data';

  @override
  String get profileShareUsageSubtitle =>
      'Helps improve stability and scoring features';

  @override
  String get profileDeleteAccount => 'Delete Account';

  @override
  String get profileDeleteWarning =>
      'This will permanently delete your cricketer profile, player code, memberships, and cannot be undone.';

  @override
  String get profileConfirmDelete => 'Permanently Delete';

  @override
  String get offlineBanner =>
      'You are offline. Scores will sync when reconnected.';

  @override
  String get errorTimedOut => 'Request timed out (10s)';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork =>
      'Network error. Please check your internet connection.';

  @override
  String get emptyStateNoMatches => 'No matches found';

  @override
  String get emptyStateNoTournaments => 'No tournaments found';

  @override
  String get emptyStateNoTeams => 'No teams found';

  @override
  String get emptyStateNoPlayers => 'No players added yet';

  @override
  String get groundsTitle => 'Grounds';

  @override
  String get groundsSubtitle => 'Find and book local cricket grounds';

  @override
  String get groundsSearchHint => 'Search by ground name, city...';

  @override
  String get groundsFilterCity => 'City';

  @override
  String get groundsFilterFacility => 'Facility';

  @override
  String get groundsFilterAll => 'All';

  @override
  String get groundsVerifiedBadge => 'Verified';

  @override
  String get groundsNewBadge => 'New';

  @override
  String groundsPerHour(int price) {
    return '₹$price/hr';
  }

  @override
  String get groundsEmpty => 'No grounds found matching your filters';

  @override
  String get groundsBookSlot => 'Book Slot';

  @override
  String get groundsOwnerDashboard => 'Owner Dashboard';

  @override
  String get groundsBecomeOwner => 'List your Ground';

  @override
  String get groundsAdminReview => 'Admin Review';

  @override
  String get bookingUpcoming => 'Upcoming';

  @override
  String get bookingPast => 'Past';

  @override
  String get bookingCancelled => 'Cancelled';

  @override
  String get bookingConfirmed => 'Confirmed';

  @override
  String get bookingPending => 'Pending';

  @override
  String get bookingPayAtVenue => 'Pay at Ground';

  @override
  String get bookingPayOnlineSoon => 'Pay Online (Coming Soon)';

  @override
  String get bookingCancelBtn => 'Cancel Booking';

  @override
  String get bookingCancelPrompt =>
      'Are you sure you want to cancel this booking?';

  @override
  String get bookingDirections => 'Get Directions';

  @override
  String get bookingShare => 'Share Booking';

  @override
  String get myBookingsTitle => 'My Bookings';

  @override
  String get slotPickerTitle => 'Select Date & Slot';

  @override
  String get slotPickerSelectDate => 'Select Date';

  @override
  String get slotPickerAvailableSlots => 'Available Slots';

  @override
  String get slotPickerNoSlots => 'No slots available for this date';

  @override
  String get slotPickerSlotTaken => 'Booked';

  @override
  String get slotPickerContinue => 'Continue to Booking';

  @override
  String get bookingConfirmTitle => 'Confirm Booking';

  @override
  String get bookingConfirmGround => 'Ground';

  @override
  String get bookingConfirmDate => 'Date';

  @override
  String get bookingConfirmTime => 'Time Slot';

  @override
  String get bookingConfirmDuration => 'Duration';

  @override
  String get bookingConfirmRate => 'Hourly Rate';

  @override
  String get bookingConfirmTotal => 'Total Amount';

  @override
  String get bookingConfirmPaymentMode => 'Payment Method';

  @override
  String get bookingConfirmPayAtVenueDesc =>
      'Pay cash or UPI directly at the venue before playing.';

  @override
  String get bookingConfirmNotesHint =>
      'Any special instructions or note for the ground owner (optional)';

  @override
  String get bookingConfirmBtn => 'Confirm & Reserve Slot';

  @override
  String get bookingSuccessMessage => 'Slot reserved successfully!';

  @override
  String get bookingDetailTitle => 'Booking Details';

  @override
  String get bookingIdLabel => 'Booking ID';

  @override
  String get bookingStatusLabel => 'Status';

  @override
  String get bookingOwnerLabel => 'Owner';

  @override
  String get bookingContactOwner => 'Contact Owner';

  @override
  String get bookingCancelSuccess => 'Booking cancelled successfully';

  @override
  String get bookingCannotCancel =>
      'Cannot cancel within 6 hours of match start';

  @override
  String get bookingCancellationReason => 'Cancellation Reason';

  @override
  String get bookingCancellationReasonHint => 'Why are you cancelling?';

  @override
  String get groundApplyTitle => 'List Your Ground';

  @override
  String get groundApplySubtitle =>
      'Reach thousands of local cricketers and manage bookings easily';

  @override
  String get groundApplyOwnerName => 'Your Full Name';

  @override
  String get groundApplyPhone => 'Phone Number';

  @override
  String get groundApplyGroundName => 'Ground Name';

  @override
  String get groundApplyCity => 'City';

  @override
  String get groundApplyAddress => 'Full Address';

  @override
  String get groundApplyDesc => 'Description';

  @override
  String get groundApplyPrice => 'Price per Hour (₹)';

  @override
  String get groundApplyPitchType => 'Pitch Type';

  @override
  String get groundApplyFacilities => 'Facilities Available';

  @override
  String get groundApplyTerms =>
      'I confirm I own or am authorised to rent out this ground and the information is true.';

  @override
  String get groundApplySubmit => 'Submit Ground Application';

  @override
  String get groundApplyPendingTitle => 'Application Submitted';

  @override
  String get groundApplyPendingDesc =>
      'Your application is under review. Our team will verify details and reach out within 24-48 hours.';

  @override
  String get groundApplyApprovedTitle => 'Application Approved!';

  @override
  String get groundApplyApprovedDesc =>
      'Congratulations! Your ground is listed. Go to Owner Dashboard to manage slots.';

  @override
  String get groundApplyRejectedTitle => 'Application Needs Revision';

  @override
  String get ownerDashboardTitle => 'Owner Dashboard';

  @override
  String get ownerStatsTotalBookings => 'Total Bookings';

  @override
  String get ownerStatsCompleted => 'Completed';

  @override
  String get ownerStatsEarnings => 'Estimated Earnings';

  @override
  String get ownerTabRequests => 'Booking Requests';

  @override
  String get ownerTabToday => 'Today\'s Schedule';

  @override
  String get ownerTabMyGrounds => 'My Grounds';

  @override
  String get ownerAcceptBooking => 'Accept';

  @override
  String get ownerRejectBooking => 'Reject';

  @override
  String get ownerMarkCompleted => 'Mark Completed';

  @override
  String get ownerMarkNoShow => 'No Show';

  @override
  String get ownerManageAvailability => 'Manage Availability';

  @override
  String get ownerEditGround => 'Edit Ground';

  @override
  String get ownerBlockedDates => 'Blocked Dates';

  @override
  String get ownerBlockDate => 'Block a Date';

  @override
  String get ownerUnblockDate => 'Unblock';

  @override
  String get ownerOpeningHour => 'Opening Hour (0-23)';

  @override
  String get ownerClosingHour => 'Closing Hour (0-23)';

  @override
  String get ownerSaveAvailability => 'Save Availability';

  @override
  String get ownerSavedSuccess => 'Settings saved successfully';

  @override
  String get adminReviewTitle => 'Ground Verification & Audits';

  @override
  String get adminPendingApplications => 'Pending Applications';

  @override
  String get adminApproveAsNew => 'Approve (New)';

  @override
  String get adminMarkVerified => 'Mark Verified';

  @override
  String get adminReject => 'Reject';

  @override
  String get adminSuspend => 'Suspend Ground';

  @override
  String get adminChecklistPhone => 'Phone verification call completed';

  @override
  String get adminChecklistPhoto => 'Ground photos & pitch verified';

  @override
  String get adminChecklistLocation => 'Location coordinates validated';

  @override
  String get adminChecklistProof =>
      'Ownership / rental authorization proof seen';

  @override
  String get adminAuditLogged => 'Admin action logged in audit trail';

  @override
  String get matchPickGroundFromBookings => 'Pick from confirmed bookings';

  @override
  String get matchNoConfirmedBookings => 'No upcoming confirmed bookings found';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get accountDeletedSuccess => 'Your account was deleted';
}
