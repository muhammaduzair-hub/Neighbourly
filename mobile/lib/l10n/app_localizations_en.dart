// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get toggleTheme => 'Toggle light and dark theme';

  @override
  String get someParticipants => 'Some participants';

  @override
  String get show => 'Show';

  @override
  String get hide => 'Hide';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get photoPickerSoon =>
      'Photo picker opens here. Photos are cropped and compressed.';

  @override
  String get riversidePhoto => 'Photo of the riverside path';

  @override
  String get passwordHint => 'Use 8+ characters with letters and a number.';

  @override
  String get passwordWeak =>
      'Weak. Add length and a mix of letters and numbers.';

  @override
  String get passwordModerate => 'Moderate. Good. Longer is stronger.';

  @override
  String get passwordStrong => 'Strong password.';

  @override
  String get discoveryRadius => 'Discovery radius';

  @override
  String get radiusExplainer =>
      'You see posts, help requests, services and events within this distance of you. Your exact address is never shown.';

  @override
  String get within => 'Within';

  @override
  String km(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return '$kmString km';
  }

  @override
  String get done => 'Done';

  @override
  String radiusChanged(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Showing posts within $kmString km.';
  }

  @override
  String get share => 'Share';

  @override
  String shareWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Share to people within $kmString km';
  }

  @override
  String sharedWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Shared to people within $kmString km.';
  }

  @override
  String get sendInMessage => 'Send in a message';

  @override
  String get sentToChats => 'Sent to your chats.';

  @override
  String get copyLink => 'Copy link';

  @override
  String get linkCopied => 'Link copied.';

  @override
  String muteName(String name) {
    return 'Mute $name';
  }

  @override
  String get muteNote =>
      'You won’t get alerts from them. Messages still arrive in your inbox.';

  @override
  String blockNameQuestion(String name) {
    return 'Block $name?';
  }

  @override
  String get blockNote =>
      'They won’t be able to message you, and you won’t see their posts. You can unblock them in Profile.';

  @override
  String get block => 'Block';

  @override
  String blockedToast(String name) {
    return '$name blocked. They cannot message you.';
  }

  @override
  String get reportPost => 'Report post';

  @override
  String get reportNote =>
      'Why are you reporting this? Reports are reviewed by moderators. The author is not told who reported.';

  @override
  String get reportSpam => 'Spam or misleading';

  @override
  String get reportHarassment => 'Harassment';

  @override
  String get reportUnsafe => 'Unsafe or illegal offer';

  @override
  String get reportOther => 'Something else';

  @override
  String get reportThanks => 'Thanks. Report sent to moderators.';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get yourEmail => 'your email';

  @override
  String get welcomeLead =>
      'Connect with the people next door, help each other out, and find trusted local services.';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get termsNotice =>
      'By continuing you agree to the Terms and Privacy Policy.';

  @override
  String get invalidEmailExample =>
      'Enter a valid email, like name@example.com.';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters.';

  @override
  String get youreIn => 'You’re in';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get signInLead => 'Sign in with the email you used to join.';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get password => 'Password';

  @override
  String get passwordMinHint => 'At least 8 characters';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signIn => 'Sign in';

  @override
  String get newHere => 'New here? ';

  @override
  String get createAnAccount => 'Create an account';

  @override
  String get createYourAccount => 'Create your account';

  @override
  String get signUpLead =>
      'One account works for everything: posts, help, events and services.';

  @override
  String get yourName => 'Your name';

  @override
  String get yourNameHint => 'As neighbours know you';

  @override
  String get passwordNewHint => '8+ characters';

  @override
  String get agreeTerms => 'I agree to the Terms and the Community Guidelines.';

  @override
  String get wrongCode => 'That code is not right. Check it and try again.';

  @override
  String get emailVerified => 'Email verified';

  @override
  String newCodeSent(String email) {
    return 'New code sent to $email.';
  }

  @override
  String get sixDigitCode => '6-digit code';

  @override
  String get checkYourEmail => 'Check your email';

  @override
  String enterCodeSentTo(String email) {
    return 'Enter the 6-digit code sent to **$email**.';
  }

  @override
  String get verify => 'Verify';

  @override
  String resendIn(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get resetYourPassword => 'Reset your password';

  @override
  String get resetLead => 'We will email you a link to choose a new password.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get checkYourInbox => 'Check your inbox';

  @override
  String resetLinkSent(String email) {
    return 'If an account exists for **$email**, a reset link is on its way.';
  }

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get chooseNewPassword => 'Choose a new password';

  @override
  String get chooseNewPasswordLead =>
      'Pick something you have not used on this account before.';

  @override
  String get passwordsDiffer => 'Passwords do not match yet.';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get typeItAgain => 'Type it again';

  @override
  String get saveNewPassword => 'Save new password';

  @override
  String get passwordUpdated => 'Password updated';

  @override
  String get signInWithNewPassword => 'Sign in with your new password.';

  @override
  String get takingYouHome => 'Taking you to your neighbourhood…';

  @override
  String get tourConnectedTitle => 'Your neighbourhood, connected.';

  @override
  String get tourConnectedText =>
      'Share, help and meet the people who live closest to you. Your address is never shown.';

  @override
  String get getStarted => 'Get started';

  @override
  String get tourProfileTitle => 'Tell neighbours who you are.';

  @override
  String get tourProfileText =>
      'A first name and a short bio help people trust a helper or an event host.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get tourRadiusTitle => 'Set your radius.';

  @override
  String get tourRadiusText =>
      'Choose how far you want to see posts, help requests, services and events. You can change it any time in Profile.';

  @override
  String get tourNotifyTitle => 'Stay in the loop.';

  @override
  String get tourNotifyText =>
      'Choose what you want to hear about. You can change this later in Profile.';

  @override
  String get finish => 'Finish';

  @override
  String get welcomeToast => 'Welcome to Neighbourly. Your feed is ready.';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get addPhotoOptional => 'Add a photo (optional)';

  @override
  String get displayName => 'Display name';

  @override
  String get displayNameHelp =>
      'Shown to neighbours. Your surname is optional.';

  @override
  String get shortBioOptional => 'Short bio (optional)';

  @override
  String get bioHint => 'Dog walker, gardener, weekend cricket';

  @override
  String get city => 'City';

  @override
  String get neighbourhood => 'Neighbourhood';

  @override
  String get neighbourhoodHint => 'e.g. Maple Park';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsNote => 'Replies, RSVP reminders, booking updates';

  @override
  String get approximateArea => 'Approximate area';

  @override
  String get approximateAreaNote =>
      'Used for nearby discovery only. Never your exact home.';

  @override
  String get allowed => 'Allowed';

  @override
  String get allow => 'Allow';

  @override
  String youSaid(String text) {
    return 'You: $text';
  }

  @override
  String get now => 'now';

  @override
  String get conversation => 'Conversation';

  @override
  String get muteNotifications => 'Mute notifications';

  @override
  String get reportConversation => 'Report conversation';

  @override
  String get blockNeighbour => 'Block this neighbour';

  @override
  String get reportSent => 'Report sent to moderators.';

  @override
  String get conversationOptions => 'Conversation options';

  @override
  String get writeMessage => 'Write a message';

  @override
  String get send => 'Send';

  @override
  String get messages => 'Messages';

  @override
  String get chats => 'Chats';

  @override
  String get activity => 'Activity';

  @override
  String unreadCount(int count) {
    return '$count unread';
  }

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get allCaughtUp => 'All caught up.';

  @override
  String get create => 'Create';

  @override
  String get postUpdate => 'Post an update';

  @override
  String get askForHelp => 'Ask for help';

  @override
  String get createAnEvent => 'Create an event';

  @override
  String get listService => 'List a service';

  @override
  String get needText => 'text';

  @override
  String get needTitle => 'title';

  @override
  String get needCategory => 'category';

  @override
  String get needDescription => 'description';

  @override
  String get needStartTime => 'start time';

  @override
  String get needLocation => 'location';

  @override
  String get needLimit => 'limit (2 or more)';

  @override
  String get needPrice => 'price';

  @override
  String get needServiceRadius => 'service radius';

  @override
  String get needIncluded => 'what is included';

  @override
  String get discardDraftQuestion => 'Discard this draft?';

  @override
  String get discardDraftNote => 'Your text and choices will be lost.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discardDraft => 'Discard draft';

  @override
  String postedWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Posted to people within $kmString km.';
  }

  @override
  String get anyTime => 'Any time';

  @override
  String get helpPosted => 'Help request posted. Neighbours can respond.';

  @override
  String get eventPublished => 'Event published. RSVPs are open.';

  @override
  String get listingSubmitted => 'Listing submitted for review.';

  @override
  String get publish => 'Publish';

  @override
  String get photosOptional => 'Photos (optional, up to 4)';

  @override
  String get photosHint => 'Photos are compressed on your phone before upload.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get readyToPublish => 'Ready to publish.';

  @override
  String toPublishAdd(String items) {
    return 'To publish, still add: $items.';
  }

  @override
  String get category => 'Category';

  @override
  String get choose => 'Choose…';

  @override
  String get dateTimePlaceholder => 'dd/mm/yyyy, --:--';

  @override
  String get visibleTo => 'Visible to';

  @override
  String peopleWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'People within **$kmString km** of you.';
  }

  @override
  String get whatIsHappening => 'What is happening?';

  @override
  String get whatIsHappeningHint => 'Share an update, a tip or a photo';

  @override
  String get titleLabel => 'Title';

  @override
  String get helpTitleHint => 'e.g. Borrow a drill this Saturday';

  @override
  String get whatDoYouNeed => 'What do you need?';

  @override
  String get whatDoYouNeedHint =>
      'Describe the task, how long it takes and what you can offer';

  @override
  String get preferredTimeOptional => 'Preferred time (optional)';

  @override
  String get preferredTimeHint =>
      'Helpers see this as a suggestion, not a booking.';

  @override
  String get eventTitle => 'Event title';

  @override
  String get eventTitleHint => 'e.g. Sunday walking group';

  @override
  String get starts => 'Starts';

  @override
  String get location => 'Location';

  @override
  String get locationHint => 'Venue or meeting point';

  @override
  String get locationHelp =>
      'Non-members see the area only. Exact address is shared with people who RSVP.';

  @override
  String get participantLimit => 'Participant limit';

  @override
  String get limitHint => 'e.g. 20';

  @override
  String get visibility => 'Visibility';

  @override
  String get aboutEvent => 'About this event';

  @override
  String get aboutEventHint => 'What happens, what to bring, who it suits';

  @override
  String get serviceTitle => 'Service title';

  @override
  String get serviceTitleHint =>
      'e.g. Fuse board check and minor electrical repairs';

  @override
  String get pricing => 'Pricing';

  @override
  String get pricePkr => 'Price (PKR)';

  @override
  String get priceHint => 'e.g. 2000';

  @override
  String get priceHelp =>
      'You can quote each job separately if the price varies.';

  @override
  String get serviceRadiusKm => 'Service radius (km)';

  @override
  String get serviceRadiusHint => 'e.g. 5';

  @override
  String get serviceRadiusHelp =>
      'Customers within this distance of you can see and request this service.';

  @override
  String get whatIsIncluded => 'What is included?';

  @override
  String get whatIsIncludedHint =>
      'Scope, experience, what you need from the customer';

  @override
  String get rsvpCancelled => 'RSVP cancelled.';

  @override
  String get event => 'Event';

  @override
  String get shareEvent => 'Share event';

  @override
  String get eventCancelled => 'Event cancelled';

  @override
  String get cancelRsvp => 'Cancel RSVP';

  @override
  String get viewWaitlist => 'View waitlist';

  @override
  String get joinWaitlist => 'Join waitlist';

  @override
  String get rsvpGoing => 'RSVP · I’m going';

  @override
  String hostedBy(String name) {
    return 'Hosted by $name';
  }

  @override
  String get addressAfterRsvp =>
      'Exact address is shared only with people who RSVP.';

  @override
  String goingCount(int count) {
    return '$count going';
  }

  @override
  String get placesFilled => 'Places filled';

  @override
  String placesOf(int taken, int total) {
    return '$taken of $total';
  }

  @override
  String get participantsVisible => 'Participant list visible to members';

  @override
  String get remindMe => 'Remind me 1 hour before';

  @override
  String get reminderSet => 'Reminder set for 1 hour before.';

  @override
  String get reminderOff => 'Reminder off.';

  @override
  String get discussion => 'Discussion';

  @override
  String get noQuestionsYet => 'No questions yet. Ask the first one.';

  @override
  String get askQuestion => 'Ask a question';

  @override
  String get postAction => 'Post';

  @override
  String get eventIsCancelled =>
      'This event is cancelled. Attendees have been told.';

  @override
  String get organiserTools => 'Organiser tools';

  @override
  String get when => 'When';

  @override
  String placesLimit(int count) {
    return 'Places limit (not below $count)';
  }

  @override
  String get saveEvent => 'Save event';

  @override
  String attendeesCount(int count) {
    return 'Attendees ($count)';
  }

  @override
  String get messageAttendees => 'Message attendees';

  @override
  String get messageAttendeesHint =>
      'e.g. Meet at the café gate, not the main gate.';

  @override
  String get sendToAttendees => 'Send to attendees';

  @override
  String get cancelEvent => 'Cancel event';

  @override
  String get eventUpdated => 'Event updated. Attendees are told about changes.';

  @override
  String get writeMessageFirst => 'Write a message first.';

  @override
  String sentToAttendees(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sent to $count attendees.',
      one: 'Sent to 1 attendee.',
    );
    return '$_temp0';
  }

  @override
  String get cancelEventQuestion => 'Cancel this event?';

  @override
  String get cancelEventNote =>
      'Attendees are notified. The event stays visible as cancelled.';

  @override
  String get keepEvent => 'Keep event';

  @override
  String get eventCancelledToast =>
      'Event cancelled. Attendees have been told.';

  @override
  String get leftWaitlist => 'Left the waitlist.';

  @override
  String get joinedWaitlist =>
      'You are on the waitlist. We will tell you if a place opens.';

  @override
  String get waitlist => 'Waitlist';

  @override
  String get leaveWaitlist => 'Leave waitlist';

  @override
  String placesTaken(int taken, int total) {
    return '$taken of $total places taken';
  }

  @override
  String waitlistPosition(int position) {
    return 'You are #$position on the waitlist. We will tell you by notification if a place opens. Nothing is charged.';
  }

  @override
  String get eventFullNote =>
      'This event is full. Join the waitlist and we will notify you if someone cancels.';

  @override
  String get explore => 'Explore';

  @override
  String get filters => 'Filters';

  @override
  String get services => 'Services';

  @override
  String get help => 'Help';

  @override
  String get events => 'Events';

  @override
  String get people => 'People';

  @override
  String servicesWithin(int count, num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services within $kmString km',
      one: '1 service within $kmString km',
    );
    return '$_temp0';
  }

  @override
  String get noServicesMatch => 'No services match these filters.';

  @override
  String get changeFilters => 'Change filters';

  @override
  String get requestAction => 'Request';

  @override
  String openRequestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open requests',
      one: '1 open request',
    );
    return '$_temp0';
  }

  @override
  String get sort => 'Sort';

  @override
  String get newest => 'Newest';

  @override
  String get nearest => 'Nearest';

  @override
  String noOpenRequestsWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'No open requests within $kmString km.';
  }

  @override
  String eventsWithin(int count, num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events within $kmString km',
      one: '1 event within $kmString km',
    );
    return '$_temp0';
  }

  @override
  String goingOf(int going, int limit) {
    return 'Going: $going / $limit';
  }

  @override
  String get going => 'Going';

  @override
  String get rsvp => 'RSVP';

  @override
  String get rsvpConfirmed => 'RSVP confirmed. Reminder set for 1 hour before.';

  @override
  String neighboursWithin(int count, num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neighbours within $kmString km',
      one: '1 neighbour within $kmString km',
    );
    return '$_temp0';
  }

  @override
  String get messageAction => 'Message';

  @override
  String get searchHint => 'Search services, events and people';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get statusOpen => 'Open';

  @override
  String get yourRequest => 'Your request';

  @override
  String get helpRequest => 'Help request';

  @override
  String preferred(String when) {
    return 'Preferred: $when';
  }

  @override
  String get resolvedThanks => 'Resolved · thanks sent';

  @override
  String get responses => 'Responses';

  @override
  String responsesTitle(int count) {
    return 'Responses ($count)';
  }

  @override
  String get noResponsesYet =>
      'No responses yet. Neighbours nearby will see this.';

  @override
  String get chooseHelper => 'Choose helper';

  @override
  String get addressOnlyChosen =>
      'Your exact address is shared only with the person you choose.';

  @override
  String get iCanHelp => 'I can help';

  @override
  String get markResolved => 'Mark resolved';

  @override
  String get markedResolved => 'Marked resolved. Thank your helper.';

  @override
  String get thanksSent => 'Thanks sent. You can leave a short review too.';

  @override
  String get offerToHelp => 'Offer to help';

  @override
  String get yourMessage => 'Your message';

  @override
  String get offerHint => 'When can you help, and what will you bring?';

  @override
  String get offerHelp => 'Your first name is shown with your offer.';

  @override
  String get sendOffer => 'Send offer';

  @override
  String get offerSent => 'Offer sent. The author will see it in responses.';

  @override
  String shareAddressQuestion(String name) {
    return 'Share your address with $name?';
  }

  @override
  String shareAddressNote(String name) {
    return 'Only $name will see your exact address. Other offers close.';
  }

  @override
  String get shareAndChoose => 'Share and choose';

  @override
  String helperChosen(String name) {
    return '$name chosen. Your address is shared with them only.';
  }

  @override
  String get service => 'Service';

  @override
  String get neighbour => 'Neighbour';

  @override
  String get search => 'Search';

  @override
  String get searchTip =>
      'Try a service, an event, a neighbour or a help request.';

  @override
  String noMatches(String query) {
    return 'No matches for “$query”. Try a broader word.';
  }

  @override
  String showResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count results',
      one: 'Show 1 result',
    );
    return '$_temp0';
  }

  @override
  String get reset => 'Reset';

  @override
  String get price => 'Price';

  @override
  String get ratedFour => 'Rated 4 and above';

  @override
  String get requestThisService => 'Request this service';

  @override
  String reviewsTitle(int count) {
    return 'Reviews ($count)';
  }

  @override
  String get noReviewsYet => 'No reviews yet.';

  @override
  String starsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get providerReply => 'Provider reply';

  @override
  String get reply => 'Reply';

  @override
  String get replyToReview => 'Reply to review';

  @override
  String get yourReply => 'Your reply';

  @override
  String get yourReplyHint => 'Thank them and say what you will do next.';

  @override
  String get postReply => 'Post reply';

  @override
  String get replyPosted => 'Reply posted.';

  @override
  String get requestService => 'Request service';

  @override
  String get sendRequest => 'Send request';

  @override
  String get preferredDate => 'Preferred date';

  @override
  String get datePlaceholder => 'dd/mm/yyyy';

  @override
  String get preferredTime => 'Preferred time';

  @override
  String get morning => 'Morning';

  @override
  String get afternoon => 'Afternoon';

  @override
  String get evening => 'Evening';

  @override
  String get needOptional => 'What do you need? (optional)';

  @override
  String get needOptionalHint =>
      'Describe the job, access, and anything to bring.';

  @override
  String get needOptionalHelp =>
      'Your area is shared. Exact address only after you accept a quote.';

  @override
  String get readyToSend => 'Ready to send. The provider replies with a quote.';

  @override
  String get chooseDateTime => 'Choose a date and a time to send.';

  @override
  String requestSentTo(String name) {
    return 'Request sent. $name will reply with a quote.';
  }

  @override
  String get quiet => 'Quiet';

  @override
  String get fewAbout => 'A few neighbours about';

  @override
  String get neighbourly => 'Neighbourly';

  @override
  String get lively => 'Lively';

  @override
  String get kmUnit => 'km';

  @override
  String nearbyCount(String mood, int count) {
    return '$mood: $count nearby';
  }

  @override
  String get dragSun => 'Drag the sun to look further';

  @override
  String nothingWithin(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Nothing within $kmString km yet.';
  }

  @override
  String get widenRadius => 'Widen your radius';

  @override
  String get openRequests => 'Open requests';

  @override
  String get nobodyNeedsHelp => 'Nobody needs help now';

  @override
  String closestAway(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Closest is $kmString km away';
  }

  @override
  String get nextEvent => 'Next event';

  @override
  String get none => 'None';

  @override
  String get tryWiderRadius => 'Try a wider radius';

  @override
  String get byDistance => 'By distance';

  @override
  String get helpAndEvents => 'Help and events, how far to walk';

  @override
  String get like => 'Like';

  @override
  String postBy(String name) {
    return 'Post by $name';
  }

  @override
  String get savePost => 'Save post';

  @override
  String get shareWithNeighbours => 'Share with neighbours';

  @override
  String blockName(String name) {
    return 'Block $name';
  }

  @override
  String get savedToList => 'Saved to your list.';

  @override
  String get comments => 'Comments';

  @override
  String get noCommentsYet => 'No comments yet. Be the first to reply.';

  @override
  String get addComment => 'Add a comment';

  @override
  String get commentPosted => 'Comment posted.';

  @override
  String get statusRecorded =>
      'Status changes are recorded with time and who made them.';

  @override
  String get orderRequestedNote =>
      'Request sent. Waiting for the provider to send a quote.';

  @override
  String orderQuotedNote(String amount, String parts) {
    return 'Quote: **$amount fixed**, parts up to $parts. Valid 7 days. Review before you accept.';
  }

  @override
  String get orderAcceptedNote =>
      'You accepted the quote. Pick a date that suits you.';

  @override
  String orderScheduledNote(String when) {
    return 'Booked for $when. You can cancel free of charge until 24 h before.';
  }

  @override
  String get orderInProgressNote =>
      'The provider is on site. Chat stays open for updates.';

  @override
  String get orderCompletedNote =>
      'Work done. Confirm completion within 48 h or it confirms automatically.';

  @override
  String get orderReviewedNote =>
      'Thanks for reviewing. Your feedback helps neighbours choose well.';

  @override
  String get orderClosed => 'Order closed.';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get reviewQuote => 'Review quote';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get cancel => 'Cancel';

  @override
  String get providerStarted => 'Provider started work';

  @override
  String get workStarted =>
      'Work started. The provider will confirm when done.';

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get confirmCompleted => 'Confirm completed';

  @override
  String get thanksConfirming =>
      'Thanks for confirming. Leave a review when you like.';

  @override
  String get leaveReview => 'Leave a review';

  @override
  String get requestAgain => 'Request again';

  @override
  String get newRequestSent => 'New request sent. The provider will re-quote.';

  @override
  String get quotation => 'Quotation';

  @override
  String quotationTerms(String parts) {
    return 'Fixed price · includes diagnosis, labour and parts up to $parts · valid 7 days';
  }

  @override
  String acceptAmount(String amount) {
    return 'Accept $amount';
  }

  @override
  String get decline => 'Decline';

  @override
  String get quoteAccepted => 'Quote accepted. Next: pick a date.';

  @override
  String get declineQuoteQuestion => 'Decline this quote?';

  @override
  String get declineQuoteNote =>
      'The provider is told. You can request again later.';

  @override
  String get reasonOptional => 'Reason (optional)';

  @override
  String get reasonHint => 'e.g. the price is higher than I expected';

  @override
  String get declineQuote => 'Decline quote';

  @override
  String get keepQuote => 'Keep quote';

  @override
  String get quoteDeclined => 'Quote declined. Provider notified.';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get confirmBooking => 'Confirm booking';

  @override
  String bookedToast(String when) {
    return 'Booked for $when. Provider notified.';
  }

  @override
  String cancelBookingQuestion(String when) {
    return 'Cancel booking for $when?';
  }

  @override
  String get cancelRequestQuestion => 'Cancel this request?';

  @override
  String get cancelBookingNote =>
      'Free of charge until 24 h before the booking. Later cancellations may carry a fee set by the provider.';

  @override
  String get cancelRequestNote => 'The provider is told. No money is taken.';

  @override
  String get keepBooking => 'Keep booking';

  @override
  String get keepRequest => 'Keep request';

  @override
  String get nowLabel => 'Now';

  @override
  String get closedNoPayment => 'Closed. No payment taken.';

  @override
  String get needStars => 'a star rating';

  @override
  String completedSuffix(String name) {
    return '$name · completed';
  }

  @override
  String get yourRating => 'Your rating';

  @override
  String get tapStar =>
      'Tap a star. Ratings are shown on the provider’s profile.';

  @override
  String ratingWord(int stars, String word) {
    return '$stars of 5 · $word';
  }

  @override
  String get writtenReview => 'Written review';

  @override
  String get reviewHint =>
      'What went well? What would help the next neighbour?';

  @override
  String get reviewHelp => 'At least 20 characters. Be specific and fair.';

  @override
  String get hireAgain => 'Would you hire again? (optional)';

  @override
  String get publishReview => 'Publish review';

  @override
  String get reviewPublished =>
      'Review published. Thank you for helping neighbours choose well.';

  @override
  String get reviewEditNote =>
      'Reviews can be edited for 24 hours after posting. Reports go to moderators.';

  @override
  String get provider => 'Provider';

  @override
  String get newListing => '+ New listing';

  @override
  String homeServices(String name) {
    return '$name · Home services';
  }

  @override
  String coversAreas(String first, String second) {
    return 'Covers $first and $second';
  }

  @override
  String ratingReviews(int count, num rating) {
    final intl.NumberFormat ratingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String ratingString = ratingNumberFormat.format(rating);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$ratingString · $count reviews',
      one: '$ratingString · 1 review',
    );
    return '$_temp0';
  }

  @override
  String get availability => 'Availability';

  @override
  String get publicPage => 'Public page';

  @override
  String get listings => 'Listings';

  @override
  String get requests => 'Requests';

  @override
  String requestsTitle(int count) {
    return 'Requests ($count)';
  }

  @override
  String get noOpenRequestsNow => 'No open requests right now.';

  @override
  String get listingsTip =>
      'Listings with clear photos and prices get more requests.';

  @override
  String listingActive(String title) {
    return 'Listing active: $title';
  }

  @override
  String get listingVisible => 'Listing is visible in Explore.';

  @override
  String get listingHidden =>
      'Listing hidden. Existing orders are not affected.';

  @override
  String viewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views',
      one: '1 view',
    );
    return '$_temp0';
  }

  @override
  String requestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests',
      one: '1 request',
    );
    return '$_temp0';
  }

  @override
  String get visibleInExplore => 'Visible in Explore';

  @override
  String get hiddenFromExplore => 'Hidden from Explore';

  @override
  String get edit => 'Edit';

  @override
  String get duplicate => 'Duplicate';

  @override
  String copyOf(String title) {
    return '$title (copy)';
  }

  @override
  String get copyCreated => 'Copy created as a hidden draft.';

  @override
  String get addressAfterQuote =>
      'Exact address is shared after you accept a quote.';

  @override
  String get requestDeclined =>
      'Request declined. The customer is told politely.';

  @override
  String get sendQuote => 'Send quote';

  @override
  String get sendAQuote => 'Send a quote';

  @override
  String quoteFor(String service) {
    return 'Quote for $service. The customer can accept, ask a question or decline.';
  }

  @override
  String get fixedPricePkr => 'Fixed price (PKR)';

  @override
  String get quoteHint => 'e.g. 4500';

  @override
  String get includedOptional => 'What is included (optional)';

  @override
  String includedHint(String parts) {
    return 'e.g. labour, parts up to $parts';
  }

  @override
  String quoteSent(String amount) {
    return 'Quote of $amount sent. The customer can accept or decline.';
  }

  @override
  String get saveAvailability => 'Save availability';

  @override
  String get availabilitySaved =>
      'Availability saved. Customers see your open days.';

  @override
  String get availabilityLead =>
      'Days you take bookings. Customers only see open days.';

  @override
  String get closed => 'Closed';

  @override
  String get coverage => 'Coverage';

  @override
  String coverageNote(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Within $kmString km of you. Change in Profile, Discovery radius.';
  }

  @override
  String get profile => 'Profile';

  @override
  String get activeOrders => 'Active orders';

  @override
  String get radius => 'Radius';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get providerMode => 'Provider mode';

  @override
  String get providerModeOn => 'Provider mode on. Add your first listing.';

  @override
  String get providerModeOff => 'Provider mode off.';

  @override
  String get notifyReplies => 'Notifications for replies';

  @override
  String get showMyEvents => 'Show my events to neighbours';

  @override
  String get myOrders => 'My orders';

  @override
  String activeCount(int count) {
    return '$count active';
  }

  @override
  String get providerDashboard => 'Provider dashboard';

  @override
  String listingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listings',
      one: '1 listing',
    );
    return '$_temp0';
  }

  @override
  String get notificationSettings => 'Notification settings';

  @override
  String get blockedPeople => 'Blocked people';

  @override
  String get dataAndAccount => 'Data and account';

  @override
  String get replayTour => 'Replay welcome tour';

  @override
  String get signOut => 'Sign out';

  @override
  String get signedOut => 'Signed out. See you soon.';

  @override
  String get appearance => 'Appearance';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get system => 'System';

  @override
  String get notificationSettingsLead =>
      'Choose how each kind of update reaches you. In-app alerts always stay in Activity.';

  @override
  String get quietHours => 'Quiet hours 22:00 to 07:00';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get saveProfile => 'Save profile';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get bio => 'Bio';

  @override
  String get bioHelp => 'Shown on your profile.';

  @override
  String get privacy => 'Privacy';

  @override
  String get showFullName => 'Show my full name to non-members';

  @override
  String get showFullNameNote => 'Off shows first name and initial only';

  @override
  String get showRating => 'Show my rating on my public profile';

  @override
  String get contact => 'Contact';

  @override
  String get inAppMessages => 'In-app messages';

  @override
  String get alwaysOn => 'Always on';

  @override
  String get phone => 'Phone';

  @override
  String get phoneNote => 'Your phone number is never shown publicly.';

  @override
  String unblockQuestion(String name) {
    return 'Unblock $name?';
  }

  @override
  String unblockNote(String name) {
    return '$name can message you again, and their posts return to your feed.';
  }

  @override
  String get unblock => 'Unblock';

  @override
  String unblockedToast(String name) {
    return '$name unblocked.';
  }

  @override
  String get nobodyBlocked => 'You have not blocked anyone.';

  @override
  String get blocked => 'Blocked';

  @override
  String get exportQuestion => 'Request a copy of your data?';

  @override
  String get exportNote =>
      'We will email you a download link within 24 hours. The link expires after 7 days.';

  @override
  String get requestCopy => 'Request copy';

  @override
  String get exportRequested =>
      'Export requested. Check your email within 24 hours.';

  @override
  String get downloadData => 'Download my data';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get exportFootnote =>
      'Exports include your profile, posts, messages and orders. Download links expire after 7 days.';

  @override
  String get deleteMyAccount => 'Delete my account';

  @override
  String get deletionScheduled =>
      'Account scheduled for deletion. Sign in within 14 days to cancel.';

  @override
  String get deletedTitle => 'What is deleted';

  @override
  String get deletedText =>
      'Your profile, photos, bio, messages and contact details.';

  @override
  String get keptTitle => 'What is kept';

  @override
  String get keptText =>
      'Your reviews stay, shown as “Former neighbour”. Order records are kept anonymised for payment and tax rules.';

  @override
  String closeOrdersFirst(String order, String status) {
    return 'Close open orders first: $order ($status).';
  }

  @override
  String get welcomeHeadline =>
      'Your Neighbourhood. Your Community. Your Opportunities.';

  @override
  String get noAccount => 'No account found for that email. Create an account?';

  @override
  String muteFor(String duration) {
    String _temp0 = intl.Intl.selectLogic(duration, {
      'h8': '8 hours',
      'h24': '24 hours',
      'other': 'Until I turn it back on',
    });
    return '$_temp0';
  }

  @override
  String mutedToast(String duration, String name) {
    String _temp0 = intl.Intl.selectLogic(duration, {
      'h8': 'Muted $name for 8 hours.',
      'h24': 'Muted $name for 24 hours.',
      'other': 'Muted $name until you turn it back on.',
    });
    return '$_temp0';
  }

  @override
  String get home => 'Home';

  @override
  String get viewOrder => 'View order';

  @override
  String get newPost => 'New post';

  @override
  String get createEvent => 'Create event';

  @override
  String get rsvpJoined => 'You are going. We will remind you 1 hour before.';

  @override
  String get full => 'Full';

  @override
  String spotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots left',
      one: '1 spot left',
    );
    return '$_temp0';
  }

  @override
  String limitOf(int count) {
    return 'limit $count';
  }

  @override
  String kmAway(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return '$kmString km away';
  }

  @override
  String kmNumber(num km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return '$kmString';
  }

  @override
  String responsesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count responses',
      one: '1 response',
    );
    return '$_temp0';
  }

  @override
  String memberSince(int year) {
    return 'Member since $year';
  }

  @override
  String get thankHelper => 'Thank helper';

  @override
  String thankName(String name) {
    return 'Thank $name';
  }

  @override
  String commentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String morePostOptions(String name) {
    return 'More options for $name\'s post';
  }

  @override
  String get postNoun => 'Post';

  @override
  String get you => 'You';

  @override
  String amountFixed(String amount) {
    return '$amount fixed';
  }

  @override
  String get orderDeclinedNote =>
      'You declined this quote. The provider has been told. You can request again.';

  @override
  String orderDeclinedReasonNote(String reason) {
    return 'You declined this quote. The provider has been told. You can request again. Your reason: “$reason”.';
  }

  @override
  String get bookingCancelled => 'Booking cancelled. No charge.';

  @override
  String get requestCancelled => 'Request cancelled. No charge.';

  @override
  String get ratingPoor => 'Poor';

  @override
  String get ratingFair => 'Fair';

  @override
  String get ratingGood => 'Good';

  @override
  String get ratingVeryGood => 'Very good';

  @override
  String get ratingExcellent => 'Excellent';

  @override
  String needReviewText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more characters of review',
      one: '1 more character of review',
    );
    return '$_temp0';
  }

  @override
  String toPublishOne(String item) {
    return 'To publish, add $item.';
  }

  @override
  String toPublishTwo(String first, String second) {
    return 'To publish, add $first and $second.';
  }

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String typeToConfirm(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get deleteWord => 'DELETE';

  @override
  String pkr(num amount) {
    final intl.NumberFormat amountNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 0,
        );
    final String amountString = amountNumberFormat.format(amount);

    return 'Rs $amountString';
  }

  @override
  String dayText(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'EEE d MMM',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String weekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('EEE', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String eventTimeParts(DateTime time, String period) {
    final intl.DateFormat timeDateFormat = intl.DateFormat(
      'EEE h:mm',
      localeName,
    );
    final String timeString = timeDateFormat.format(time);

    String _temp0 = intl.Intl.selectLogic(period, {'am': 'am', 'other': 'pm'});
    return '$timeString $_temp0';
  }

  @override
  String get catTools => 'Tools & DIY';

  @override
  String get catMoving => 'Moving help';

  @override
  String get catPlantsPets => 'Plants & pets';

  @override
  String get catRecommendations => 'Recommendations';

  @override
  String get catHousehold => 'Household help';

  @override
  String get catElectrician => 'Electrician';

  @override
  String get catPlumber => 'Plumber';

  @override
  String get catTutor => 'Home tutor';

  @override
  String get catMechanic => 'Mechanic';

  @override
  String get catChef => 'Home chef';

  @override
  String get catCleaning => 'Cleaning';

  @override
  String get catBeautician => 'Beautician';

  @override
  String get catFreelancer => 'Freelancer / design';

  @override
  String get visibilityPublic => 'Public';

  @override
  String get visibilityMembers => 'Members only';

  @override
  String get priceAny => 'Any';

  @override
  String get priceFixed => 'Fixed price';

  @override
  String get priceQuote => 'Quote';

  @override
  String get priceOnRequest => 'Quote on request';

  @override
  String get offerOffered => 'Offered';

  @override
  String get offerAccepted => 'Accepted';

  @override
  String get offerClosed => 'Closed';

  @override
  String get notifReplies => 'Replies';

  @override
  String get notifRsvp => 'RSVP reminders';

  @override
  String get notifBookings => 'Booking updates';

  @override
  String get notifNews => 'Nearby news';

  @override
  String get notifPush => 'Push';

  @override
  String get notifInApp => 'In app';

  @override
  String get orderRequested => 'Requested';

  @override
  String get orderQuoted => 'Quoted';

  @override
  String get orderAccepted => 'Accepted';

  @override
  String get orderScheduled => 'Scheduled';

  @override
  String get orderInProgress => 'In progress';

  @override
  String get orderCompleted => 'Completed';

  @override
  String get orderReviewed => 'Reviewed';

  @override
  String get orderDeclined => 'Declined';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String get upToDate => 'Up to date.';
}
