import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @toggleTheme.
  ///
  /// In en, this message translates to:
  /// **'Toggle light and dark theme'**
  String get toggleTheme;

  /// No description provided for @someParticipants.
  ///
  /// In en, this message translates to:
  /// **'Some participants'**
  String get someParticipants;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @photoPickerSoon.
  ///
  /// In en, this message translates to:
  /// **'Photo picker opens here. Photos are cropped and compressed.'**
  String get photoPickerSoon;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Use 8+ characters with letters and a number.'**
  String get passwordHint;

  /// No description provided for @passwordWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak. Add length and a mix of letters and numbers.'**
  String get passwordWeak;

  /// No description provided for @passwordModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate. Good. Longer is stronger.'**
  String get passwordModerate;

  /// No description provided for @passwordStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong password.'**
  String get passwordStrong;

  /// No description provided for @discoveryRadius.
  ///
  /// In en, this message translates to:
  /// **'Discovery radius'**
  String get discoveryRadius;

  /// No description provided for @radiusExplainer.
  ///
  /// In en, this message translates to:
  /// **'You see posts, help requests, services and events within this distance of you. Your exact address is never shown, and distances are rounded up to whole kilometres.'**
  String get radiusExplainer;

  /// No description provided for @within.
  ///
  /// In en, this message translates to:
  /// **'Within'**
  String get within;

  /// No description provided for @km.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String km(num km);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @radiusChanged.
  ///
  /// In en, this message translates to:
  /// **'Showing posts within {km} km.'**
  String radiusChanged(num km);

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @muteName.
  ///
  /// In en, this message translates to:
  /// **'Mute {name}'**
  String muteName(String name);

  /// No description provided for @muteNote.
  ///
  /// In en, this message translates to:
  /// **'What they do no longer shows up in Activity. Messages still arrive in your inbox. They are not told.'**
  String get muteNote;

  /// No description provided for @blockNameQuestion.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String blockNameQuestion(String name);

  /// No description provided for @blockNote.
  ///
  /// In en, this message translates to:
  /// **'They won’t be able to message you, and you won’t see their posts. You both leave each other’s coming events. You can unblock them in Profile.'**
  String get blockNote;

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// No description provided for @blockedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} blocked. They cannot message you.'**
  String blockedToast(String name);

  /// No description provided for @reportPost.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get reportPost;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this? Reports are reviewed by moderators. The author is not told who reported.'**
  String get reportNote;

  /// No description provided for @reportSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or misleading'**
  String get reportSpam;

  /// No description provided for @reportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportHarassment;

  /// No description provided for @reportUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Unsafe or illegal offer'**
  String get reportUnsafe;

  /// No description provided for @reportOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportOther;

  /// No description provided for @reportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Report sent to moderators.'**
  String get reportThanks;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @yourEmail.
  ///
  /// In en, this message translates to:
  /// **'your email'**
  String get yourEmail;

  /// No description provided for @welcomeLead.
  ///
  /// In en, this message translates to:
  /// **'Connect with the people next door, help each other out, and find trusted local services.'**
  String get welcomeLead;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get haveAccount;

  /// No description provided for @termsNotice.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the Terms and Privacy Policy.'**
  String get termsNotice;

  /// No description provided for @invalidEmailExample.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email, like name@example.com.'**
  String get invalidEmailExample;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @youreIn.
  ///
  /// In en, this message translates to:
  /// **'You’re in'**
  String get youreIn;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @signInLead.
  ///
  /// In en, this message translates to:
  /// **'Sign in with the email you used to join.'**
  String get signInLead;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordMinHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordMinHint;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here? '**
  String get newHere;

  /// No description provided for @createAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAnAccount;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createYourAccount;

  /// No description provided for @signUpLead.
  ///
  /// In en, this message translates to:
  /// **'One account works for everything: posts, help, events and services.'**
  String get signUpLead;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @yourNameHint.
  ///
  /// In en, this message translates to:
  /// **'As neighbours know you'**
  String get yourNameHint;

  /// No description provided for @passwordNewHint.
  ///
  /// In en, this message translates to:
  /// **'8+ characters'**
  String get passwordNewHint;

  /// No description provided for @agreeTerms.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms and the Community Guidelines.'**
  String get agreeTerms;

  /// No description provided for @wrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code is not right or has expired. Check it or resend.'**
  String get wrongCode;

  /// No description provided for @emailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get emailVerified;

  /// No description provided for @newCodeSent.
  ///
  /// In en, this message translates to:
  /// **'New code sent to {email}.'**
  String newCodeSent(String email);

  /// No description provided for @sixDigitCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get sixDigitCode;

  /// No description provided for @checkYourEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkYourEmail;

  /// No description provided for @enterCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to **{email}**.'**
  String enterCodeSentTo(String email);

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} s'**
  String resendIn(int seconds);

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @codeOver.
  ///
  /// In en, this message translates to:
  /// **'This took too long, so the code is not valid any more.'**
  String get codeOver;

  /// No description provided for @getNewCode.
  ///
  /// In en, this message translates to:
  /// **'Get a new code'**
  String get getNewCode;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @resetYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetYourPassword;

  /// No description provided for @resetLead.
  ///
  /// In en, this message translates to:
  /// **'We will email you a code to choose a new password.'**
  String get resetLead;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'No account uses this email. Check it or create an account.'**
  String get noAccount;

  /// No description provided for @chooseNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get chooseNewPassword;

  /// No description provided for @chooseNewPasswordLead.
  ///
  /// In en, this message translates to:
  /// **'Pick something you have not used on this account before.'**
  String get chooseNewPasswordLead;

  /// No description provided for @passwordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match yet.'**
  String get passwordsDiffer;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @typeItAgain.
  ///
  /// In en, this message translates to:
  /// **'Type it again'**
  String get typeItAgain;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get saveNewPassword;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdated;

  /// No description provided for @signInWithNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your new password.'**
  String get signInWithNewPassword;

  /// No description provided for @takingYouHome.
  ///
  /// In en, this message translates to:
  /// **'Taking you to your neighbourhood…'**
  String get takingYouHome;

  /// No description provided for @tourConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your neighbourhood, connected.'**
  String get tourConnectedTitle;

  /// No description provided for @tourConnectedText.
  ///
  /// In en, this message translates to:
  /// **'Share, help and meet the people who live closest to you. Your address is never shown.'**
  String get tourConnectedText;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @tourProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell neighbours who you are.'**
  String get tourProfileTitle;

  /// No description provided for @tourProfileText.
  ///
  /// In en, this message translates to:
  /// **'A first name and a short bio help people trust a helper or an event host.'**
  String get tourProfileText;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @tourRadiusTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your radius.'**
  String get tourRadiusTitle;

  /// No description provided for @tourRadiusText.
  ///
  /// In en, this message translates to:
  /// **'Choose how far you want to see posts, help requests, services and events. You can change it any time in Profile.'**
  String get tourRadiusText;

  /// No description provided for @tourNotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay in the loop.'**
  String get tourNotifyTitle;

  /// No description provided for @tourNotifyText.
  ///
  /// In en, this message translates to:
  /// **'Choose what you want to hear about. You can change this later in Profile.'**
  String get tourNotifyText;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @welcomeToast.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Neighbourly. Your feed is ready.'**
  String get welcomeToast;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNow;

  /// No description provided for @addPhotoOptional.
  ///
  /// In en, this message translates to:
  /// **'Add a photo (optional)'**
  String get addPhotoOptional;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @displayNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown to neighbours. Your surname is optional.'**
  String get displayNameHelp;

  /// No description provided for @shortBioOptional.
  ///
  /// In en, this message translates to:
  /// **'Short bio (optional)'**
  String get shortBioOptional;

  /// No description provided for @bioHint.
  ///
  /// In en, this message translates to:
  /// **'Dog walker, gardener, weekend cricket'**
  String get bioHint;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @neighbourhood.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhood'**
  String get neighbourhood;

  /// No description provided for @neighbourhoodHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Maple Park'**
  String get neighbourhoodHint;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsNote.
  ///
  /// In en, this message translates to:
  /// **'Replies, RSVP reminders, booking updates'**
  String get notificationsNote;

  /// No description provided for @approximateArea.
  ///
  /// In en, this message translates to:
  /// **'Approximate area'**
  String get approximateArea;

  /// No description provided for @approximateAreaNote.
  ///
  /// In en, this message translates to:
  /// **'Used for nearby discovery only. Never your exact home.'**
  String get approximateAreaNote;

  /// No description provided for @allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @youSaid.
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String youSaid(String text);

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get now;

  /// No description provided for @conversationOptions.
  ///
  /// In en, this message translates to:
  /// **'Conversation options'**
  String get conversationOptions;

  /// No description provided for @writeMessage.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get writeMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @chats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chats;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unreadCount(int count);

  /// No description provided for @withCount.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count})'**
  String withCount(String name, int count);

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get noActivity;

  /// No description provided for @noActivityNote.
  ///
  /// In en, this message translates to:
  /// **'Comments, offers and news about your events appear here.'**
  String get noActivityNote;

  /// No description provided for @activityComment.
  ///
  /// In en, this message translates to:
  /// **'{who} commented on “{title}”.'**
  String activityComment(String who, String title);

  /// No description provided for @activityAnswer.
  ///
  /// In en, this message translates to:
  /// **'{who} answered on “{title}”.'**
  String activityAnswer(String who, String title);

  /// No description provided for @activityOffer.
  ///
  /// In en, this message translates to:
  /// **'{who} offered to help with “{title}”.'**
  String activityOffer(String who, String title);

  /// No description provided for @activityChosen.
  ///
  /// In en, this message translates to:
  /// **'{who} chose you to help with “{title}”.'**
  String activityChosen(String who, String title);

  /// No description provided for @activityThanked.
  ///
  /// In en, this message translates to:
  /// **'{who} thanked you for helping with “{title}”.'**
  String activityThanked(String who, String title);

  /// No description provided for @activityJoined.
  ///
  /// In en, this message translates to:
  /// **'{who} joined “{title}”.'**
  String activityJoined(String who, String title);

  /// No description provided for @activityPlace.
  ///
  /// In en, this message translates to:
  /// **'You now have a place at “{title}”.'**
  String activityPlace(String title);

  /// No description provided for @activityChanged.
  ///
  /// In en, this message translates to:
  /// **'“{title}” has a new time or place.'**
  String activityChanged(String title);

  /// No description provided for @activityCancelled.
  ///
  /// In en, this message translates to:
  /// **'“{title}” was cancelled.'**
  String activityCancelled(String title);

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up.'**
  String get allCaughtUp;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @postUpdate.
  ///
  /// In en, this message translates to:
  /// **'Post an update'**
  String get postUpdate;

  /// No description provided for @askForHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask for help'**
  String get askForHelp;

  /// No description provided for @createAnEvent.
  ///
  /// In en, this message translates to:
  /// **'Create an event'**
  String get createAnEvent;

  /// No description provided for @listService.
  ///
  /// In en, this message translates to:
  /// **'List a service'**
  String get listService;

  /// No description provided for @needText.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get needText;

  /// No description provided for @needTitle.
  ///
  /// In en, this message translates to:
  /// **'title'**
  String get needTitle;

  /// No description provided for @needCategory.
  ///
  /// In en, this message translates to:
  /// **'category'**
  String get needCategory;

  /// No description provided for @needDescription.
  ///
  /// In en, this message translates to:
  /// **'description'**
  String get needDescription;

  /// No description provided for @needStartTime.
  ///
  /// In en, this message translates to:
  /// **'start time in the future'**
  String get needStartTime;

  /// No description provided for @needPreferredTime.
  ///
  /// In en, this message translates to:
  /// **'preferred time in the future'**
  String get needPreferredTime;

  /// No description provided for @needLocation.
  ///
  /// In en, this message translates to:
  /// **'location'**
  String get needLocation;

  /// No description provided for @needLimit.
  ///
  /// In en, this message translates to:
  /// **'limit (2 to 1000)'**
  String get needLimit;

  /// No description provided for @needPrice.
  ///
  /// In en, this message translates to:
  /// **'price'**
  String get needPrice;

  /// No description provided for @needServiceRadius.
  ///
  /// In en, this message translates to:
  /// **'service radius (1 to 20 km)'**
  String get needServiceRadius;

  /// No description provided for @needIncluded.
  ///
  /// In en, this message translates to:
  /// **'what is included'**
  String get needIncluded;

  /// No description provided for @discardDraftQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard this draft?'**
  String get discardDraftQuestion;

  /// No description provided for @discardDraftNote.
  ///
  /// In en, this message translates to:
  /// **'Your text and choices will be lost.'**
  String get discardDraftNote;

  /// No description provided for @stillSending.
  ///
  /// In en, this message translates to:
  /// **'Still sending. One moment.'**
  String get stillSending;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discardDraft.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get discardDraft;

  /// No description provided for @postedWithin.
  ///
  /// In en, this message translates to:
  /// **'Posted to people within {km} km.'**
  String postedWithin(num km);

  /// No description provided for @anyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get anyTime;

  /// No description provided for @helpPosted.
  ///
  /// In en, this message translates to:
  /// **'Help request posted. Neighbours can respond.'**
  String get helpPosted;

  /// No description provided for @eventPublished.
  ///
  /// In en, this message translates to:
  /// **'Event published. RSVPs are open.'**
  String get eventPublished;

  /// No description provided for @listingSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Service published. Neighbours within its radius can see it.'**
  String get listingSubmitted;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @photosOptional.
  ///
  /// In en, this message translates to:
  /// **'Photos (optional, up to 4)'**
  String get photosOptional;

  /// No description provided for @photosHint.
  ///
  /// In en, this message translates to:
  /// **'Photos are compressed on your phone before upload.'**
  String get photosHint;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @readyToPublish.
  ///
  /// In en, this message translates to:
  /// **'Ready to publish.'**
  String get readyToPublish;

  /// No description provided for @toPublishAdd.
  ///
  /// In en, this message translates to:
  /// **'To publish, still add: {items}.'**
  String toPublishAdd(String items);

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @choose.
  ///
  /// In en, this message translates to:
  /// **'Choose…'**
  String get choose;

  /// No description provided for @dateTimePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'dd/mm/yyyy, --:--'**
  String get dateTimePlaceholder;

  /// No description provided for @visibleTo.
  ///
  /// In en, this message translates to:
  /// **'Visible to'**
  String get visibleTo;

  /// No description provided for @peopleWithin.
  ///
  /// In en, this message translates to:
  /// **'People within **{km} km** of you.'**
  String peopleWithin(num km);

  /// No description provided for @whatIsHappening.
  ///
  /// In en, this message translates to:
  /// **'What is happening?'**
  String get whatIsHappening;

  /// No description provided for @whatIsHappeningHint.
  ///
  /// In en, this message translates to:
  /// **'Share an update, a tip or a photo'**
  String get whatIsHappeningHint;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @helpTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Borrow a drill this Saturday'**
  String get helpTitleHint;

  /// No description provided for @whatDoYouNeed.
  ///
  /// In en, this message translates to:
  /// **'What do you need?'**
  String get whatDoYouNeed;

  /// No description provided for @whatDoYouNeedHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the task, how long it takes and what you can offer'**
  String get whatDoYouNeedHint;

  /// No description provided for @preferredTimeOptional.
  ///
  /// In en, this message translates to:
  /// **'Preferred time (optional)'**
  String get preferredTimeOptional;

  /// No description provided for @preferredTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Helpers see this as a suggestion, not a booking.'**
  String get preferredTimeHint;

  /// No description provided for @eventTitle.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get eventTitle;

  /// No description provided for @eventTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunday walking group'**
  String get eventTitleHint;

  /// No description provided for @starts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get starts;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'Venue or meeting point'**
  String get locationHint;

  /// No description provided for @locationHelp.
  ///
  /// In en, this message translates to:
  /// **'Everyone nearby sees this. Put the exact address below.'**
  String get locationHelp;

  /// No description provided for @participantLimit.
  ///
  /// In en, this message translates to:
  /// **'Participant limit'**
  String get participantLimit;

  /// No description provided for @limitHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 20'**
  String get limitHint;

  /// No description provided for @aboutEvent.
  ///
  /// In en, this message translates to:
  /// **'About this event'**
  String get aboutEvent;

  /// No description provided for @aboutEventHint.
  ///
  /// In en, this message translates to:
  /// **'What happens, what to bring, who it suits'**
  String get aboutEventHint;

  /// No description provided for @serviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Service title'**
  String get serviceTitle;

  /// No description provided for @serviceTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fuse board check and minor electrical repairs'**
  String get serviceTitleHint;

  /// No description provided for @pricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get pricing;

  /// No description provided for @pricePkr.
  ///
  /// In en, this message translates to:
  /// **'Price (PKR)'**
  String get pricePkr;

  /// No description provided for @priceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2000'**
  String get priceHint;

  /// No description provided for @priceHelp.
  ///
  /// In en, this message translates to:
  /// **'For jobs that differ, choose a quote on request.'**
  String get priceHelp;

  /// No description provided for @serviceRadiusKm.
  ///
  /// In en, this message translates to:
  /// **'Service radius (km)'**
  String get serviceRadiusKm;

  /// No description provided for @serviceRadiusHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 5'**
  String get serviceRadiusHint;

  /// No description provided for @serviceRadiusHelp.
  ///
  /// In en, this message translates to:
  /// **'Customers within this distance of you can see and request this service.'**
  String get serviceRadiusHelp;

  /// No description provided for @whatIsIncluded.
  ///
  /// In en, this message translates to:
  /// **'What is included?'**
  String get whatIsIncluded;

  /// No description provided for @whatIsIncludedHint.
  ///
  /// In en, this message translates to:
  /// **'Scope, experience, what you need from the customer'**
  String get whatIsIncludedHint;

  /// No description provided for @rsvpCancelled.
  ///
  /// In en, this message translates to:
  /// **'RSVP cancelled.'**
  String get rsvpCancelled;

  /// No description provided for @event.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event;

  /// No description provided for @shareEvent.
  ///
  /// In en, this message translates to:
  /// **'Share event'**
  String get shareEvent;

  /// No description provided for @eventCancelled.
  ///
  /// In en, this message translates to:
  /// **'Event cancelled'**
  String get eventCancelled;

  /// No description provided for @cancelRsvp.
  ///
  /// In en, this message translates to:
  /// **'Cancel RSVP'**
  String get cancelRsvp;

  /// No description provided for @viewWaitlist.
  ///
  /// In en, this message translates to:
  /// **'View waitlist'**
  String get viewWaitlist;

  /// No description provided for @joinWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Join waitlist'**
  String get joinWaitlist;

  /// No description provided for @rsvpGoing.
  ///
  /// In en, this message translates to:
  /// **'RSVP · I’m going'**
  String get rsvpGoing;

  /// No description provided for @hostedBy.
  ///
  /// In en, this message translates to:
  /// **'Hosted by {name}'**
  String hostedBy(String name);

  /// No description provided for @addressAfterRsvp.
  ///
  /// In en, this message translates to:
  /// **'Exact address is shared only with people who RSVP.'**
  String get addressAfterRsvp;

  /// No description provided for @goingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String goingCount(int count);

  /// No description provided for @placesFilled.
  ///
  /// In en, this message translates to:
  /// **'Places filled'**
  String get placesFilled;

  /// No description provided for @placesOf.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {total}'**
  String placesOf(int taken, int total);

  /// No description provided for @discussion.
  ///
  /// In en, this message translates to:
  /// **'Discussion'**
  String get discussion;

  /// No description provided for @noQuestionsYet.
  ///
  /// In en, this message translates to:
  /// **'No questions yet. Ask the first one.'**
  String get noQuestionsYet;

  /// No description provided for @askQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get askQuestion;

  /// No description provided for @postAction.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postAction;

  /// No description provided for @eventIsCancelled.
  ///
  /// In en, this message translates to:
  /// **'This event is cancelled.'**
  String get eventIsCancelled;

  /// No description provided for @organiserTools.
  ///
  /// In en, this message translates to:
  /// **'Organiser tools'**
  String get organiserTools;

  /// No description provided for @when.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get when;

  /// No description provided for @placesLimit.
  ///
  /// In en, this message translates to:
  /// **'Places limit (not below {count})'**
  String placesLimit(int count);

  /// No description provided for @saveEvent.
  ///
  /// In en, this message translates to:
  /// **'Save event'**
  String get saveEvent;

  /// No description provided for @attendeesCount.
  ///
  /// In en, this message translates to:
  /// **'Attendees ({count})'**
  String attendeesCount(int count);

  /// No description provided for @messageAttendees.
  ///
  /// In en, this message translates to:
  /// **'Message attendees'**
  String get messageAttendees;

  /// No description provided for @messageAttendeesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Meet at the café gate, not the main gate.'**
  String get messageAttendeesHint;

  /// No description provided for @cancelEvent.
  ///
  /// In en, this message translates to:
  /// **'Cancel event'**
  String get cancelEvent;

  /// No description provided for @eventUpdated.
  ///
  /// In en, this message translates to:
  /// **'Event updated.'**
  String get eventUpdated;

  /// No description provided for @writeMessageFirst.
  ///
  /// In en, this message translates to:
  /// **'Write a message first.'**
  String get writeMessageFirst;

  /// No description provided for @cancelEventQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel this event?'**
  String get cancelEventQuestion;

  /// No description provided for @cancelEventNote.
  ///
  /// In en, this message translates to:
  /// **'The event stays visible as cancelled. This can’t be undone.'**
  String get cancelEventNote;

  /// No description provided for @keepEvent.
  ///
  /// In en, this message translates to:
  /// **'Keep event'**
  String get keepEvent;

  /// No description provided for @eventCancelledToast.
  ///
  /// In en, this message translates to:
  /// **'Event cancelled.'**
  String get eventCancelledToast;

  /// No description provided for @leftWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Left the waitlist.'**
  String get leftWaitlist;

  /// No description provided for @joinedWaitlist.
  ///
  /// In en, this message translates to:
  /// **'You are on the waitlist.'**
  String get joinedWaitlist;

  /// No description provided for @waitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get waitlist;

  /// No description provided for @leaveWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Leave waitlist'**
  String get leaveWaitlist;

  /// No description provided for @placesTaken.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {total} places taken'**
  String placesTaken(int taken, int total);

  /// No description provided for @waitlistPosition.
  ///
  /// In en, this message translates to:
  /// **'You are #{position} on the waitlist. If a place opens, it is yours automatically. Check here to see it.'**
  String waitlistPosition(int position);

  /// No description provided for @eventFullNote.
  ///
  /// In en, this message translates to:
  /// **'This event is full. Join the waitlist and you move up when someone cancels.'**
  String get eventFullNote;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// No description provided for @servicesWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service within {km} km} other{{count} services within {km} km}}'**
  String servicesWithin(int count, num km);

  /// No description provided for @noServicesMatch.
  ///
  /// In en, this message translates to:
  /// **'No services match these filters.'**
  String get noServicesMatch;

  /// No description provided for @changeFilters.
  ///
  /// In en, this message translates to:
  /// **'Change filters'**
  String get changeFilters;

  /// No description provided for @requestAction.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get requestAction;

  /// No description provided for @openRequestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open request} other{{count} open requests}}'**
  String openRequestsCount(int count);

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @nearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get nearest;

  /// No description provided for @noOpenRequestsWithin.
  ///
  /// In en, this message translates to:
  /// **'No open requests within {km} km.'**
  String noOpenRequestsWithin(num km);

  /// No description provided for @eventsWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event within {km} km} other{{count} events within {km} km}}'**
  String eventsWithin(int count, num km);

  /// No description provided for @goingOf.
  ///
  /// In en, this message translates to:
  /// **'Going: {going} / {limit}'**
  String goingOf(int going, int limit);

  /// No description provided for @going.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get going;

  /// No description provided for @rsvp.
  ///
  /// In en, this message translates to:
  /// **'RSVP'**
  String get rsvp;

  /// No description provided for @neighboursWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 neighbour within {km} km} other{{count} neighbours within {km} km}}'**
  String neighboursWithin(int count, num km);

  /// No description provided for @messageAction.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageAction;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search services, events and people'**
  String get searchHint;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @yourRequest.
  ///
  /// In en, this message translates to:
  /// **'Your request'**
  String get yourRequest;

  /// No description provided for @helpRequest.
  ///
  /// In en, this message translates to:
  /// **'Help request'**
  String get helpRequest;

  /// No description provided for @preferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred: {when}'**
  String preferred(String when);

  /// No description provided for @resolvedThanks.
  ///
  /// In en, this message translates to:
  /// **'Resolved · thanks sent'**
  String get resolvedThanks;

  /// No description provided for @responsesTitle.
  ///
  /// In en, this message translates to:
  /// **'Responses ({count})'**
  String responsesTitle(int count);

  /// No description provided for @noResponsesYet.
  ///
  /// In en, this message translates to:
  /// **'No responses yet. Neighbours nearby will see this.'**
  String get noResponsesYet;

  /// No description provided for @chooseHelper.
  ///
  /// In en, this message translates to:
  /// **'Choose helper'**
  String get chooseHelper;

  /// No description provided for @addressOnlyChosen.
  ///
  /// In en, this message translates to:
  /// **'The exact address is shared only with the chosen helper.'**
  String get addressOnlyChosen;

  /// No description provided for @iCanHelp.
  ///
  /// In en, this message translates to:
  /// **'I can help'**
  String get iCanHelp;

  /// No description provided for @markResolved.
  ///
  /// In en, this message translates to:
  /// **'Mark resolved'**
  String get markResolved;

  /// No description provided for @markedResolved.
  ///
  /// In en, this message translates to:
  /// **'Marked resolved. Thank your helper.'**
  String get markedResolved;

  /// No description provided for @thanksSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks sent.'**
  String get thanksSent;

  /// No description provided for @offerToHelp.
  ///
  /// In en, this message translates to:
  /// **'Offer to help'**
  String get offerToHelp;

  /// No description provided for @yourMessage.
  ///
  /// In en, this message translates to:
  /// **'Your message'**
  String get yourMessage;

  /// No description provided for @offerHint.
  ///
  /// In en, this message translates to:
  /// **'When can you help, and what will you bring?'**
  String get offerHint;

  /// No description provided for @offerHelp.
  ///
  /// In en, this message translates to:
  /// **'Your name is shown with your offer. Neighbours can read it.'**
  String get offerHelp;

  /// No description provided for @sendOffer.
  ///
  /// In en, this message translates to:
  /// **'Send offer'**
  String get sendOffer;

  /// No description provided for @offerSent.
  ///
  /// In en, this message translates to:
  /// **'Offer sent.'**
  String get offerSent;

  /// No description provided for @helperChosen.
  ///
  /// In en, this message translates to:
  /// **'{name} chosen. Only they see your address.'**
  String helperChosen(String name);

  /// No description provided for @service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get service;

  /// No description provided for @neighbour.
  ///
  /// In en, this message translates to:
  /// **'Neighbour'**
  String get neighbour;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchTip.
  ///
  /// In en, this message translates to:
  /// **'Try a service, an event, a neighbour or a help request.'**
  String get searchTip;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches for “{query}”. Try a broader word.'**
  String noMatches(String query);

  /// No description provided for @showResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 result} other{Show {count} results}}'**
  String showResults(int count);

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @ratedFour.
  ///
  /// In en, this message translates to:
  /// **'Rated 4 and above'**
  String get ratedFour;

  /// No description provided for @requestThisService.
  ///
  /// In en, this message translates to:
  /// **'Request this service'**
  String get requestThisService;

  /// No description provided for @reviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reviews ({count})'**
  String reviewsTitle(int count);

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get noReviewsYet;

  /// No description provided for @starsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String starsCount(int count);

  /// No description provided for @providerReply.
  ///
  /// In en, this message translates to:
  /// **'Provider reply'**
  String get providerReply;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @replyToReview.
  ///
  /// In en, this message translates to:
  /// **'Reply to review'**
  String get replyToReview;

  /// No description provided for @yourReply.
  ///
  /// In en, this message translates to:
  /// **'Your reply'**
  String get yourReply;

  /// No description provided for @yourReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Thank them and say what you will do next.'**
  String get yourReplyHint;

  /// No description provided for @postReply.
  ///
  /// In en, this message translates to:
  /// **'Post reply'**
  String get postReply;

  /// No description provided for @replyPosted.
  ///
  /// In en, this message translates to:
  /// **'Reply posted.'**
  String get replyPosted;

  /// No description provided for @requestService.
  ///
  /// In en, this message translates to:
  /// **'Request service'**
  String get requestService;

  /// No description provided for @sendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// No description provided for @preferredDate.
  ///
  /// In en, this message translates to:
  /// **'Preferred date'**
  String get preferredDate;

  /// No description provided for @datePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'dd/mm/yyyy'**
  String get datePlaceholder;

  /// No description provided for @preferredTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred time'**
  String get preferredTime;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoon;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @needOptional.
  ///
  /// In en, this message translates to:
  /// **'What do you need? (optional)'**
  String get needOptional;

  /// No description provided for @needOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the job, access, and anything to bring.'**
  String get needOptionalHint;

  /// No description provided for @needOptionalHelp.
  ///
  /// In en, this message translates to:
  /// **'Your neighbourhood is shown. Give the exact address in a message once you agree.'**
  String get needOptionalHelp;

  /// No description provided for @readyToSend.
  ///
  /// In en, this message translates to:
  /// **'Ready to send. The provider replies with a quote.'**
  String get readyToSend;

  /// No description provided for @chooseDateTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and a time to send.'**
  String get chooseDateTime;

  /// No description provided for @requestSentTo.
  ///
  /// In en, this message translates to:
  /// **'Request sent to {name}.'**
  String requestSentTo(String name);

  /// No description provided for @quiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get quiet;

  /// No description provided for @fewAbout.
  ///
  /// In en, this message translates to:
  /// **'A few neighbours about'**
  String get fewAbout;

  /// No description provided for @neighbourly.
  ///
  /// In en, this message translates to:
  /// **'Neighbourly'**
  String get neighbourly;

  /// No description provided for @lively.
  ///
  /// In en, this message translates to:
  /// **'Lively'**
  String get lively;

  /// No description provided for @kmUnit.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get kmUnit;

  /// No description provided for @nearbyCount.
  ///
  /// In en, this message translates to:
  /// **'{mood}: {count} nearby'**
  String nearbyCount(String mood, int count);

  /// No description provided for @dragSun.
  ///
  /// In en, this message translates to:
  /// **'Drag the sun to look further'**
  String get dragSun;

  /// No description provided for @widenRadius.
  ///
  /// In en, this message translates to:
  /// **'Widen your radius'**
  String get widenRadius;

  /// No description provided for @openRequests.
  ///
  /// In en, this message translates to:
  /// **'Open requests'**
  String get openRequests;

  /// No description provided for @nobodyNeedsHelp.
  ///
  /// In en, this message translates to:
  /// **'Nobody needs help now'**
  String get nobodyNeedsHelp;

  /// No description provided for @closestAway.
  ///
  /// In en, this message translates to:
  /// **'Closest is within {km} km'**
  String closestAway(num km);

  /// No description provided for @nextEvent.
  ///
  /// In en, this message translates to:
  /// **'Next event'**
  String get nextEvent;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @tryWiderRadius.
  ///
  /// In en, this message translates to:
  /// **'Try a wider radius'**
  String get tryWiderRadius;

  /// No description provided for @byDistance.
  ///
  /// In en, this message translates to:
  /// **'By distance'**
  String get byDistance;

  /// No description provided for @helpAndEvents.
  ///
  /// In en, this message translates to:
  /// **'Help and events, how far to walk'**
  String get helpAndEvents;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @postBy.
  ///
  /// In en, this message translates to:
  /// **'Post by {name}'**
  String postBy(String name);

  /// No description provided for @savePost.
  ///
  /// In en, this message translates to:
  /// **'Save post'**
  String get savePost;

  /// No description provided for @shareWithNeighbours.
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get shareWithNeighbours;

  /// No description provided for @blockName.
  ///
  /// In en, this message translates to:
  /// **'Block {name}'**
  String blockName(String name);

  /// No description provided for @savedToList.
  ///
  /// In en, this message translates to:
  /// **'Saved. Find it under Profile, Saved posts.'**
  String get savedToList;

  /// No description provided for @unsavePost.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get unsavePost;

  /// No description provided for @postUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved posts.'**
  String get postUnsaved;

  /// No description provided for @savedPosts.
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get savedPosts;

  /// No description provided for @noSavedPosts.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Use the dots on a post to save it.'**
  String get noSavedPosts;

  /// No description provided for @sharedPost.
  ///
  /// In en, this message translates to:
  /// **'{text}\n\nShared from Neighbourly'**
  String sharedPost(String text);

  /// No description provided for @sharedEvent.
  ///
  /// In en, this message translates to:
  /// **'{title}\n{time}, {area}\n\nShared from Neighbourly'**
  String sharedEvent(String title, String time, String area);

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Be the first to reply.'**
  String get noCommentsYet;

  /// No description provided for @addComment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment'**
  String get addComment;

  /// No description provided for @commentPosted.
  ///
  /// In en, this message translates to:
  /// **'Comment posted.'**
  String get commentPosted;

  /// No description provided for @statusRecorded.
  ///
  /// In en, this message translates to:
  /// **'Status changes are recorded with time and who made them.'**
  String get statusRecorded;

  /// No description provided for @orderRequestedNote.
  ///
  /// In en, this message translates to:
  /// **'Request sent. {name} will accept it or send a quote.'**
  String orderRequestedNote(String name);

  /// No description provided for @orderQuotedNote.
  ///
  /// In en, this message translates to:
  /// **'Quote: **{amount}**. Valid until {date}. Review it before you accept.'**
  String orderQuotedNote(String amount, String date);

  /// No description provided for @orderAcceptedNote.
  ///
  /// In en, this message translates to:
  /// **'Agreed for **{amount}**. Pick a date that suits you.'**
  String orderAcceptedNote(String amount);

  /// No description provided for @orderScheduledNote.
  ///
  /// In en, this message translates to:
  /// **'Booked for {when}. Send the exact address in a message.'**
  String orderScheduledNote(String when);

  /// No description provided for @orderInProgressNote.
  ///
  /// In en, this message translates to:
  /// **'The work has started. Confirm when it is done.'**
  String get orderInProgressNote;

  /// No description provided for @orderCompletedNote.
  ///
  /// In en, this message translates to:
  /// **'The work is done. Pay {name} directly, then leave a review.'**
  String orderCompletedNote(String name);

  /// No description provided for @orderReviewedNote.
  ///
  /// In en, this message translates to:
  /// **'Thanks for reviewing. Your feedback helps neighbours choose well.'**
  String get orderReviewedNote;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// No description provided for @reviewQuote.
  ///
  /// In en, this message translates to:
  /// **'Review quote'**
  String get reviewQuote;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @workStarted.
  ///
  /// In en, this message translates to:
  /// **'Work started.'**
  String get workStarted;

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @confirmCompleted.
  ///
  /// In en, this message translates to:
  /// **'Confirm completed'**
  String get confirmCompleted;

  /// No description provided for @thanksConfirming.
  ///
  /// In en, this message translates to:
  /// **'Marked as completed.'**
  String get thanksConfirming;

  /// No description provided for @leaveReview.
  ///
  /// In en, this message translates to:
  /// **'Leave a review'**
  String get leaveReview;

  /// No description provided for @requestAgain.
  ///
  /// In en, this message translates to:
  /// **'Request again'**
  String get requestAgain;

  /// No description provided for @quotation.
  ///
  /// In en, this message translates to:
  /// **'Quotation'**
  String get quotation;

  /// No description provided for @quotationTerms.
  ///
  /// In en, this message translates to:
  /// **'You pay {name} directly. Valid until {date}.'**
  String quotationTerms(String name, String date);

  /// No description provided for @acceptAmount.
  ///
  /// In en, this message translates to:
  /// **'Accept {amount}'**
  String acceptAmount(String amount);

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @quoteAccepted.
  ///
  /// In en, this message translates to:
  /// **'Quote accepted. Next: pick a date.'**
  String get quoteAccepted;

  /// No description provided for @declineQuoteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Decline this quote?'**
  String get declineQuoteQuestion;

  /// No description provided for @declineQuoteNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is told. You can request again later.'**
  String declineQuoteNote(String name);

  /// No description provided for @reasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// No description provided for @reasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. the price is higher than I expected'**
  String get reasonHint;

  /// No description provided for @declineQuote.
  ///
  /// In en, this message translates to:
  /// **'Decline quote'**
  String get declineQuote;

  /// No description provided for @keepQuote.
  ///
  /// In en, this message translates to:
  /// **'Keep quote'**
  String get keepQuote;

  /// No description provided for @quoteDeclined.
  ///
  /// In en, this message translates to:
  /// **'Quote declined.'**
  String get quoteDeclined;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @confirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get confirmBooking;

  /// No description provided for @bookedToast.
  ///
  /// In en, this message translates to:
  /// **'Booked for {when}.'**
  String bookedToast(String when);

  /// No description provided for @cancelBookingQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking for {when}?'**
  String cancelBookingQuestion(String when);

  /// No description provided for @cancelRequestQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get cancelRequestQuestion;

  /// No description provided for @cancelBookingNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is told. Nothing was paid through the app.'**
  String cancelBookingNote(String name);

  /// No description provided for @cancelRequestNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is told. Nothing was paid through the app.'**
  String cancelRequestNote(String name);

  /// No description provided for @keepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get keepBooking;

  /// No description provided for @keepRequest.
  ///
  /// In en, this message translates to:
  /// **'Keep request'**
  String get keepRequest;

  /// No description provided for @needStars.
  ///
  /// In en, this message translates to:
  /// **'a star rating'**
  String get needStars;

  /// No description provided for @completedSuffix.
  ///
  /// In en, this message translates to:
  /// **'{name} · completed'**
  String completedSuffix(String name);

  /// No description provided for @yourRating.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get yourRating;

  /// No description provided for @tapStar.
  ///
  /// In en, this message translates to:
  /// **'Tap a star. Ratings are shown on the provider’s profile.'**
  String get tapStar;

  /// No description provided for @ratingWord.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 5 · {word}'**
  String ratingWord(int stars, String word);

  /// No description provided for @writtenReview.
  ///
  /// In en, this message translates to:
  /// **'Written review'**
  String get writtenReview;

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'What went well? What would help the next neighbour?'**
  String get reviewHint;

  /// No description provided for @reviewHelp.
  ///
  /// In en, this message translates to:
  /// **'At least 20 characters. Be specific and fair.'**
  String get reviewHelp;

  /// No description provided for @hireAgain.
  ///
  /// In en, this message translates to:
  /// **'Would you hire again? (optional)'**
  String get hireAgain;

  /// No description provided for @publishReview.
  ///
  /// In en, this message translates to:
  /// **'Publish review'**
  String get publishReview;

  /// No description provided for @reviewPublished.
  ///
  /// In en, this message translates to:
  /// **'Review published. Thank you for helping neighbours choose well.'**
  String get reviewPublished;

  /// No description provided for @reviewEditNote.
  ///
  /// In en, this message translates to:
  /// **'A review cannot be changed later. {name} can answer it once.'**
  String reviewEditNote(String name);

  /// No description provided for @provider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get provider;

  /// No description provided for @newListing.
  ///
  /// In en, this message translates to:
  /// **'+ New listing'**
  String get newListing;

  /// No description provided for @ratingReviews.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{rating} · 1 review} other{{rating} · {count} reviews}}'**
  String ratingReviews(int count, num rating);

  /// No description provided for @availability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get availability;

  /// No description provided for @listings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get listings;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @noOpenRequestsNow.
  ///
  /// In en, this message translates to:
  /// **'No open requests right now.'**
  String get noOpenRequestsNow;

  /// No description provided for @listingsTip.
  ///
  /// In en, this message translates to:
  /// **'Services with clear photos and prices get more requests.'**
  String get listingsTip;

  /// No description provided for @listingActive.
  ///
  /// In en, this message translates to:
  /// **'Listing active: {title}'**
  String listingActive(String title);

  /// No description provided for @listingVisible.
  ///
  /// In en, this message translates to:
  /// **'Listing is visible in Explore.'**
  String get listingVisible;

  /// No description provided for @listingHidden.
  ///
  /// In en, this message translates to:
  /// **'Listing hidden. Existing orders are not affected.'**
  String get listingHidden;

  /// No description provided for @requestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request} other{{count} requests}}'**
  String requestsCount(int count);

  /// No description provided for @visibleInExplore.
  ///
  /// In en, this message translates to:
  /// **'Visible in Explore'**
  String get visibleInExplore;

  /// No description provided for @hiddenFromExplore.
  ///
  /// In en, this message translates to:
  /// **'Hidden from Explore'**
  String get hiddenFromExplore;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @copyOf.
  ///
  /// In en, this message translates to:
  /// **'{title} (copy)'**
  String copyOf(String title);

  /// No description provided for @copyCreated.
  ///
  /// In en, this message translates to:
  /// **'Copy created as a hidden draft.'**
  String get copyCreated;

  /// No description provided for @requestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Request declined.'**
  String get requestDeclined;

  /// No description provided for @sendQuote.
  ///
  /// In en, this message translates to:
  /// **'Send quote'**
  String get sendQuote;

  /// No description provided for @sendAQuote.
  ///
  /// In en, this message translates to:
  /// **'Send a quote'**
  String get sendAQuote;

  /// No description provided for @quoteFor.
  ///
  /// In en, this message translates to:
  /// **'Quote for {title}. {name} can accept or decline it.'**
  String quoteFor(String title, String name);

  /// No description provided for @fixedPricePkr.
  ///
  /// In en, this message translates to:
  /// **'Fixed price (PKR)'**
  String get fixedPricePkr;

  /// No description provided for @quoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 4500'**
  String get quoteHint;

  /// No description provided for @includedOptional.
  ///
  /// In en, this message translates to:
  /// **'What is included (optional)'**
  String get includedOptional;

  /// No description provided for @includedHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. labour, parts up to {parts}'**
  String includedHint(String parts);

  /// No description provided for @quoteSent.
  ///
  /// In en, this message translates to:
  /// **'Quote of {amount} sent.'**
  String quoteSent(String amount);

  /// No description provided for @saveAvailability.
  ///
  /// In en, this message translates to:
  /// **'Save availability'**
  String get saveAvailability;

  /// No description provided for @availabilitySaved.
  ///
  /// In en, this message translates to:
  /// **'Availability saved. Customers see your open days.'**
  String get availabilitySaved;

  /// No description provided for @availabilityLead.
  ///
  /// In en, this message translates to:
  /// **'Days you take bookings. Customers only see open days.'**
  String get availabilityLead;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;

  /// No description provided for @coverage.
  ///
  /// In en, this message translates to:
  /// **'Coverage'**
  String get coverage;

  /// No description provided for @coverageNote.
  ///
  /// In en, this message translates to:
  /// **'Each service has its own radius. Edit the service to change it.'**
  String get coverageNote;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @activeOrders.
  ///
  /// In en, this message translates to:
  /// **'Active orders'**
  String get activeOrders;

  /// No description provided for @radius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get radius;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @notifyReplies.
  ///
  /// In en, this message translates to:
  /// **'Show new comments in Activity'**
  String get notifyReplies;

  /// No description provided for @showMyEvents.
  ///
  /// In en, this message translates to:
  /// **'Show my events to neighbours'**
  String get showMyEvents;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get myOrders;

  /// No description provided for @activeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeCount(int count);

  /// No description provided for @providerDashboard.
  ///
  /// In en, this message translates to:
  /// **'Provider dashboard'**
  String get providerDashboard;

  /// No description provided for @listingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 listing} other{{count} listings}}'**
  String listingsCount(int count);

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationSettings;

  /// No description provided for @blockedPeople.
  ///
  /// In en, this message translates to:
  /// **'Blocked and muted'**
  String get blockedPeople;

  /// No description provided for @muted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get muted;

  /// No description provided for @nobodyMuted.
  ///
  /// In en, this message translates to:
  /// **'You have not muted anyone.'**
  String get nobodyMuted;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @unmutedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer muted.'**
  String unmutedToast(String name);

  /// No description provided for @newsKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, post{Posts} help{Help requests} event{Events} other{Orders}}'**
  String newsKind(String kind);

  /// No description provided for @newsNote.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, post{New comments} help{Offers, being chosen, thanks} event{People joining, changes, free places, questions} other{Requests, quotes, bookings, reviews}}'**
  String newsNote(String kind);

  /// No description provided for @dataAndAccount.
  ///
  /// In en, this message translates to:
  /// **'Data and account'**
  String get dataAndAccount;

  /// No description provided for @replayTour.
  ///
  /// In en, this message translates to:
  /// **'Replay welcome tour'**
  String get replayTour;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out. See you soon.'**
  String get signedOut;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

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

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @notificationSettingsLead.
  ///
  /// In en, this message translates to:
  /// **'Choose what shows up in Activity. Messages always arrive.'**
  String get notificationSettingsLead;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @bioHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown on your profile.'**
  String get bioHelp;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @showFullName.
  ///
  /// In en, this message translates to:
  /// **'Show my full name'**
  String get showFullName;

  /// No description provided for @neighboursSee.
  ///
  /// In en, this message translates to:
  /// **'Neighbours see “{name}”.'**
  String neighboursSee(String name);

  /// No description provided for @showRating.
  ///
  /// In en, this message translates to:
  /// **'Show my rating on my public profile'**
  String get showRating;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @inAppMessages.
  ///
  /// In en, this message translates to:
  /// **'In-app messages'**
  String get inAppMessages;

  /// No description provided for @alwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get alwaysOn;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @phoneNote.
  ///
  /// In en, this message translates to:
  /// **'Your phone number is never shown publicly.'**
  String get phoneNote;

  /// No description provided for @unblockQuestion.
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}?'**
  String unblockQuestion(String name);

  /// No description provided for @unblockNote.
  ///
  /// In en, this message translates to:
  /// **'{name} can message you again, and their posts return to your feed.'**
  String unblockNote(String name);

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @unblockedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} unblocked.'**
  String unblockedToast(String name);

  /// No description provided for @nobodyBlocked.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get nobodyBlocked;

  /// No description provided for @blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blocked;

  /// No description provided for @exportQuestion.
  ///
  /// In en, this message translates to:
  /// **'Get a copy of your data?'**
  String get exportQuestion;

  /// No description provided for @exportNote.
  ///
  /// In en, this message translates to:
  /// **'You get one ZIP file and choose where to save it. It holds your private messages and saved area, so keep it somewhere safe.'**
  String get exportNote;

  /// No description provided for @exportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Get my copy'**
  String get exportConfirm;

  /// No description provided for @exportBusy.
  ///
  /// In en, this message translates to:
  /// **'Preparing your copy…'**
  String get exportBusy;

  /// No description provided for @downloadData.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get downloadData;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @exportFootnote.
  ///
  /// In en, this message translates to:
  /// **'The copy includes your profile and settings, everything you shared, your messages and your photos.'**
  String get exportFootnote;

  /// No description provided for @deleteMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteMyAccount;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @deletedTitle.
  ///
  /// In en, this message translates to:
  /// **'What is deleted'**
  String get deletedTitle;

  /// No description provided for @deletedText.
  ///
  /// In en, this message translates to:
  /// **'Your profile and everything you shared: posts, comments, photos, requests, offers and events. Your conversations disappear for the other person too. People going to your events are not told, so cancel those first. This happens at once and can’t be undone.'**
  String get deletedText;

  /// No description provided for @keptTitle.
  ///
  /// In en, this message translates to:
  /// **'What is kept'**
  String get keptTitle;

  /// No description provided for @keptText.
  ///
  /// In en, this message translates to:
  /// **'Reports you sent to moderators, without your name.'**
  String get keptText;

  /// Typed out letter by letter on the welcome screen.
  ///
  /// In en, this message translates to:
  /// **'Your Neighbourhood. Your Community. Your Opportunities.'**
  String get welcomeHeadline;

  /// No description provided for @wrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'That email and password do not match an account.'**
  String get wrongCredentials;

  /// No description provided for @emailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Verify your email first.'**
  String get emailNotConfirmed;

  /// No description provided for @emailTaken.
  ///
  /// In en, this message translates to:
  /// **'An account already uses this email. Sign in instead.'**
  String get emailTaken;

  /// No description provided for @samePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password you have not used on this account.'**
  String get samePassword;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get tooManyAttempts;

  /// No description provided for @couldNotConnect.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet and try again.'**
  String get couldNotConnect;

  /// No description provided for @tooManyChats.
  ///
  /// In en, this message translates to:
  /// **'You have contacted 10 new people in 24 hours. Try again later.'**
  String get tooManyChats;

  /// No description provided for @tooManyMoves.
  ///
  /// In en, this message translates to:
  /// **'You have changed your area 5 times in 24 hours. Try again later.'**
  String get tooManyMoves;

  /// No description provided for @accountSuspended.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended, so you can’t share, join or order anything.'**
  String get accountSuspended;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get somethingWentWrong;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Sign in again.'**
  String get sessionEnded;

  /// No description provided for @muteFor.
  ///
  /// In en, this message translates to:
  /// **'{duration, select, h8{8 hours} h24{24 hours} other{Until I turn it back on}}'**
  String muteFor(String duration);

  /// No description provided for @mutedToast.
  ///
  /// In en, this message translates to:
  /// **'{duration, select, h8{Muted {name} for 8 hours.} h24{Muted {name} for 24 hours.} other{Muted {name} until you turn it back on.}}'**
  String mutedToast(String duration, String name);

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @newPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get newPost;

  /// No description provided for @createEvent.
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get createEvent;

  /// No description provided for @rsvpJoined.
  ///
  /// In en, this message translates to:
  /// **'You are going.'**
  String get rsvpJoined;

  /// An event with no places left.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get full;

  /// No description provided for @spotsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String spotsLeft(int count);

  /// No description provided for @limitOf.
  ///
  /// In en, this message translates to:
  /// **'limit {count}'**
  String limitOf(int count);

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String kmAway(num km);

  /// A distance without its unit.
  ///
  /// In en, this message translates to:
  /// **'{km}'**
  String kmNumber(num km);

  /// No description provided for @responsesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 response} other{{count} responses}}'**
  String responsesCount(int count);

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {year}'**
  String memberSince(int year);

  /// No description provided for @thankName.
  ///
  /// In en, this message translates to:
  /// **'Thank {name}'**
  String thankName(String name);

  /// No description provided for @commentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String commentsCount(int count);

  /// No description provided for @morePostOptions.
  ///
  /// In en, this message translates to:
  /// **'More options for {name}\'s post'**
  String morePostOptions(String name);

  /// A post, as a noun.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postNoun;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @bookingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get bookingCancelled;

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get requestCancelled;

  /// No description provided for @ratingPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get ratingPoor;

  /// No description provided for @ratingFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get ratingFair;

  /// No description provided for @ratingGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get ratingGood;

  /// No description provided for @ratingVeryGood.
  ///
  /// In en, this message translates to:
  /// **'Very good'**
  String get ratingVeryGood;

  /// No description provided for @ratingExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get ratingExcellent;

  /// No description provided for @needReviewText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more character of review} other{{count} more characters of review}}'**
  String needReviewText(int count);

  /// No description provided for @toPublishOne.
  ///
  /// In en, this message translates to:
  /// **'To publish, add {item}.'**
  String toPublishOne(String item);

  /// No description provided for @toPublishTwo.
  ///
  /// In en, this message translates to:
  /// **'To publish, add {first} and {second}.'**
  String toPublishTwo(String first, String second);

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @typeToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type {word} to confirm'**
  String typeToConfirm(String word);

  /// The word typed to confirm deleting the account.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteWord;

  /// Money. All prices are in Pakistani rupees.
  ///
  /// In en, this message translates to:
  /// **'Rs {amount}'**
  String pkr(num amount);

  /// Like Sat 3 Jan. Override the format per language.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String dayText(DateTime date);

  /// Like Sat.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String weekday(DateTime date);

  /// Like Sat 7:05 am. A 24-hour language can use the format EEE H:mm and leave out the period.
  ///
  /// In en, this message translates to:
  /// **'{time} {period, select, am{am} other{pm}}'**
  String eventTimeParts(DateTime time, String period);

  /// No description provided for @catTools.
  ///
  /// In en, this message translates to:
  /// **'Tools & DIY'**
  String get catTools;

  /// No description provided for @catMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving help'**
  String get catMoving;

  /// No description provided for @catPlantsPets.
  ///
  /// In en, this message translates to:
  /// **'Plants & pets'**
  String get catPlantsPets;

  /// No description provided for @catRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get catRecommendations;

  /// No description provided for @catHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household help'**
  String get catHousehold;

  /// No description provided for @catElectrician.
  ///
  /// In en, this message translates to:
  /// **'Electrician'**
  String get catElectrician;

  /// No description provided for @catPlumber.
  ///
  /// In en, this message translates to:
  /// **'Plumber'**
  String get catPlumber;

  /// No description provided for @catTutor.
  ///
  /// In en, this message translates to:
  /// **'Home tutor'**
  String get catTutor;

  /// No description provided for @catMechanic.
  ///
  /// In en, this message translates to:
  /// **'Mechanic'**
  String get catMechanic;

  /// No description provided for @catChef.
  ///
  /// In en, this message translates to:
  /// **'Home chef'**
  String get catChef;

  /// No description provided for @catCleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get catCleaning;

  /// No description provided for @catBeautician.
  ///
  /// In en, this message translates to:
  /// **'Beautician'**
  String get catBeautician;

  /// No description provided for @catFreelancer.
  ///
  /// In en, this message translates to:
  /// **'Freelancer / design'**
  String get catFreelancer;

  /// No description provided for @priceAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get priceAny;

  /// No description provided for @priceFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get priceFixed;

  /// No description provided for @priceQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get priceQuote;

  /// No description provided for @priceOnRequest.
  ///
  /// In en, this message translates to:
  /// **'Quote on request'**
  String get priceOnRequest;

  /// No description provided for @offerOffered.
  ///
  /// In en, this message translates to:
  /// **'Offered'**
  String get offerOffered;

  /// No description provided for @offerAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get offerAccepted;

  /// No description provided for @offerClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get offerClosed;

  /// No description provided for @orderRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get orderRequested;

  /// No description provided for @orderQuoted.
  ///
  /// In en, this message translates to:
  /// **'Quoted'**
  String get orderQuoted;

  /// No description provided for @orderAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get orderAccepted;

  /// No description provided for @orderScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get orderScheduled;

  /// No description provided for @orderInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get orderInProgress;

  /// No description provided for @orderCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get orderCompleted;

  /// No description provided for @orderReviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get orderReviewed;

  /// No description provided for @orderDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get orderDeclined;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderCancelled;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date.'**
  String get upToDate;

  /// No description provided for @noPostsWithin.
  ///
  /// In en, this message translates to:
  /// **'No posts within {km} km yet.'**
  String noPostsWithin(num km);

  /// No description provided for @postsNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load posts.'**
  String get postsNotLoaded;

  /// No description provided for @commentsNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load comments.'**
  String get commentsNotLoaded;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String minutesAgo(int n);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String hoursAgo(int n);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} d ago'**
  String daysAgo(int n);

  /// No description provided for @edited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get edited;

  /// No description provided for @editPost.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get editPost;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deletePostQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get deletePostQuestion;

  /// No description provided for @deletePostNote.
  ///
  /// In en, this message translates to:
  /// **'Comments will be removed too.'**
  String get deletePostNote;

  /// No description provided for @postSaved.
  ///
  /// In en, this message translates to:
  /// **'Post saved.'**
  String get postSaved;

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted.'**
  String get postDeleted;

  /// No description provided for @deleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get deleteComment;

  /// No description provided for @needArea.
  ///
  /// In en, this message translates to:
  /// **'area'**
  String get needArea;

  /// No description provided for @areaNeeded.
  ///
  /// In en, this message translates to:
  /// **'Share your area to see and write posts nearby. Neighbours only see distances, never where you are.'**
  String get areaNeeded;

  /// No description provided for @shareArea.
  ///
  /// In en, this message translates to:
  /// **'Share my area'**
  String get shareArea;

  /// No description provided for @updateArea.
  ///
  /// In en, this message translates to:
  /// **'Update to where I am now'**
  String get updateArea;

  /// No description provided for @areaSaved.
  ///
  /// In en, this message translates to:
  /// **'Area saved. Neighbours only see distances.'**
  String get areaSaved;

  /// No description provided for @areaOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off. Turn it on in your phone’s settings and try again.'**
  String get areaOff;

  /// No description provided for @areaDenied.
  ///
  /// In en, this message translates to:
  /// **'Neighbourly may not use your location. Allow it in your phone’s settings.'**
  String get areaDenied;

  /// No description provided for @areaNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t find your area. Try again.'**
  String get areaNotFound;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get choosePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @photoNotRead.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t read that photo. Try another one.'**
  String get photoNotRead;

  /// No description provided for @photoOf.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} of {count}'**
  String photoOf(int number, int count);

  /// No description provided for @photoBy.
  ///
  /// In en, this message translates to:
  /// **'Photo shared by {name}'**
  String photoBy(String name);

  /// No description provided for @coverOptional.
  ///
  /// In en, this message translates to:
  /// **'Cover photo (optional)'**
  String get coverOptional;

  /// No description provided for @exactAddressOptional.
  ///
  /// In en, this message translates to:
  /// **'Exact address (optional)'**
  String get exactAddressOptional;

  /// No description provided for @messageAttendeesHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown in the event’s discussion, for everyone who can see the event.'**
  String get messageAttendeesHelp;

  /// No description provided for @postToDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Post to discussion'**
  String get postToDiscussion;

  /// No description provided for @postedToDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Posted to the discussion.'**
  String get postedToDiscussion;

  /// No description provided for @chooseNameQuestion.
  ///
  /// In en, this message translates to:
  /// **'Choose {name}?'**
  String chooseNameQuestion(String name);

  /// No description provided for @chooseNameNote.
  ///
  /// In en, this message translates to:
  /// **'Other offers close. Only {name} sees the address, until you mark this resolved.'**
  String chooseNameNote(String name);

  /// No description provided for @helperChosenPlain.
  ///
  /// In en, this message translates to:
  /// **'{name} chosen.'**
  String helperChosenPlain(String name);

  /// No description provided for @youWereChosen.
  ///
  /// In en, this message translates to:
  /// **'{name} chose you to help.'**
  String youWereChosen(String name);

  /// No description provided for @youWereChosenAt.
  ///
  /// In en, this message translates to:
  /// **'{name} chose you to help. Address: {address}'**
  String youWereChosenAt(String name, String address);

  /// No description provided for @markedResolvedPlain.
  ///
  /// In en, this message translates to:
  /// **'Marked resolved.'**
  String get markedResolvedPlain;

  /// No description provided for @withdrawOffer.
  ///
  /// In en, this message translates to:
  /// **'Take back my offer'**
  String get withdrawOffer;

  /// No description provided for @withdrawOfferQuestion.
  ///
  /// In en, this message translates to:
  /// **'Take back your offer?'**
  String get withdrawOfferQuestion;

  /// No description provided for @withdrawOfferNote.
  ///
  /// In en, this message translates to:
  /// **'If you were chosen, the request opens to others again.'**
  String get withdrawOfferNote;

  /// No description provided for @offerWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Offer taken back.'**
  String get offerWithdrawn;

  /// No description provided for @deleteRequest.
  ///
  /// In en, this message translates to:
  /// **'Delete request'**
  String get deleteRequest;

  /// No description provided for @deleteRequestQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this request?'**
  String get deleteRequestQuestion;

  /// No description provided for @deleteRequestNote.
  ///
  /// In en, this message translates to:
  /// **'The offers will be removed too.'**
  String get deleteRequestNote;

  /// No description provided for @requestDeleted.
  ///
  /// In en, this message translates to:
  /// **'Request deleted.'**
  String get requestDeleted;

  /// No description provided for @responsesNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load the responses.'**
  String get responsesNotLoaded;

  /// No description provided for @listNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load this list.'**
  String get listNotLoaded;

  /// No description provided for @noLongerThere.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available.'**
  String get noLongerThere;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @eventStarted.
  ///
  /// In en, this message translates to:
  /// **'This event has started'**
  String get eventStarted;

  /// No description provided for @hosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get hosting;

  /// No description provided for @noEventsWithin.
  ///
  /// In en, this message translates to:
  /// **'No events within {km} km yet.'**
  String noEventsWithin(int km);

  /// No description provided for @areaNeededNearby.
  ///
  /// In en, this message translates to:
  /// **'Share your area to see what is nearby. Neighbours only see distances, never where you are.'**
  String get areaNeededNearby;

  /// No description provided for @toSaveAdd.
  ///
  /// In en, this message translates to:
  /// **'To save, still add: {items}.'**
  String toSaveAdd(String items);

  /// Like Sat 3 Jan, 7:05 am.
  ///
  /// In en, this message translates to:
  /// **'{time} {period, select, am{am} other{pm}}'**
  String dayTimeParts(DateTime time, String period);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @messageRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get messageRead;

  /// No description provided for @messageSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messageSent;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @loadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get loadEarlier;

  /// No description provided for @messagesNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load the messages.'**
  String get messagesNotLoaded;

  /// No description provided for @noConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet.'**
  String get noConversations;

  /// No description provided for @noConversationsNote.
  ///
  /// In en, this message translates to:
  /// **'Write to a neighbour from their post, request or event.'**
  String get noConversationsNote;

  /// No description provided for @findNeighbours.
  ///
  /// In en, this message translates to:
  /// **'Find neighbours'**
  String get findNeighbours;

  /// No description provided for @noNeighboursNote.
  ///
  /// In en, this message translates to:
  /// **'Neighbours show up here when they share a post, a request or an event.'**
  String get noNeighboursNote;

  /// No description provided for @messageName.
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String messageName(String name);

  /// No description provided for @firstMessage.
  ///
  /// In en, this message translates to:
  /// **'Write the first message to {name}.'**
  String firstMessage(String name);

  /// No description provided for @messageNotSent.
  ///
  /// In en, this message translates to:
  /// **'Your message to {name} was not sent.'**
  String messageNotSent(String name);

  /// No description provided for @via.
  ///
  /// In en, this message translates to:
  /// **'Via “{title}”'**
  String via(String title);

  /// No description provided for @noNeighboursWithin.
  ///
  /// In en, this message translates to:
  /// **'No neighbours within {km} km yet.'**
  String noNeighboursWithin(int km);

  /// Like 7:05 am.
  ///
  /// In en, this message translates to:
  /// **'{time} {period, select, am{am} other{pm}}'**
  String clockParts(DateTime time, String period);

  /// No description provided for @priceChanged.
  ///
  /// In en, this message translates to:
  /// **'The price has changed. Check it, then send again.'**
  String get priceChanged;

  /// No description provided for @changedMeanwhile.
  ///
  /// In en, this message translates to:
  /// **'This has changed in the meantime. Take another look.'**
  String get changedMeanwhile;

  /// No description provided for @closeOrdersFirst.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel your open orders first.'**
  String get closeOrdersFirst;

  /// No description provided for @serviceSaved.
  ///
  /// In en, this message translates to:
  /// **'Service saved.'**
  String get serviceSaved;

  /// No description provided for @serviceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Service deleted.'**
  String get serviceDeleted;

  /// No description provided for @deleteService.
  ///
  /// In en, this message translates to:
  /// **'Delete service'**
  String get deleteService;

  /// No description provided for @deleteServiceQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteServiceQuestion(String title);

  /// No description provided for @deleteServiceNote.
  ///
  /// In en, this message translates to:
  /// **'Orders that were made stay as they are.'**
  String get deleteServiceNote;

  /// No description provided for @noServicesYet.
  ///
  /// In en, this message translates to:
  /// **'You offer no services yet.'**
  String get noServicesYet;

  /// No description provided for @noServicesYetNote.
  ///
  /// In en, this message translates to:
  /// **'List what you do, and neighbours can request it.'**
  String get noServicesYetNote;

  /// No description provided for @worksOn.
  ///
  /// In en, this message translates to:
  /// **'Takes bookings: {days}'**
  String worksOn(String days);

  /// No description provided for @noBookings.
  ///
  /// In en, this message translates to:
  /// **'Takes no bookings at the moment.'**
  String get noBookings;

  /// No description provided for @openDay.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openDay;

  /// No description provided for @orderSection.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderSection;

  /// No description provided for @ordersSelling.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get ordersSelling;

  /// No description provided for @openOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openOrdersTitle;

  /// No description provided for @closedOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedOrdersTitle;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet.'**
  String get noOrdersYet;

  /// No description provided for @noOrdersYetNote.
  ///
  /// In en, this message translates to:
  /// **'Services you request show up here.'**
  String get noOrdersYetNote;

  /// No description provided for @findServices.
  ///
  /// In en, this message translates to:
  /// **'Find services'**
  String get findServices;

  /// No description provided for @orderRequestedSelling.
  ///
  /// In en, this message translates to:
  /// **'{name} asks for this. Send a quote or decline.'**
  String orderRequestedSelling(String name);

  /// No description provided for @orderFixedSelling.
  ///
  /// In en, this message translates to:
  /// **'{name} asks for this at your price of **{amount}**.'**
  String orderFixedSelling(String name, String amount);

  /// No description provided for @orderQuotedSelling.
  ///
  /// In en, this message translates to:
  /// **'You quoted **{amount}**. Waiting for {name} to answer.'**
  String orderQuotedSelling(String amount, String name);

  /// No description provided for @orderQuoteOver.
  ///
  /// In en, this message translates to:
  /// **'This quote has expired. Cancel it and request the service again.'**
  String get orderQuoteOver;

  /// No description provided for @orderQuoteOverSelling.
  ///
  /// In en, this message translates to:
  /// **'Your quote has expired.'**
  String get orderQuoteOverSelling;

  /// No description provided for @orderAcceptedSelling.
  ///
  /// In en, this message translates to:
  /// **'Agreed for **{amount}**. Waiting for {name} to pick a date.'**
  String orderAcceptedSelling(String amount, String name);

  /// No description provided for @orderScheduledSelling.
  ///
  /// In en, this message translates to:
  /// **'Booked for {when}. Say so when you start, from 12 hours before.'**
  String orderScheduledSelling(String when);

  /// No description provided for @orderInProgressSelling.
  ///
  /// In en, this message translates to:
  /// **'The work has started. Mark it completed when you are done.'**
  String get orderInProgressSelling;

  /// No description provided for @orderCompletedSelling.
  ///
  /// In en, this message translates to:
  /// **'The work is done. {name} can now leave a review.'**
  String orderCompletedSelling(String name);

  /// No description provided for @orderReviewedSelling.
  ///
  /// In en, this message translates to:
  /// **'{name} reviewed your work.'**
  String orderReviewedSelling(String name);

  /// No description provided for @orderDeclinedYou.
  ///
  /// In en, this message translates to:
  /// **'You declined.'**
  String get orderDeclinedYou;

  /// No description provided for @orderDeclinedThem.
  ///
  /// In en, this message translates to:
  /// **'{name} declined.'**
  String orderDeclinedThem(String name);

  /// No description provided for @orderCancelledYou.
  ///
  /// In en, this message translates to:
  /// **'You cancelled.'**
  String get orderCancelledYou;

  /// No description provided for @orderCancelledThem.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled.'**
  String orderCancelledThem(String name);

  /// No description provided for @orderReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: “{reason}”.'**
  String orderReason(String reason);

  /// No description provided for @acceptFor.
  ///
  /// In en, this message translates to:
  /// **'Accept for {amount}'**
  String acceptFor(String amount);

  /// No description provided for @orderAcceptedToast.
  ///
  /// In en, this message translates to:
  /// **'Accepted. {name} picks a date now.'**
  String orderAcceptedToast(String name);

  /// No description provided for @changeQuote.
  ///
  /// In en, this message translates to:
  /// **'Change quote'**
  String get changeQuote;

  /// No description provided for @withdrawQuote.
  ///
  /// In en, this message translates to:
  /// **'Withdraw quote'**
  String get withdrawQuote;

  /// No description provided for @startWork.
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get startWork;

  /// No description provided for @markCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get markCompleted;

  /// No description provided for @declineRequestQuestion.
  ///
  /// In en, this message translates to:
  /// **'Decline this request?'**
  String get declineRequestQuestion;

  /// No description provided for @declineRequest.
  ///
  /// In en, this message translates to:
  /// **'Decline request'**
  String get declineRequest;

  /// No description provided for @declineRequestNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is told.'**
  String declineRequestNote(String name);

  /// No description provided for @orderIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included: {title}'**
  String orderIncluded(String title);

  /// No description provided for @yourReview.
  ///
  /// In en, this message translates to:
  /// **'Your review'**
  String get yourReview;

  /// No description provided for @reviewFrom.
  ///
  /// In en, this message translates to:
  /// **'Review from {name}'**
  String reviewFrom(String name);

  /// No description provided for @activityOrderRequested.
  ///
  /// In en, this message translates to:
  /// **'{name} requested “{title}”.'**
  String activityOrderRequested(String name, String title);

  /// No description provided for @activityOrderQuoted.
  ///
  /// In en, this message translates to:
  /// **'{name} sent you a quote for “{title}”.'**
  String activityOrderQuoted(String name, String title);

  /// No description provided for @activityOrderAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your quote for “{title}”.'**
  String activityOrderAccepted(String name, String title);

  /// No description provided for @activityOrderAcceptedRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your request for “{title}”.'**
  String activityOrderAcceptedRequest(String name, String title);

  /// No description provided for @activityOrderDeclined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined your quote for “{title}”.'**
  String activityOrderDeclined(String name, String title);

  /// No description provided for @activityOrderDeclinedRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} declined your request for “{title}”.'**
  String activityOrderDeclinedRequest(String name, String title);

  /// No description provided for @activityOrderCancelled.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled “{title}”.'**
  String activityOrderCancelled(String name, String title);

  /// No description provided for @activityOrderScheduled.
  ///
  /// In en, this message translates to:
  /// **'{name} booked a date for “{title}”.'**
  String activityOrderScheduled(String name, String title);

  /// No description provided for @activityOrderStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} started work on “{title}”.'**
  String activityOrderStarted(String name, String title);

  /// No description provided for @activityOrderCompleted.
  ///
  /// In en, this message translates to:
  /// **'{name} marked “{title}” as completed.'**
  String activityOrderCompleted(String name, String title);

  /// No description provided for @activityOrderReviewed.
  ///
  /// In en, this message translates to:
  /// **'{name} reviewed “{title}”.'**
  String activityOrderReviewed(String name, String title);

  /// No description provided for @activityOrderReplied.
  ///
  /// In en, this message translates to:
  /// **'{name} answered your review of “{title}”.'**
  String activityOrderReplied(String name, String title);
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
