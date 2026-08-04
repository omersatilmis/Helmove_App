import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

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
    Locale('tr'),
  ];

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appExperience.
  ///
  /// In en, this message translates to:
  /// **'App Experience'**
  String get appExperience;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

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

  /// No description provided for @addPost.
  ///
  /// In en, this message translates to:
  /// **'Add Post'**
  String get addPost;

  /// No description provided for @cameraError.
  ///
  /// In en, this message translates to:
  /// **'Error accessing camera'**
  String get cameraError;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @continueText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueText;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Login to start riding.'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters required'**
  String get passwordTooShort;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember Me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @preAuthWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'How about exploring the world?'**
  String get preAuthWelcomeTitle;

  /// No description provided for @preAuthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find your friends, connect, and taste freedom'**
  String get preAuthSubtitle;

  /// No description provided for @preAuthSocialDivider.
  ///
  /// In en, this message translates to:
  /// **'continue with'**
  String get preAuthSocialDivider;

  /// No description provided for @socialSignInNotReady.
  ///
  /// In en, this message translates to:
  /// **'Social sign-in could not be completed.'**
  String get socialSignInNotReady;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @joinUs.
  ///
  /// In en, this message translates to:
  /// **'Join Us'**
  String get joinUs;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start your riding experience.'**
  String get registerSubtitle;

  /// No description provided for @registrationSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Registration successful! You can now login.'**
  String get registrationSuccessful;

  /// No description provided for @registrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Registration Failed'**
  String get registrationFailed;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email address is already registered. Try signing in instead.'**
  String get emailAlreadyRegistered;

  /// No description provided for @usernameAlreadyTaken.
  ///
  /// In en, this message translates to:
  /// **'This username is already taken. Please try a different one.'**
  String get usernameAlreadyTaken;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @usernameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 3 characters'**
  String get usernameTooShort;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get usernameRequired;

  /// No description provided for @usernameInvalidChars.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, _ and . allowed'**
  String get usernameInvalidChars;

  /// No description provided for @firstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required'**
  String get firstNameRequired;

  /// No description provided for @lastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required'**
  String get lastNameRequired;

  /// No description provided for @completeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Almost There!'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile to continue.'**
  String get completeProfileSubtitle;

  /// No description provided for @saveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Save & Continue'**
  String get saveAndContinue;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastName;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @invalidMail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidMail;

  /// No description provided for @passwordAgain.
  ///
  /// In en, this message translates to:
  /// **'Password Again'**
  String get passwordAgain;

  /// No description provided for @reEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Re-enter password'**
  String get reEnterPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @step.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get step;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @incomingCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming Call'**
  String get incomingCall;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @voiceCall.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get voiceCall;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @groupRide.
  ///
  /// In en, this message translates to:
  /// **'Group Ride'**
  String get groupRide;

  /// No description provided for @intercom.
  ///
  /// In en, this message translates to:
  /// **'Intercom'**
  String get intercom;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get createGroup;

  /// No description provided for @joinGroup.
  ///
  /// In en, this message translates to:
  /// **'Join Group'**
  String get joinGroup;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @ridingStyle.
  ///
  /// In en, this message translates to:
  /// **'Riding Style'**
  String get ridingStyle;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @easy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get easy;

  /// No description provided for @moderate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get moderate;

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @chill.
  ///
  /// In en, this message translates to:
  /// **'Chill'**
  String get chill;

  /// No description provided for @sport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get sport;

  /// No description provided for @offroad.
  ///
  /// In en, this message translates to:
  /// **'Off-Road'**
  String get offroad;

  /// No description provided for @public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get public;

  /// No description provided for @private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get private;

  /// No description provided for @maxParticipants.
  ///
  /// In en, this message translates to:
  /// **'Max Participants'**
  String get maxParticipants;

  /// No description provided for @rideDetails.
  ///
  /// In en, this message translates to:
  /// **'Ride Details'**
  String get rideDetails;

  /// No description provided for @startRide.
  ///
  /// In en, this message translates to:
  /// **'Start Ride'**
  String get startRide;

  /// No description provided for @endRide.
  ///
  /// In en, this message translates to:
  /// **'End Ride'**
  String get endRide;

  /// No description provided for @participants.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get participants;

  /// No description provided for @inviteFriends.
  ///
  /// In en, this message translates to:
  /// **'Invite Friends'**
  String get inviteFriends;

  /// No description provided for @noParticipants.
  ///
  /// In en, this message translates to:
  /// **'No participants yet'**
  String get noParticipants;

  /// No description provided for @searching.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get searching;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @faq.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get faq;

  /// No description provided for @contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactUs;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get sendFeedback;

  /// No description provided for @bugReport.
  ///
  /// In en, this message translates to:
  /// **'Bug Report'**
  String get bugReport;

  /// No description provided for @featureRequest.
  ///
  /// In en, this message translates to:
  /// **'Feature Request'**
  String get featureRequest;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgain;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @tours.
  ///
  /// In en, this message translates to:
  /// **'Tours'**
  String get tours;

  /// No description provided for @notifications_empty.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get notifications_empty;

  /// No description provided for @markAllAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllAsRead;

  /// No description provided for @settings_general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settings_general;

  /// No description provided for @settings_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settings_privacy;

  /// No description provided for @settings_security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settings_security;

  /// No description provided for @settings_help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settings_help;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'v{version} ({stage})'**
  String version(Object stage, Object version);

  /// No description provided for @about_app.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get about_app;

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @intermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get intermediate;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @expert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get expert;

  /// No description provided for @groupRideTerminated.
  ///
  /// In en, this message translates to:
  /// **'Group ride ended.'**
  String get groupRideTerminated;

  /// No description provided for @rideTerminatedByOrganizer.
  ///
  /// In en, this message translates to:
  /// **'Ride terminated by organizer.'**
  String get rideTerminatedByOrganizer;

  /// No description provided for @leftGroup.
  ///
  /// In en, this message translates to:
  /// **'You left the group.'**
  String get leftGroup;

  /// No description provided for @preparingGroupInfo.
  ///
  /// In en, this message translates to:
  /// **'Preparing group information...'**
  String get preparingGroupInfo;

  /// No description provided for @preparingRideInfo.
  ///
  /// In en, this message translates to:
  /// **'Preparing ride information...'**
  String get preparingRideInfo;

  /// No description provided for @invalidGroupId.
  ///
  /// In en, this message translates to:
  /// **'Invalid Group ID'**
  String get invalidGroupId;

  /// No description provided for @noValidVoiceSessionFound.
  ///
  /// In en, this message translates to:
  /// **'No valid voice session found for invitation.'**
  String get noValidVoiceSessionFound;

  /// No description provided for @voiceSessionUnavailableOnlyRide.
  ///
  /// In en, this message translates to:
  /// **'Voice session unavailable. Only ride details are active.'**
  String get voiceSessionUnavailableOnlyRide;

  /// No description provided for @errorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorPrefix;

  /// No description provided for @liveKitErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'LiveKit Error'**
  String get liveKitErrorPrefix;

  /// No description provided for @activeGroupLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading active group...'**
  String get activeGroupLoading;

  /// No description provided for @noActiveGroup.
  ///
  /// In en, this message translates to:
  /// **'No active group'**
  String get noActiveGroup;

  /// No description provided for @microphone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get microphone;

  /// No description provided for @mutedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'Muted by Admin'**
  String get mutedByAdmin;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get addFriend;

  /// No description provided for @adminRole.
  ///
  /// In en, this message translates to:
  /// **'Founder (Admin)'**
  String get adminRole;

  /// No description provided for @captainRole.
  ///
  /// In en, this message translates to:
  /// **'Leader (Captain)'**
  String get captainRole;

  /// No description provided for @ultra.
  ///
  /// In en, this message translates to:
  /// **'Ultra'**
  String get ultra;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @balanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get balanced;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @lost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get lost;

  /// No description provided for @management.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get management;

  /// No description provided for @groupSettings.
  ///
  /// In en, this message translates to:
  /// **'Group Settings'**
  String get groupSettings;

  /// No description provided for @groupRideAndVoiceSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Group ride and voice session ended'**
  String get groupRideAndVoiceSessionEnded;

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'updated'**
  String get updated;

  /// No description provided for @terminate.
  ///
  /// In en, this message translates to:
  /// **'Terminate'**
  String get terminate;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @everyoneCanJoin.
  ///
  /// In en, this message translates to:
  /// **'Everyone can join'**
  String get everyoneCanJoin;

  /// No description provided for @onlyInvitees.
  ///
  /// In en, this message translates to:
  /// **'Only invitees'**
  String get onlyInvitees;

  /// No description provided for @ridersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} riders'**
  String ridersCount(Object count);

  /// No description provided for @routePrefix.
  ///
  /// In en, this message translates to:
  /// **'Route: {route}'**
  String routePrefix(Object route);

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get notAvailable;

  /// No description provided for @intercomActive.
  ///
  /// In en, this message translates to:
  /// **'Intercom Active'**
  String get intercomActive;

  /// No description provided for @p2pConnected.
  ///
  /// In en, this message translates to:
  /// **'P2P Connected'**
  String get p2pConnected;

  /// No description provided for @p2pConnecting.
  ///
  /// In en, this message translates to:
  /// **'P2P Connecting...'**
  String get p2pConnecting;

  /// No description provided for @sfuConnected.
  ///
  /// In en, this message translates to:
  /// **'SFU Connected'**
  String get sfuConnected;

  /// No description provided for @sfuConnecting.
  ///
  /// In en, this message translates to:
  /// **'SFU Connecting...'**
  String get sfuConnecting;

  /// No description provided for @reconnectingStatus.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get reconnectingStatus;

  /// No description provided for @waitingStatus.
  ///
  /// In en, this message translates to:
  /// **'Waiting...'**
  String get waitingStatus;

  /// No description provided for @connectedRiders.
  ///
  /// In en, this message translates to:
  /// **'CONNECTED RIDERS'**
  String get connectedRiders;

  /// No description provided for @noParticipantsYet.
  ///
  /// In en, this message translates to:
  /// **'No one has joined yet.'**
  String get noParticipantsYet;

  /// No description provided for @defaultUserName.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get defaultUserName;

  /// No description provided for @leaveRide.
  ///
  /// In en, this message translates to:
  /// **'Leave Ride'**
  String get leaveRide;

  /// No description provided for @rideSafeWarning.
  ///
  /// In en, this message translates to:
  /// **'Keep your eyes on the road. Ride safe!'**
  String get rideSafeWarning;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @pendingInvitesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 pending invite} other{{count} pending invites}}'**
  String pendingInvitesCount(num count);

  /// No description provided for @voiceSessionCreated.
  ///
  /// In en, this message translates to:
  /// **'Voice session created!'**
  String get voiceSessionCreated;

  /// No description provided for @invitesSentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Invites sent successfully!'**
  String get invitesSentSuccess;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred'**
  String get unknownError;

  /// No description provided for @groupAndVoiceCreated.
  ///
  /// In en, this message translates to:
  /// **'Group and Voice Session created successfully!'**
  String get groupAndVoiceCreated;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search Users...'**
  String get searchUsers;

  /// No description provided for @noResultsFound.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResultsFound;

  /// No description provided for @pressSearchToStart.
  ///
  /// In en, this message translates to:
  /// **'Type to start searching'**
  String get pressSearchToStart;

  /// No description provided for @noFriendsYet.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t added any friends yet'**
  String get noFriendsYet;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get newGroup;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current Location'**
  String get currentLocation;

  /// No description provided for @destinationNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Destination Not Specified'**
  String get destinationNotSpecified;

  /// No description provided for @errorWithPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorWithPrefix(Object message);

  /// No description provided for @kickUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Kick User'**
  String get kickUserTitle;

  /// No description provided for @kickUserConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to kick {userName}?'**
  String kickUserConfirmation(String userName);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @edit_profile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get edit_profile;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @sessionInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Session info is unavailable.'**
  String get sessionInfoUnavailable;

  /// No description provided for @inviteRejected.
  ///
  /// In en, this message translates to:
  /// **'Invite rejected.'**
  String get inviteRejected;

  /// No description provided for @idNotFound.
  ///
  /// In en, this message translates to:
  /// **'ID not found.'**
  String get idNotFound;

  /// No description provided for @acceptInviteError.
  ///
  /// In en, this message translates to:
  /// **'Failed to accept invite.'**
  String get acceptInviteError;

  /// No description provided for @inviteFromUser.
  ///
  /// In en, this message translates to:
  /// **'Invite from {userName}'**
  String inviteFromUser(String userName);

  /// No description provided for @alreadyInRideWarning.
  ///
  /// In en, this message translates to:
  /// **'You are already in {sessionTitle}. Leave and join this one?'**
  String alreadyInRideWarning(String sessionTitle);

  /// No description provided for @kick.
  ///
  /// In en, this message translates to:
  /// **'Kick'**
  String get kick;

  /// No description provided for @muteUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Mute User'**
  String get muteUserTitle;

  /// No description provided for @muteUserConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to mute {userName}?'**
  String muteUserConfirmation(String userName);

  /// No description provided for @transferLeadershipConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to transfer leadership to {userName}?'**
  String transferLeadershipConfirmation(String userName);

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @promoteToCaptainTitle.
  ///
  /// In en, this message translates to:
  /// **'Promote to Captain'**
  String get promoteToCaptainTitle;

  /// No description provided for @promoteToCaptainConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to give Captain authority to {userName}?'**
  String promoteToCaptainConfirmation(String userName);

  /// No description provided for @demoteToRiderTitle.
  ///
  /// In en, this message translates to:
  /// **'Demote to Rider'**
  String get demoteToRiderTitle;

  /// No description provided for @demoteToRiderConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove Captain authority from {userName}?'**
  String demoteToRiderConfirmation(String userName);

  /// No description provided for @terminateGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminate Group'**
  String get terminateGroupTitle;

  /// No description provided for @lastPersonLeaveWarning.
  ///
  /// In en, this message translates to:
  /// **'You are the last person in the group. Leaving will terminate the group and voice session.'**
  String get lastPersonLeaveWarning;

  /// No description provided for @terminateAndExit.
  ///
  /// In en, this message translates to:
  /// **'Terminate and Exit'**
  String get terminateAndExit;

  /// No description provided for @leaveRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Room'**
  String get leaveRoomTitle;

  /// No description provided for @leaveGroupConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave this ride group?'**
  String get leaveGroupConfirmation;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @leavingGroupQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you leaving the group?'**
  String get leavingGroupQuestion;

  /// No description provided for @whatToDo.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get whatToDo;

  /// No description provided for @leaveAndTransfer.
  ///
  /// In en, this message translates to:
  /// **'Leave & Transfer'**
  String get leaveAndTransfer;

  /// No description provided for @riders.
  ///
  /// In en, this message translates to:
  /// **'Riders'**
  String get riders;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// No description provided for @jot.
  ///
  /// In en, this message translates to:
  /// **'Jot'**
  String get jot;

  /// No description provided for @searchUserHint.
  ///
  /// In en, this message translates to:
  /// **'Search users...'**
  String get searchUserHint;

  /// No description provided for @userNotFound.
  ///
  /// In en, this message translates to:
  /// **'User not found'**
  String get userNotFound;

  /// No description provided for @searchFriends.
  ///
  /// In en, this message translates to:
  /// **'Search your friends'**
  String get searchFriends;

  /// No description provided for @searchByUsernameOrName.
  ///
  /// In en, this message translates to:
  /// **'Search by username or name'**
  String get searchByUsernameOrName;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get myProfile;

  /// No description provided for @premiumPlans.
  ///
  /// In en, this message translates to:
  /// **'Premium Plans'**
  String get premiumPlans;

  /// No description provided for @communities.
  ///
  /// In en, this message translates to:
  /// **'Communities'**
  String get communities;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpAndSupport;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @continueTextShort.
  ///
  /// In en, this message translates to:
  /// **' more...'**
  String get continueTextShort;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Post?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'This post will be permanently deleted.'**
  String get deleteConfirmContent;

  /// No description provided for @addImage.
  ///
  /// In en, this message translates to:
  /// **'Add Image'**
  String get addImage;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @selectFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Select from Gallery'**
  String get selectFromGallery;

  /// No description provided for @jotShared.
  ///
  /// In en, this message translates to:
  /// **'Jot shared!'**
  String get jotShared;

  /// No description provided for @jotIt.
  ///
  /// In en, this message translates to:
  /// **'Jot it'**
  String get jotIt;

  /// No description provided for @whatToShareToday.
  ///
  /// In en, this message translates to:
  /// **'What would you like to share today?'**
  String get whatToShareToday;

  /// No description provided for @replies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get replies;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get noCommentsYet;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @shareYourReply.
  ///
  /// In en, this message translates to:
  /// **'Share your reply...'**
  String get shareYourReply;

  /// No description provided for @timeNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get timeNow;

  /// No description provided for @timeMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count}m'**
  String timeMinutesShort(int count);

  /// No description provided for @timeHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String timeHoursShort(int count);

  /// No description provided for @subjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Subject Title'**
  String get subjectTitle;

  /// No description provided for @shortTitle.
  ///
  /// In en, this message translates to:
  /// **'Short title...'**
  String get shortTitle;

  /// No description provided for @yourMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Message'**
  String get yourMessage;

  /// No description provided for @typeHere.
  ///
  /// In en, this message translates to:
  /// **'Type here...'**
  String get typeHere;

  /// No description provided for @feedbackInfo.
  ///
  /// In en, this message translates to:
  /// **'Your opinions are very valuable to us. Let\'s develop the application together!'**
  String get feedbackInfo;

  /// No description provided for @reportDetailed.
  ///
  /// In en, this message translates to:
  /// **'Report {target}'**
  String reportDetailed(String target);

  /// No description provided for @reportDescription.
  ///
  /// In en, this message translates to:
  /// **'Please specify why you think this content violates our community guidelines.'**
  String get reportDescription;

  /// No description provided for @selectReason.
  ///
  /// In en, this message translates to:
  /// **'Select Reason'**
  String get selectReason;

  /// No description provided for @additionalDescription.
  ///
  /// In en, this message translates to:
  /// **'Additional Description (Optional)'**
  String get additionalDescription;

  /// No description provided for @briefDescription.
  ///
  /// In en, this message translates to:
  /// **'Briefly explain the situation...'**
  String get briefDescription;

  /// No description provided for @submitReport.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get submitReport;

  /// No description provided for @reportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully submitted'**
  String get reportSuccess;

  /// No description provided for @reportError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get reportError;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodDay.
  ///
  /// In en, this message translates to:
  /// **'Good day'**
  String get goodDay;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @goodNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get goodNight;

  /// No description provided for @rideCarefully.
  ///
  /// In en, this message translates to:
  /// **'Ride carefully'**
  String get rideCarefully;

  /// No description provided for @postsTab.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsTab;

  /// No description provided for @jotsTab.
  ///
  /// In en, this message translates to:
  /// **'Jots'**
  String get jotsTab;

  /// No description provided for @preparingSessionInfo.
  ///
  /// In en, this message translates to:
  /// **'Preparing session info...'**
  String get preparingSessionInfo;

  /// No description provided for @noValidSession.
  ///
  /// In en, this message translates to:
  /// **'No valid session'**
  String get noValidSession;

  /// No description provided for @invalidSession.
  ///
  /// In en, this message translates to:
  /// **'Invalid session'**
  String get invalidSession;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @nameSurnamePhoto.
  ///
  /// In en, this message translates to:
  /// **'Name, Surname, Photo'**
  String get nameSurnamePhoto;

  /// No description provided for @myGarage.
  ///
  /// In en, this message translates to:
  /// **'My Garage'**
  String get myGarage;

  /// No description provided for @addManageBikes.
  ///
  /// In en, this message translates to:
  /// **'Add and manage your bikes'**
  String get addManageBikes;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get appSettings;

  /// No description provided for @audioQuality.
  ///
  /// In en, this message translates to:
  /// **'Audio Quality'**
  String get audioQuality;

  /// No description provided for @noiseCancellation.
  ///
  /// In en, this message translates to:
  /// **'Noise Cancellation'**
  String get noiseCancellation;

  /// No description provided for @voiceNavigation.
  ///
  /// In en, this message translates to:
  /// **'Voice Navigation'**
  String get voiceNavigation;

  /// No description provided for @wifiOnly.
  ///
  /// In en, this message translates to:
  /// **'WiFi Only'**
  String get wifiOnly;

  /// No description provided for @distanceUnit.
  ///
  /// In en, this message translates to:
  /// **'Distance Unit'**
  String get distanceUnit;

  /// No description provided for @tempUnit.
  ///
  /// In en, this message translates to:
  /// **'Temperature Unit'**
  String get tempUnit;

  /// No description provided for @mapType.
  ///
  /// In en, this message translates to:
  /// **'Map Type'**
  String get mapType;

  /// No description provided for @trafficEnabled.
  ///
  /// In en, this message translates to:
  /// **'Traffic Enabled'**
  String get trafficEnabled;

  /// No description provided for @musicMode.
  ///
  /// In en, this message translates to:
  /// **'Music Mode'**
  String get musicMode;

  /// No description provided for @lowQuality.
  ///
  /// In en, this message translates to:
  /// **'Low (16 kbps) - Data Saver'**
  String get lowQuality;

  /// No description provided for @mediumQuality.
  ///
  /// In en, this message translates to:
  /// **'Balanced (32 kbps) - Default'**
  String get mediumQuality;

  /// No description provided for @highQuality.
  ///
  /// In en, this message translates to:
  /// **'High (48 kbps) - WiFi Recommended'**
  String get highQuality;

  /// No description provided for @ultraQuality.
  ///
  /// In en, this message translates to:
  /// **'Ultra (64 kbps) - Highest Quality'**
  String get ultraQuality;

  /// No description provided for @privacyLocation.
  ///
  /// In en, this message translates to:
  /// **'Privacy and Location'**
  String get privacyLocation;

  /// No description provided for @ghostMode.
  ///
  /// In en, this message translates to:
  /// **'Ghost Mode'**
  String get ghostMode;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @onlyFriends.
  ///
  /// In en, this message translates to:
  /// **'Only Friends'**
  String get onlyFriends;

  /// No description provided for @privateNobody.
  ///
  /// In en, this message translates to:
  /// **'Private (Nobody can see)'**
  String get privateNobody;

  /// No description provided for @messageRequests.
  ///
  /// In en, this message translates to:
  /// **'Message Requests'**
  String get messageRequests;

  /// No description provided for @onlyFollowed.
  ///
  /// In en, this message translates to:
  /// **'Only People I Follow'**
  String get onlyFollowed;

  /// No description provided for @tagging.
  ///
  /// In en, this message translates to:
  /// **'Tagging'**
  String get tagging;

  /// No description provided for @blockedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Blocked Accounts'**
  String get blockedAccounts;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// No description provided for @copyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get copyright;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutMe.
  ///
  /// In en, this message translates to:
  /// **'About Me'**
  String get aboutMe;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirm;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @measurementUnits.
  ///
  /// In en, this message translates to:
  /// **'Measurement Units'**
  String get measurementUnits;

  /// No description provided for @distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distance;

  /// No description provided for @kilometer.
  ///
  /// In en, this message translates to:
  /// **'Kilometer (km)'**
  String get kilometer;

  /// No description provided for @mile.
  ///
  /// In en, this message translates to:
  /// **'Mile (mi)'**
  String get mile;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @celsius.
  ///
  /// In en, this message translates to:
  /// **'Celsius (°C)'**
  String get celsius;

  /// No description provided for @fahrenheit.
  ///
  /// In en, this message translates to:
  /// **'Fahrenheit (°F)'**
  String get fahrenheit;

  /// No description provided for @mapSettings.
  ///
  /// In en, this message translates to:
  /// **'Map Settings'**
  String get mapSettings;

  /// No description provided for @normal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get normal;

  /// No description provided for @satellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite'**
  String get satellite;

  /// No description provided for @terrain.
  ///
  /// In en, this message translates to:
  /// **'Terrain'**
  String get terrain;

  /// No description provided for @hybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get hybrid;

  /// No description provided for @trafficInfo.
  ///
  /// In en, this message translates to:
  /// **'Traffic Information'**
  String get trafficInfo;

  /// No description provided for @showTrafficDensity.
  ///
  /// In en, this message translates to:
  /// **'Show density status'**
  String get showTrafficDensity;

  /// No description provided for @validationTitle.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get validationTitle;

  /// No description provided for @validationMessage.
  ///
  /// In en, this message translates to:
  /// **'Message is required'**
  String get validationMessage;

  /// No description provided for @savedSessions.
  ///
  /// In en, this message translates to:
  /// **'Saved Sessions'**
  String get savedSessions;

  /// No description provided for @createRideGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Ride Group'**
  String get createRideGroup;

  /// No description provided for @leaveGroupWarning.
  ///
  /// In en, this message translates to:
  /// **'Please leave your current ride before creating a new group.'**
  String get leaveGroupWarning;

  /// No description provided for @yourActiveGroup.
  ///
  /// In en, this message translates to:
  /// **'Your Active Group'**
  String get yourActiveGroup;

  /// No description provided for @nearbyGroups.
  ///
  /// In en, this message translates to:
  /// **'Nearby Groups'**
  String get nearbyGroups;

  /// No description provided for @defaultGroupName.
  ///
  /// In en, this message translates to:
  /// **'Weekend Ride'**
  String get defaultGroupName;

  /// No description provided for @notSpecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get notSpecified;

  /// No description provided for @groupNameHint.
  ///
  /// In en, this message translates to:
  /// **'Group Name (e.g. Weekend Tour)'**
  String get groupNameHint;

  /// No description provided for @pPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get pPublic;

  /// No description provided for @pPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get pPrivate;

  /// No description provided for @destinationOptional.
  ///
  /// In en, this message translates to:
  /// **'Destination (Optional)'**
  String get destinationOptional;

  /// No description provided for @destinationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sapanca Lake'**
  String get destinationHint;

  /// No description provided for @tour.
  ///
  /// In en, this message translates to:
  /// **'Tour'**
  String get tour;

  /// No description provided for @fast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get fast;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @beginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get beginner;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Write a short description about the ride...'**
  String get descriptionHint;

  /// No description provided for @inviteUsers.
  ///
  /// In en, this message translates to:
  /// **'Invite Users'**
  String get inviteUsers;

  /// No description provided for @shareRideOnFeed.
  ///
  /// In en, this message translates to:
  /// **'Share on Feed'**
  String get shareRideOnFeed;

  /// No description provided for @shareRideOnFeedHint.
  ///
  /// In en, this message translates to:
  /// **'Share on the feed to reach more riders than your friend list.'**
  String get shareRideOnFeedHint;

  /// No description provided for @shareRideOnFeedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Ride shared on the feed!'**
  String get shareRideOnFeedSuccess;

  /// No description provided for @inviteRiders.
  ///
  /// In en, this message translates to:
  /// **'Invite Riders'**
  String get inviteRiders;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @transferLeadership.
  ///
  /// In en, this message translates to:
  /// **'Transfer Leadership'**
  String get transferLeadership;

  /// No description provided for @makeCaptain.
  ///
  /// In en, this message translates to:
  /// **'Make Captain'**
  String get makeCaptain;

  /// No description provided for @demote.
  ///
  /// In en, this message translates to:
  /// **'Demote'**
  String get demote;

  /// No description provided for @noActiveRoomSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new room or wait for an invite'**
  String get noActiveRoomSubtitle;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @kickFromSession.
  ///
  /// In en, this message translates to:
  /// **'Kick from Session'**
  String get kickFromSession;

  /// No description provided for @timeDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String timeDaysShort(int count);

  /// No description provided for @jotFeedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No jots yet. Be the first to post!'**
  String get jotFeedEmpty;

  /// No description provided for @feedLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load feed'**
  String get feedLoadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @imageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Image failed to load'**
  String get imageLoadFailed;

  /// No description provided for @postShared.
  ///
  /// In en, this message translates to:
  /// **'Post shared!'**
  String get postShared;

  /// No description provided for @createPost.
  ///
  /// In en, this message translates to:
  /// **'Create Post'**
  String get createPost;

  /// No description provided for @newMessageCreate.
  ///
  /// In en, this message translates to:
  /// **'Create New Message'**
  String get newMessageCreate;

  /// No description provided for @whatIsOnYourMind.
  ///
  /// In en, this message translates to:
  /// **'What\'s on your mind?'**
  String get whatIsOnYourMind;

  /// No description provided for @pleaseWriteSomething.
  ///
  /// In en, this message translates to:
  /// **'Please write something'**
  String get pleaseWriteSomething;

  /// No description provided for @addMedia.
  ///
  /// In en, this message translates to:
  /// **'Add Media'**
  String get addMedia;

  /// No description provided for @imageUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Image URL (https://...)'**
  String get imageUrlHint;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @noPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No posts yet.'**
  String get noPostsYet;

  /// No description provided for @reportReceived.
  ///
  /// In en, this message translates to:
  /// **'Report received.'**
  String get reportReceived;

  /// No description provided for @posts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get posts;

  /// No description provided for @noDiscoveryContent.
  ///
  /// In en, this message translates to:
  /// **'No content to discover yet.'**
  String get noDiscoveryContent;

  /// No description provided for @followers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followers;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @followingStatus.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingStatus;

  /// No description provided for @followingListStatus.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingListStatus;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @errorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorLabel(String message);

  /// No description provided for @friendship.
  ///
  /// In en, this message translates to:
  /// **'Friendship'**
  String get friendship;

  /// No description provided for @myFriends.
  ///
  /// In en, this message translates to:
  /// **'My Friends'**
  String get myFriends;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending Requests'**
  String get pendingRequests;

  /// No description provided for @sentRequests.
  ///
  /// In en, this message translates to:
  /// **'Sent Requests'**
  String get sentRequests;

  /// No description provided for @newChat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get newChat;

  /// No description provided for @selectPerson.
  ///
  /// In en, this message translates to:
  /// **'Select Person'**
  String get selectPerson;

  /// No description provided for @messageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageTooltip;

  /// No description provided for @deleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteTooltip;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @chattingWith.
  ///
  /// In en, this message translates to:
  /// **'Chatting with {username}'**
  String chattingWith(String username);

  /// No description provided for @noPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests.'**
  String get noPendingRequests;

  /// No description provided for @requestedOnDate.
  ///
  /// In en, this message translates to:
  /// **'Requested on {day}/{month}'**
  String requestedOnDate(int day, int month);

  /// No description provided for @notFriendsYet.
  ///
  /// In en, this message translates to:
  /// **'Not friends yet.'**
  String get notFriendsYet;

  /// No description provided for @left_session.
  ///
  /// In en, this message translates to:
  /// **'You left the session'**
  String get left_session;

  /// No description provided for @already_in_active_ride_error.
  ///
  /// In en, this message translates to:
  /// **'You are already in an active ride. To create a new group, leave the current ride first.'**
  String get already_in_active_ride_error;

  /// No description provided for @permissions_not_granted_error.
  ///
  /// In en, this message translates to:
  /// **'Necessary permissions for the session were not granted.'**
  String get permissions_not_granted_error;

  /// No description provided for @group_ride.
  ///
  /// In en, this message translates to:
  /// **'Group Ride'**
  String get group_ride;

  /// No description provided for @error_creating_group.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while creating the group: {error}'**
  String error_creating_group(String error);

  /// No description provided for @could_not_join_room.
  ///
  /// In en, this message translates to:
  /// **'Could not join the room.'**
  String get could_not_join_room;

  /// No description provided for @successfully_joined_room.
  ///
  /// In en, this message translates to:
  /// **'Successfully joined the room'**
  String get successfully_joined_room;

  /// No description provided for @leaving_session.
  ///
  /// In en, this message translates to:
  /// **'Leaving session...'**
  String get leaving_session;

  /// No description provided for @leave_session_failed_retry.
  ///
  /// In en, this message translates to:
  /// **'Leave session failed, please try again.'**
  String get leave_session_failed_retry;

  /// No description provided for @successfully_left_session.
  ///
  /// In en, this message translates to:
  /// **'Successfully left the session'**
  String get successfully_left_session;

  /// No description provided for @session_terminated_error.
  ///
  /// In en, this message translates to:
  /// **'Session terminated (Error: {error})'**
  String session_terminated_error(String error);

  /// No description provided for @session_terminated_successfully.
  ///
  /// In en, this message translates to:
  /// **'Session terminated successfully'**
  String get session_terminated_successfully;

  /// No description provided for @already_in_ride_accept_error.
  ///
  /// In en, this message translates to:
  /// **'You are already in an active ride. To accept the invitation, leave the current ride first.'**
  String get already_in_ride_accept_error;

  /// No description provided for @group_ride_terminated.
  ///
  /// In en, this message translates to:
  /// **'Group ride terminated. Session closed.'**
  String get group_ride_terminated;

  /// No description provided for @profile_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile unavailable'**
  String get profile_unavailable;

  /// No description provided for @friendRequestDefaultMessage.
  ///
  /// In en, this message translates to:
  /// **'Hi, let\'s be friends!'**
  String get friendRequestDefaultMessage;

  /// No description provided for @noSentRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No sent requests yet.'**
  String get noSentRequestsYet;

  /// No description provided for @unknownUser.
  ///
  /// In en, this message translates to:
  /// **'Unknown User'**
  String get unknownUser;

  /// No description provided for @unnamedUser.
  ///
  /// In en, this message translates to:
  /// **'Unnamed User'**
  String get unnamedUser;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request Sent'**
  String get requestSent;

  /// No description provided for @sentStatus.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sentStatus;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @howCanWeHelp.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get howCanWeHelp;

  /// No description provided for @searchYourProblem.
  ///
  /// In en, this message translates to:
  /// **'Search your problem...'**
  String get searchYourProblem;

  /// No description provided for @faqQuestion1.
  ///
  /// In en, this message translates to:
  /// **'How do I join a group ride?'**
  String get faqQuestion1;

  /// No description provided for @faqAnswer1.
  ///
  /// In en, this message translates to:
  /// **'You can join by entering the room code shared by your friend or by accepting an invitation.'**
  String get faqAnswer1;

  /// No description provided for @faqQuestion2.
  ///
  /// In en, this message translates to:
  /// **'What is Ghost Mode?'**
  String get faqQuestion2;

  /// No description provided for @faqAnswer2.
  ///
  /// In en, this message translates to:
  /// **'When Ghost Mode is on, your location isn\'t visible on the map, but you can still use the app.'**
  String get faqAnswer2;

  /// No description provided for @faqQuestion3.
  ///
  /// In en, this message translates to:
  /// **'How to prevent audio lag?'**
  String get faqQuestion3;

  /// No description provided for @faqAnswer3.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection. We use optimal architectures to minimize lag, but low signal can affect it.'**
  String get faqAnswer3;

  /// No description provided for @solutionNotFound.
  ///
  /// In en, this message translates to:
  /// **'Solution not found?'**
  String get solutionNotFound;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact our support team.'**
  String get contactSupport;

  /// No description provided for @additionalInfo.
  ///
  /// In en, this message translates to:
  /// **'Additional Info (Optional)'**
  String get additionalInfo;

  /// No description provided for @explainSituation.
  ///
  /// In en, this message translates to:
  /// **'Briefly explain the situation...'**
  String get explainSituation;

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Send Report'**
  String get sendReport;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @addContent.
  ///
  /// In en, this message translates to:
  /// **'Add Content'**
  String get addContent;

  /// No description provided for @createNewContent.
  ///
  /// In en, this message translates to:
  /// **'Create New Content'**
  String get createNewContent;

  /// No description provided for @postType.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postType;

  /// No description provided for @sharePhotoOrVideo.
  ///
  /// In en, this message translates to:
  /// **'Share photo or video'**
  String get sharePhotoOrVideo;

  /// No description provided for @jotType.
  ///
  /// In en, this message translates to:
  /// **'Jot'**
  String get jotType;

  /// No description provided for @shareShortTextOrThought.
  ///
  /// In en, this message translates to:
  /// **'Share a short text or thought'**
  String get shareShortTextOrThought;

  /// No description provided for @youAreFriends.
  ///
  /// In en, this message translates to:
  /// **'You are friends'**
  String get youAreFriends;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @unfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get unfollow;

  /// No description provided for @feedbackSuccess.
  ///
  /// In en, this message translates to:
  /// **'Feedback sent successfully!'**
  String get feedbackSuccess;

  /// No description provided for @feedbackError.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String feedbackError(String message);

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select Category'**
  String get selectCategory;

  /// No description provided for @writeTitle.
  ///
  /// In en, this message translates to:
  /// **'Please write a title.'**
  String get writeTitle;

  /// No description provided for @writeMessage.
  ///
  /// In en, this message translates to:
  /// **'Please write a message.'**
  String get writeMessage;

  /// No description provided for @writeTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Short title...'**
  String get writeTitleHint;

  /// No description provided for @writeMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type here...'**
  String get writeMessageHint;

  /// No description provided for @audioMedia.
  ///
  /// In en, this message translates to:
  /// **'Audio & Media'**
  String get audioMedia;

  /// No description provided for @backgroundMusic.
  ///
  /// In en, this message translates to:
  /// **'Background Music'**
  String get backgroundMusic;

  /// No description provided for @automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @dimWhileTalking.
  ///
  /// In en, this message translates to:
  /// **'Dim while talking'**
  String get dimWhileTalking;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @musicAlwaysDimmed.
  ///
  /// In en, this message translates to:
  /// **'Music always dimmed'**
  String get musicAlwaysDimmed;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @noChangeInMusic.
  ///
  /// In en, this message translates to:
  /// **'No change in music'**
  String get noChangeInMusic;

  /// No description provided for @reduceWindNoise.
  ///
  /// In en, this message translates to:
  /// **'Reduce wind noise'**
  String get reduceWindNoise;

  /// No description provided for @voiceRouteInstructions.
  ///
  /// In en, this message translates to:
  /// **'Voice route instructions'**
  String get voiceRouteInstructions;

  /// No description provided for @nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get nobody;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get groupName;

  /// No description provided for @groupPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Group Privacy'**
  String get groupPrivacy;

  /// No description provided for @maxRiders.
  ///
  /// In en, this message translates to:
  /// **'Max Riders'**
  String get maxRiders;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @commentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsTitle;

  /// No description provided for @addCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get addCommentHint;

  /// No description provided for @errorOccurred.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get errorOccurred;

  /// No description provided for @chatFriendshipRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'You need to be friends with this person to message them. Please send a friend request.'**
  String get chatFriendshipRequiredMessage;

  /// No description provided for @chatTypingIndicator.
  ///
  /// In en, this message translates to:
  /// **'typing...'**
  String get chatTypingIndicator;

  /// No description provided for @mapSelectStop.
  ///
  /// In en, this message translates to:
  /// **'Select stop from map'**
  String get mapSelectStop;

  /// No description provided for @mapSearchStops.
  ///
  /// In en, this message translates to:
  /// **'Search stops...'**
  String get mapSearchStops;

  /// No description provided for @mapDirection.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get mapDirection;

  /// No description provided for @mapNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get mapNearby;

  /// No description provided for @mapThisArea.
  ///
  /// In en, this message translates to:
  /// **'This area'**
  String get mapThisArea;

  /// No description provided for @mapAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get mapAddress;

  /// No description provided for @mapPOI.
  ///
  /// In en, this message translates to:
  /// **'POI'**
  String get mapPOI;

  /// No description provided for @mapCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get mapCity;

  /// No description provided for @mapStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get mapStart;

  /// No description provided for @mapEnd.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get mapEnd;

  /// No description provided for @poiFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get poiFuel;

  /// No description provided for @poiRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get poiRest;

  /// No description provided for @poiService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get poiService;

  /// No description provided for @poiEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get poiEquipment;

  /// No description provided for @allNotificationsRead.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read.'**
  String get allNotificationsRead;

  /// No description provided for @leaveActiveRide.
  ///
  /// In en, this message translates to:
  /// **'Leave Active Ride'**
  String get leaveActiveRide;

  /// No description provided for @leaveAndJoin.
  ///
  /// In en, this message translates to:
  /// **'Leave and Join'**
  String get leaveAndJoin;

  /// No description provided for @leaveAndPass.
  ///
  /// In en, this message translates to:
  /// **'Leave and Pass'**
  String get leaveAndPass;

  /// No description provided for @sessionNotFound.
  ///
  /// In en, this message translates to:
  /// **'Session info not found.'**
  String get sessionNotFound;

  /// No description provided for @invitationRejected.
  ///
  /// In en, this message translates to:
  /// **'Invitation rejected.'**
  String get invitationRejected;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @searchChatHint.
  ///
  /// In en, this message translates to:
  /// **'Search chats...'**
  String get searchChatHint;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @startChatWithFriends.
  ///
  /// In en, this message translates to:
  /// **'Start chatting with your friends!'**
  String get startChatWithFriends;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @userBlocked.
  ///
  /// In en, this message translates to:
  /// **'User blocked'**
  String get userBlocked;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear Chat'**
  String get clearChat;

  /// No description provided for @startChattingPrompt.
  ///
  /// In en, this message translates to:
  /// **'Start chatting with your friends!'**
  String get startChattingPrompt;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @older.
  ///
  /// In en, this message translates to:
  /// **'Older'**
  String get older;

  /// No description provided for @noNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotificationsYet;

  /// No description provided for @interactionsWillShowUp.
  ///
  /// In en, this message translates to:
  /// **'Interactions will show up here'**
  String get interactionsWillShowUp;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guest;

  /// No description provided for @map_location_services_disabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get map_location_services_disabled;

  /// No description provided for @map_location_permission_denied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied.'**
  String get map_location_permission_denied;

  /// No description provided for @map_location_error.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while getting location.'**
  String get map_location_error;

  /// No description provided for @map_error_search_failed.
  ///
  /// In en, this message translates to:
  /// **'Map search failed.'**
  String get map_error_search_failed;

  /// No description provided for @map_error_location_not_found.
  ///
  /// In en, this message translates to:
  /// **'Location not found.'**
  String get map_error_location_not_found;

  /// No description provided for @map_error_configuration.
  ///
  /// In en, this message translates to:
  /// **'Map service configuration error.'**
  String get map_error_configuration;

  /// No description provided for @map_error_unauthorized.
  ///
  /// In en, this message translates to:
  /// **'Map service authorization failed.'**
  String get map_error_unauthorized;

  /// No description provided for @map_error_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'Map service rate limit exceeded.'**
  String get map_error_rate_limited;

  /// No description provided for @map_error_network.
  ///
  /// In en, this message translates to:
  /// **'Network connection is unavailable or unstable.'**
  String get map_error_network;

  /// No description provided for @map_error_invalid_response.
  ///
  /// In en, this message translates to:
  /// **'Received invalid response from map service.'**
  String get map_error_invalid_response;

  /// No description provided for @map_error_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unexpected map service error occurred.'**
  String get map_error_unknown;

  /// No description provided for @map_layers_coming_soon.
  ///
  /// In en, this message translates to:
  /// **'Layers coming soon.'**
  String get map_layers_coming_soon;

  /// No description provided for @map_eta_label.
  ///
  /// In en, this message translates to:
  /// **'Estimated arrival'**
  String get map_eta_label;

  /// No description provided for @map_add_stop.
  ///
  /// In en, this message translates to:
  /// **'Add Stop'**
  String get map_add_stop;

  /// No description provided for @map_send_to_group.
  ///
  /// In en, this message translates to:
  /// **'Send to Group'**
  String get map_send_to_group;

  /// No description provided for @map_start_navigation.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get map_start_navigation;

  /// No description provided for @map_stop_navigation.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get map_stop_navigation;

  /// No description provided for @map_nav_target_title.
  ///
  /// In en, this message translates to:
  /// **'Where should we head?'**
  String get map_nav_target_title;

  /// No description provided for @map_nav_target_message.
  ///
  /// In en, this message translates to:
  /// **'The route starts {distance} away.'**
  String map_nav_target_message(String distance);

  /// No description provided for @map_nav_target_go_to_start.
  ///
  /// In en, this message translates to:
  /// **'Go to the start point'**
  String get map_nav_target_go_to_start;

  /// No description provided for @map_nav_target_join_here.
  ///
  /// In en, this message translates to:
  /// **'Join the route from here'**
  String get map_nav_target_join_here;

  /// No description provided for @map_nav_arrived_at_start.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get map_nav_arrived_at_start;

  /// No description provided for @map_rerouting.
  ///
  /// In en, this message translates to:
  /// **'Recalculating route…'**
  String get map_rerouting;

  /// No description provided for @map_no_steps_found.
  ///
  /// In en, this message translates to:
  /// **'No step information found.'**
  String get map_no_steps_found;

  /// No description provided for @map_step_number.
  ///
  /// In en, this message translates to:
  /// **'Step {index}'**
  String map_step_number(Object index);

  /// No description provided for @map_filter_nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get map_filter_nearby;

  /// No description provided for @map_filter_this_area.
  ///
  /// In en, this message translates to:
  /// **'This area'**
  String get map_filter_this_area;

  /// No description provided for @map_filter_address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get map_filter_address;

  /// No description provided for @map_filter_poi.
  ///
  /// In en, this message translates to:
  /// **'POI'**
  String get map_filter_poi;

  /// No description provided for @map_filter_city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get map_filter_city;

  /// No description provided for @map_point_destination.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get map_point_destination;

  /// No description provided for @map_point_origin.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get map_point_origin;

  /// No description provided for @map_get_directions.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get map_get_directions;

  /// No description provided for @map_select_stop_hint.
  ///
  /// In en, this message translates to:
  /// **'Select stop from map'**
  String get map_select_stop_hint;

  /// No description provided for @map_add_stop_title.
  ///
  /// In en, this message translates to:
  /// **'Add Stop'**
  String get map_add_stop_title;

  /// No description provided for @map_select_on_map.
  ///
  /// In en, this message translates to:
  /// **'Select on Map'**
  String get map_select_on_map;

  /// No description provided for @map_search_stop_hint.
  ///
  /// In en, this message translates to:
  /// **'Search stop...'**
  String get map_search_stop_hint;

  /// No description provided for @map_poi_gas.
  ///
  /// In en, this message translates to:
  /// **'Gas'**
  String get map_poi_gas;

  /// No description provided for @map_poi_rest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get map_poi_rest;

  /// No description provided for @map_poi_service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get map_poi_service;

  /// No description provided for @map_poi_equipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get map_poi_equipment;

  /// No description provided for @map_on_route_pois.
  ///
  /// In en, this message translates to:
  /// **'On-Route Points'**
  String get map_on_route_pois;

  /// No description provided for @map_business_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get map_business_open;

  /// No description provided for @map_business_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get map_business_closed;

  /// No description provided for @map_search_from.
  ///
  /// In en, this message translates to:
  /// **'From?'**
  String get map_search_from;

  /// No description provided for @map_search_to.
  ///
  /// In en, this message translates to:
  /// **'To?'**
  String get map_search_to;

  /// No description provided for @map_stop_selected.
  ///
  /// In en, this message translates to:
  /// **'Stop Selected'**
  String get map_stop_selected;

  /// No description provided for @map_select_stop.
  ///
  /// In en, this message translates to:
  /// **'Select Stop'**
  String get map_select_stop;

  /// No description provided for @map_businesses.
  ///
  /// In en, this message translates to:
  /// **'Businesses'**
  String get map_businesses;

  /// No description provided for @map_go_back.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get map_go_back;

  /// No description provided for @map_business_label.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get map_business_label;

  /// No description provided for @map_route_stops_title.
  ///
  /// In en, this message translates to:
  /// **'Route Stops'**
  String get map_route_stops_title;

  /// No description provided for @map_route_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh Route'**
  String get map_route_refresh;

  /// No description provided for @map_route_refreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing Route...'**
  String get map_route_refreshing;

  /// No description provided for @map_route_steps_title.
  ///
  /// In en, this message translates to:
  /// **'Route Steps'**
  String get map_route_steps_title;

  /// No description provided for @map_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get map_warning;

  /// No description provided for @map_traffic_severe.
  ///
  /// In en, this message translates to:
  /// **'Severe traffic'**
  String get map_traffic_severe;

  /// No description provided for @map_traffic_heavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy traffic'**
  String get map_traffic_heavy;

  /// No description provided for @map_traffic_moderate.
  ///
  /// In en, this message translates to:
  /// **'Moderate traffic'**
  String get map_traffic_moderate;

  /// No description provided for @map_traffic_low.
  ///
  /// In en, this message translates to:
  /// **'Light traffic'**
  String get map_traffic_low;

  /// No description provided for @map_traffic_clear.
  ///
  /// In en, this message translates to:
  /// **'Traffic is clear'**
  String get map_traffic_clear;

  /// No description provided for @map_alternative_routes_title.
  ///
  /// In en, this message translates to:
  /// **'Alternative Routes'**
  String get map_alternative_routes_title;

  /// No description provided for @map_route_count.
  ///
  /// In en, this message translates to:
  /// **'{count} routes'**
  String map_route_count(int count);

  /// No description provided for @map_route_badge_short_fast.
  ///
  /// In en, this message translates to:
  /// **'Short & Fast'**
  String get map_route_badge_short_fast;

  /// No description provided for @map_route_badge_shortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get map_route_badge_shortest;

  /// No description provided for @map_route_badge_fastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get map_route_badge_fastest;

  /// No description provided for @map_route_badge_alternative.
  ///
  /// In en, this message translates to:
  /// **'Alternative'**
  String get map_route_badge_alternative;

  /// No description provided for @delete_comment_title.
  ///
  /// In en, this message translates to:
  /// **'Delete Comment?'**
  String get delete_comment_title;

  /// No description provided for @add_comment_hint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get add_comment_hint;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @time_day_short.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String time_day_short(int count);

  /// No description provided for @time_hour_short.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String time_hour_short(int count);

  /// No description provided for @time_minute_short.
  ///
  /// In en, this message translates to:
  /// **'{count}m'**
  String time_minute_short(int count);

  /// No description provided for @clear_chat.
  ///
  /// In en, this message translates to:
  /// **'Clear Chat'**
  String get clear_chat;

  /// No description provided for @block_user.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block_user;

  /// No description provided for @user_blocked.
  ///
  /// In en, this message translates to:
  /// **'User blocked'**
  String get user_blocked;

  /// No description provided for @profile_not_found.
  ///
  /// In en, this message translates to:
  /// **'This profile is unavailable.'**
  String get profile_not_found;

  /// No description provided for @share_profile.
  ///
  /// In en, this message translates to:
  /// **'Share Profile'**
  String get share_profile;

  /// No description provided for @share_profile_text.
  ///
  /// In en, this message translates to:
  /// **'Check out my profile on MotoComm! {url}'**
  String share_profile_text(String url);

  /// No description provided for @user_followed.
  ///
  /// In en, this message translates to:
  /// **'User followed'**
  String get user_followed;

  /// No description provided for @unfollowed.
  ///
  /// In en, this message translates to:
  /// **'Unfollowed'**
  String get unfollowed;

  /// No description provided for @personal_info.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personal_info;

  /// No description provided for @update_location_now.
  ///
  /// In en, this message translates to:
  /// **'Update Location Now'**
  String get update_location_now;

  /// No description provided for @change_profile_photo.
  ///
  /// In en, this message translates to:
  /// **'Change Profile Photo'**
  String get change_profile_photo;

  /// No description provided for @profile_updated_success.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully'**
  String get profile_updated_success;

  /// No description provided for @no_internet_connection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get no_internet_connection;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @map_access.
  ///
  /// In en, this message translates to:
  /// **'Map Access'**
  String get map_access;

  /// No description provided for @group_ride_participation.
  ///
  /// In en, this message translates to:
  /// **'Join Group Rides'**
  String get group_ride_participation;

  /// No description provided for @ad_supported_experience.
  ///
  /// In en, this message translates to:
  /// **'Ad-supported Experience'**
  String get ad_supported_experience;

  /// No description provided for @ad_free_experience.
  ///
  /// In en, this message translates to:
  /// **'Ad-free Experience'**
  String get ad_free_experience;

  /// No description provided for @unlimited_route_recording.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Route Recording'**
  String get unlimited_route_recording;

  /// No description provided for @unlimited_communication.
  ///
  /// In en, this message translates to:
  /// **'Unlimited & Free Communication'**
  String get unlimited_communication;

  /// No description provided for @rider_radar.
  ///
  /// In en, this message translates to:
  /// **'Rider Radar (Nearby Tracking)'**
  String get rider_radar;

  /// No description provided for @road_captain_tools.
  ///
  /// In en, this message translates to:
  /// **'Road Captain Tools'**
  String get road_captain_tools;

  /// No description provided for @select_plan.
  ///
  /// In en, this message translates to:
  /// **'Select Your Plan'**
  String get select_plan;

  /// No description provided for @restore_purchases.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restore_purchases;

  /// No description provided for @subscription_restored_success.
  ///
  /// In en, this message translates to:
  /// **'Subscription restored successfully! ✅'**
  String get subscription_restored_success;

  /// No description provided for @no_active_subscription_found.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found to restore.'**
  String get no_active_subscription_found;

  /// No description provided for @friend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get friend;

  /// No description provided for @invitation_sent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent'**
  String get invitation_sent;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @send_invitation.
  ///
  /// In en, this message translates to:
  /// **'Send Invitation'**
  String get send_invitation;

  /// No description provided for @invite_sent.
  ///
  /// In en, this message translates to:
  /// **'Invitation Sent'**
  String get invite_sent;

  /// No description provided for @sos_sent.
  ///
  /// In en, this message translates to:
  /// **'SOS Sent!'**
  String get sos_sent;

  /// No description provided for @sos_send_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send SOS.'**
  String get sos_send_failed;

  /// No description provided for @sos_no_active_ride.
  ///
  /// In en, this message translates to:
  /// **'No active group ride found.'**
  String get sos_no_active_ride;

  /// No description provided for @sos_location_services_disabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get sos_location_services_disabled;

  /// No description provided for @sos_location_permission_denied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied.'**
  String get sos_location_permission_denied;

  /// No description provided for @sos_location_permission_denied_forever.
  ///
  /// In en, this message translates to:
  /// **'Location permission permanently denied.'**
  String get sos_location_permission_denied_forever;

  /// No description provided for @sos_sending.
  ///
  /// In en, this message translates to:
  /// **'Sending SOS alert...'**
  String get sos_sending;

  /// No description provided for @sos_countdown_warning.
  ///
  /// In en, this message translates to:
  /// **'SOS will be sent in {seconds}s!'**
  String sos_countdown_warning(int seconds);

  /// No description provided for @sos_alert_title.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY SOS ALERT'**
  String get sos_alert_title;

  /// No description provided for @sos_default_sender_name.
  ///
  /// In en, this message translates to:
  /// **'A rider'**
  String get sos_default_sender_name;

  /// No description provided for @sos_sender_needs_help.
  ///
  /// In en, this message translates to:
  /// **'{sender} needs help'**
  String sos_sender_needs_help(String sender);

  /// No description provided for @sos_location_label.
  ///
  /// In en, this message translates to:
  /// **'Location: {latitude}, {longitude}'**
  String sos_location_label(String latitude, String longitude);

  /// No description provided for @sos_go_help.
  ///
  /// In en, this message translates to:
  /// **'Go Help'**
  String get sos_go_help;

  /// No description provided for @sos_close_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sos_close_tooltip;

  /// No description provided for @image_upload_error.
  ///
  /// In en, this message translates to:
  /// **'Error uploading image'**
  String get image_upload_error;

  /// No description provided for @delete_failed.
  ///
  /// In en, this message translates to:
  /// **'Delete operation failed'**
  String get delete_failed;

  /// No description provided for @like_failed.
  ///
  /// In en, this message translates to:
  /// **'Like operation failed'**
  String get like_failed;

  /// No description provided for @call_ended.
  ///
  /// In en, this message translates to:
  /// **'You ended the call.'**
  String get call_ended;

  /// No description provided for @call_ended_by_other.
  ///
  /// In en, this message translates to:
  /// **'The call was ended by the other party.'**
  String get call_ended_by_other;

  /// No description provided for @communities_preparing.
  ///
  /// In en, this message translates to:
  /// **'Communities Page is being prepared...'**
  String get communities_preparing;

  /// No description provided for @enter_min_characters.
  ///
  /// In en, this message translates to:
  /// **'Please enter at least {count} characters.'**
  String enter_min_characters(int count);

  /// No description provided for @post_shared.
  ///
  /// In en, this message translates to:
  /// **'Post shared!'**
  String get post_shared;

  /// No description provided for @new_post.
  ///
  /// In en, this message translates to:
  /// **'New Post'**
  String get new_post;

  /// No description provided for @write_description.
  ///
  /// In en, this message translates to:
  /// **'Write a description...'**
  String get write_description;

  /// No description provided for @already_in_ride.
  ///
  /// In en, this message translates to:
  /// **'You are already in an active ride...'**
  String get already_in_ride;

  /// No description provided for @permissions_not_granted.
  ///
  /// In en, this message translates to:
  /// **'Required permissions for the session were not granted.'**
  String get permissions_not_granted;

  /// No description provided for @group_creation_failed.
  ///
  /// In en, this message translates to:
  /// **'Group could not be created.'**
  String get group_creation_failed;

  /// No description provided for @group_creation_error.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while creating the group: {error}'**
  String group_creation_error(String error);

  /// No description provided for @joined_room_success.
  ///
  /// In en, this message translates to:
  /// **'Successfully joined the room'**
  String get joined_room_success;

  /// No description provided for @left_session_success.
  ///
  /// In en, this message translates to:
  /// **'Successfully left the session'**
  String get left_session_success;

  /// No description provided for @session_terminated_success.
  ///
  /// In en, this message translates to:
  /// **'Session terminated successfully'**
  String get session_terminated_success;

  /// No description provided for @settingsOperationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Operation successful'**
  String get settingsOperationSuccess;

  /// No description provided for @settingsOperationError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get settingsOperationError;

  /// No description provided for @accountSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account Security'**
  String get accountSecurity;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your current password'**
  String get changePasswordSubtitle;

  /// No description provided for @releaseStageBeta.
  ///
  /// In en, this message translates to:
  /// **'Beta'**
  String get releaseStageBeta;

  /// No description provided for @aboutAppHighlightsTitle.
  ///
  /// In en, this message translates to:
  /// **'What Helmove Offers?'**
  String get aboutAppHighlightsTitle;

  /// No description provided for @aboutAppDescription.
  ///
  /// In en, this message translates to:
  /// **'Helmove is an elite riding and communication ecosystem that blends motorcycle culture with advanced technology. Our platform was born from a vision to remove the technical limitations of traditional intercom systems, bringing seamless P2P voice architecture, sophisticated group management, and real-time location discipline together into a flawless experience. It is designed to make every moment on the road safer, more synchronized, and more premium.'**
  String get aboutAppDescription;

  /// No description provided for @developerTeamTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer Team'**
  String get developerTeamTitle;

  /// No description provided for @developerTeamMessage.
  ///
  /// In en, this message translates to:
  /// **'Built with love by motorcycle enthusiasts, for motorcycle enthusiasts.'**
  String get developerTeamMessage;

  /// No description provided for @connectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connectionSettings;

  /// No description provided for @wifiOnlyDownloads.
  ///
  /// In en, this message translates to:
  /// **'Download over Wi-Fi only'**
  String get wifiOnlyDownloads;

  /// No description provided for @mapUpdatesFor.
  ///
  /// In en, this message translates to:
  /// **'For map updates'**
  String get mapUpdatesFor;

  /// No description provided for @bluetoothDevices.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Devices'**
  String get bluetoothDevices;

  /// No description provided for @userInfoNotFound.
  ///
  /// In en, this message translates to:
  /// **'User info not found.'**
  String get userInfoNotFound;

  /// No description provided for @passwordUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Password could not be updated.'**
  String get passwordUpdateFailed;

  /// No description provided for @passwordUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated successfully. For your security, all sessions were closed. Please log in again.'**
  String get passwordUpdatedMessage;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @passwordStrengthHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a strong password to keep your account secure.'**
  String get passwordStrengthHint;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get currentPasswordLabel;

  /// No description provided for @currentPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password'**
  String get currentPasswordHint;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your current password'**
  String get currentPasswordRequired;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabel;

  /// No description provided for @newPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your new password'**
  String get newPasswordHint;

  /// No description provided for @confirmNewPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPasswordLabel;

  /// No description provided for @confirmNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your new password'**
  String get confirmNewPasswordHint;

  /// No description provided for @updatePasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePasswordButton;

  /// No description provided for @userUnblocked.
  ///
  /// In en, this message translates to:
  /// **'User unblocked'**
  String get userUnblocked;

  /// No description provided for @noBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'No blocked accounts.'**
  String get noBlockedUsers;

  /// No description provided for @unblockUser.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockUser;

  /// No description provided for @noBikesYet.
  ///
  /// In en, this message translates to:
  /// **'No motorcycles added yet.'**
  String get noBikesYet;

  /// No description provided for @userGarageEmpty.
  ///
  /// In en, this message translates to:
  /// **'This user\'s garage is empty.'**
  String get userGarageEmpty;

  /// No description provided for @addBike.
  ///
  /// In en, this message translates to:
  /// **'Add Motorcycle'**
  String get addBike;

  /// No description provided for @bottomNavDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get bottomNavDiscover;

  /// No description provided for @bottomNavRoutes.
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get bottomNavRoutes;

  /// No description provided for @bottomNavCommunication.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get bottomNavCommunication;

  /// No description provided for @shareSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to share?'**
  String get shareSheetTitle;

  /// No description provided for @shareSheetCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get shareSheetCameraTitle;

  /// No description provided for @shareSheetCameraSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a quick photo or video'**
  String get shareSheetCameraSubtitle;

  /// No description provided for @shareSheetGalleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get shareSheetGalleryTitle;

  /// No description provided for @shareSheetGallerySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose content from your library'**
  String get shareSheetGallerySubtitle;

  /// No description provided for @shareSheetJotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Jots'**
  String get shareSheetJotsTitle;

  /// No description provided for @shareSheetJotsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quickly jot down your thoughts'**
  String get shareSheetJotsSubtitle;

  /// No description provided for @communicationPermissionsRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone, Bluetooth, Location, and Call permissions are required for the full voice chat experience.'**
  String get communicationPermissionsRequired;

  /// No description provided for @feedbackCategoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get feedbackCategoryGeneral;

  /// No description provided for @feedbackCategoryBugReport.
  ///
  /// In en, this message translates to:
  /// **'Bug Report'**
  String get feedbackCategoryBugReport;

  /// No description provided for @feedbackCategoryFeatureRequest.
  ///
  /// In en, this message translates to:
  /// **'Feature Request'**
  String get feedbackCategoryFeatureRequest;

  /// No description provided for @feedbackCategoryUiImprovement.
  ///
  /// In en, this message translates to:
  /// **'UI Improvement'**
  String get feedbackCategoryUiImprovement;

  /// No description provided for @feedbackCategoryPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get feedbackCategoryPerformance;

  /// No description provided for @feedbackCategorySecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get feedbackCategorySecurity;

  /// No description provided for @feedbackCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feedbackCategoryOther;

  /// No description provided for @feedbackStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get feedbackStatusNew;

  /// No description provided for @feedbackStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get feedbackStatusRead;

  /// No description provided for @feedbackStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get feedbackStatusInProgress;

  /// No description provided for @feedbackStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get feedbackStatusCompleted;

  /// No description provided for @feedbackStatusWontFix.
  ///
  /// In en, this message translates to:
  /// **'Won\'t Fix'**
  String get feedbackStatusWontFix;

  /// No description provided for @copyrightTagline.
  ///
  /// In en, this message translates to:
  /// **'Advanced Communication and Social Rider Ecosystem'**
  String get copyrightTagline;

  /// No description provided for @copyrightHeader.
  ///
  /// In en, this message translates to:
  /// **'© {year} Helmove'**
  String copyrightHeader(int year);

  /// No description provided for @copyrightAllRightsReserved.
  ///
  /// In en, this message translates to:
  /// **'All rights reserved.'**
  String get copyrightAllRightsReserved;

  /// No description provided for @copyrightLegalNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal Notice'**
  String get copyrightLegalNoticeTitle;

  /// No description provided for @copyrightLegalNoticeContent.
  ///
  /// In en, this message translates to:
  /// **'All texts, graphics, logos, button icons, visuals, and software within the Helmove app are the property of Helmove and are protected by international copyright laws.'**
  String get copyrightLegalNoticeContent;

  /// No description provided for @copyrightReverseEngineeringTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse Engineering Prohibited'**
  String get copyrightReverseEngineeringTitle;

  /// No description provided for @copyrightReverseEngineeringContent.
  ///
  /// In en, this message translates to:
  /// **'Reverse engineering, decompiling, disassembling, or otherwise attempting to derive the source code or algorithms of this software is strictly prohibited. Such attempts will be considered a violation of intellectual property rights.'**
  String get copyrightReverseEngineeringContent;

  /// No description provided for @copyrightUsageRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage Rights'**
  String get copyrightUsageRightsTitle;

  /// No description provided for @copyrightUsageRightsContent.
  ///
  /// In en, this message translates to:
  /// **'This app and its content are for personal use only. Copying, reproducing, republishing, uploading, transmitting, or distributing content without Helmove\'s prior written permission is prohibited.'**
  String get copyrightUsageRightsContent;

  /// No description provided for @copyrightTrademarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Trademarks'**
  String get copyrightTrademarksTitle;

  /// No description provided for @copyrightTrademarksContent.
  ///
  /// In en, this message translates to:
  /// **'The Helmove logo and service marks are registered trademarks of Helmove. All other trademarks belong to their respective owners.'**
  String get copyrightTrademarksContent;

  /// No description provided for @copyrightOpenSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get copyrightOpenSourceTitle;

  /// No description provided for @copyrightOpenSourceDescription.
  ///
  /// In en, this message translates to:
  /// **'Helmove is developed using great open-source software and original architectural planning.'**
  String get copyrightOpenSourceDescription;

  /// No description provided for @privacyLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last Updated: March 6, 2026'**
  String get privacyLastUpdated;

  /// No description provided for @privacySection1Title.
  ///
  /// In en, this message translates to:
  /// **'1. Introduction'**
  String get privacySection1Title;

  /// No description provided for @privacySection1Content.
  ///
  /// In en, this message translates to:
  /// **'At Helmove, we value your privacy. This privacy policy explains how your data is collected, used, and protected when you use our app.'**
  String get privacySection1Content;

  /// No description provided for @privacySection2Title.
  ///
  /// In en, this message translates to:
  /// **'2. Data We Collect'**
  String get privacySection2Title;

  /// No description provided for @privacySection2Content.
  ///
  /// In en, this message translates to:
  /// **'When you use our app, we may collect the following data:\\n\\n- Profile Information: Your name, email address, and profile photo.\\n- Location Data: To share your location with other riders during group rides (when Ghost Mode is off).\\n- Media: Posts, \'jots\', and photos you share.\\n- Device Information: Technical data required for app performance and error tracking.'**
  String get privacySection2Content;

  /// No description provided for @privacySection3Title.
  ///
  /// In en, this message translates to:
  /// **'3. How We Use Data'**
  String get privacySection3Title;

  /// No description provided for @privacySection3Content.
  ///
  /// In en, this message translates to:
  /// **'We use the data we collect for the following purposes:\\n\\n- Provide communication features (voice sessions, messaging).\\n- Improve ride safety and group coordination.\\n- Personalize and enhance the app experience.\\n- Resolve technical issues and ensure security.'**
  String get privacySection3Content;

  /// No description provided for @privacySection4Title.
  ///
  /// In en, this message translates to:
  /// **'4. Data Sharing'**
  String get privacySection4Title;

  /// No description provided for @privacySection4Content.
  ///
  /// In en, this message translates to:
  /// **'Your data is not shared with third parties for advertising purposes except where required by law. For voice communication, infrastructure providers like LiveKit may process only the necessary technical identifiers.'**
  String get privacySection4Content;

  /// No description provided for @privacySection5Title.
  ///
  /// In en, this message translates to:
  /// **'5. Your Rights'**
  String get privacySection5Title;

  /// No description provided for @privacySection5Content.
  ///
  /// In en, this message translates to:
  /// **'You can edit your profile, access your data, or request deletion of your account and personal data at any time. You can also disable location sharing at any time from privacy settings.'**
  String get privacySection5Content;

  /// No description provided for @privacySection6Title.
  ///
  /// In en, this message translates to:
  /// **'6. Contact'**
  String get privacySection6Title;

  /// No description provided for @privacySection6Content.
  ///
  /// In en, this message translates to:
  /// **'If you have questions about our privacy policy, you can reach us at support@Helmove.app.'**
  String get privacySection6Content;

  /// No description provided for @privacyWebInfoText.
  ///
  /// In en, this message translates to:
  /// **'For more information, please visit our website.'**
  String get privacyWebInfoText;

  /// No description provided for @privacyWebLinkText.
  ///
  /// In en, this message translates to:
  /// **'Helmove Privacy Policy'**
  String get privacyWebLinkText;

  /// No description provided for @privacyBottomBannerText.
  ///
  /// In en, this message translates to:
  /// **'Helmove Safe Riding Platform'**
  String get privacyBottomBannerText;

  /// No description provided for @supportVisitWebsite.
  ///
  /// In en, this message translates to:
  /// **'You can visit our website for more information.'**
  String get supportVisitWebsite;

  /// No description provided for @quickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActionsTitle;

  /// No description provided for @quickActionFreeRide.
  ///
  /// In en, this message translates to:
  /// **'Free Ride'**
  String get quickActionFreeRide;

  /// No description provided for @quickActionFreeRideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ride without a route — your track is recorded in the background'**
  String get quickActionFreeRideSubtitle;

  /// No description provided for @quickActionDiscoverGroups.
  ///
  /// In en, this message translates to:
  /// **'Discover Group Rides'**
  String get quickActionDiscoverGroups;

  /// No description provided for @quickActionDiscoverGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find and join ride groups near you'**
  String get quickActionDiscoverGroupsSubtitle;

  /// No description provided for @quickActionMyRoutes.
  ///
  /// In en, this message translates to:
  /// **'My Routes'**
  String get quickActionMyRoutes;

  /// No description provided for @quickActionMyRoutesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your past rides and saved routes'**
  String get quickActionMyRoutesSubtitle;

  /// No description provided for @roamingModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Roaming Mode'**
  String get roamingModeTitle;

  /// No description provided for @roamingModeTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn Off Roaming Mode'**
  String get roamingModeTurnOff;

  /// No description provided for @roamingModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See nearby riders, say hi, meet up'**
  String get roamingModeSubtitle;

  /// No description provided for @roamingModeStopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing your location'**
  String get roamingModeStopSharing;

  /// No description provided for @roamingModeTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Roaming mode turned off.'**
  String get roamingModeTurnedOff;

  /// No description provided for @roamingModeNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Roaming mode requires location permission.'**
  String get roamingModeNeedsLocation;

  /// No description provided for @roamingModeTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'Roaming mode is on — ride safe!'**
  String get roamingModeTurnedOn;

  /// No description provided for @roamingModeStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start roaming mode. Check your connection and location settings.'**
  String get roamingModeStartFailed;

  /// No description provided for @myRoutesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Routes'**
  String get myRoutesTitle;

  /// No description provided for @myRoutesTabHistory.
  ///
  /// In en, this message translates to:
  /// **'Ride History'**
  String get myRoutesTabHistory;

  /// No description provided for @myRoutesTabPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned Routes'**
  String get myRoutesTabPlanned;

  /// No description provided for @rideHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No ride history yet'**
  String get rideHistoryEmptyTitle;

  /// No description provided for @rideHistoryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'It will show up here once you go for a ride.'**
  String get rideHistoryEmptySubtitle;

  /// No description provided for @plannedRoutesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved routes'**
  String get plannedRoutesEmptyTitle;

  /// No description provided for @plannedRoutesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Routes you pick with \"Use this route\"\nwhile exploring are stored here.'**
  String get plannedRoutesEmptySubtitle;

  /// No description provided for @routeSharedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your route has been shared!'**
  String get routeSharedSuccess;

  /// No description provided for @viewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewAction;

  /// No description provided for @deleteRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Ride'**
  String get deleteRideTitle;

  /// No description provided for @deleteRideMessage.
  ///
  /// In en, this message translates to:
  /// **'This ride record will be permanently deleted. Are you sure?'**
  String get deleteRideMessage;

  /// No description provided for @giveUp.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get giveUp;

  /// No description provided for @sharedBadge.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get sharedBadge;

  /// No description provided for @viewRouteAction.
  ///
  /// In en, this message translates to:
  /// **'View Route'**
  String get viewRouteAction;

  /// No description provided for @exportAsGpx.
  ///
  /// In en, this message translates to:
  /// **'Export as GPX'**
  String get exportAsGpx;

  /// No description provided for @deleteRideAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Ride'**
  String get deleteRideAction;

  /// No description provided for @deleteRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Route'**
  String get deleteRouteTitle;

  /// No description provided for @deleteRouteMessage.
  ///
  /// In en, this message translates to:
  /// **'This route will be removed from your saved routes. Are you sure?'**
  String get deleteRouteMessage;

  /// No description provided for @savedOnPrefix.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedOnPrefix;

  /// No description provided for @openOnMap.
  ///
  /// In en, this message translates to:
  /// **'Open on Map'**
  String get openOnMap;

  /// No description provided for @deleteRouteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Route'**
  String get deleteRouteAction;

  /// No description provided for @tryAgainButton.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgainButton;

  /// No description provided for @rideHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Ride History'**
  String get rideHistoryTitle;

  /// No description provided for @rideHistoryNoSavedRoutes.
  ///
  /// In en, this message translates to:
  /// **'No saved routes yet'**
  String get rideHistoryNoSavedRoutes;

  /// No description provided for @rideHistoryStartFromMap.
  ///
  /// In en, this message translates to:
  /// **'You can start recording from the map page.'**
  String get rideHistoryStartFromMap;

  /// No description provided for @freeRideSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Free Ride'**
  String get freeRideSheetTitle;

  /// No description provided for @freeRideSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your route will be recorded in the background. Start when you\'re ready.'**
  String get freeRideSheetSubtitle;

  /// No description provided for @gpsSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching for GPS...'**
  String get gpsSearching;

  /// No description provided for @gpsReady.
  ///
  /// In en, this message translates to:
  /// **'GPS ready'**
  String get gpsReady;

  /// No description provided for @gpsNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission required'**
  String get gpsNeedsPermission;

  /// No description provided for @gpsServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location service is off'**
  String get gpsServiceOff;

  /// No description provided for @startAction.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startAction;

  /// No description provided for @grantLocationPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Location Permission'**
  String get grantLocationPermission;

  /// No description provided for @openLocationService.
  ///
  /// In en, this message translates to:
  /// **'Turn On Location Service'**
  String get openLocationService;

  /// No description provided for @rideStyleCurves.
  ///
  /// In en, this message translates to:
  /// **'Curves'**
  String get rideStyleCurves;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get locationServicesDisabled;

  /// No description provided for @locationPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Location permission required.'**
  String get locationPermissionRequired;

  /// No description provided for @discoverRidesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Group Rides'**
  String get discoverRidesTitle;

  /// No description provided for @discoverRidesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search rides...'**
  String get discoverRidesSearchHint;

  /// No description provided for @searchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchAction;

  /// No description provided for @nearbyAction.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearbyAction;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFilters;

  /// No description provided for @allDifficulties.
  ///
  /// In en, this message translates to:
  /// **'All difficulties'**
  String get allDifficulties;

  /// No description provided for @allStyles.
  ///
  /// In en, this message translates to:
  /// **'All styles'**
  String get allStyles;

  /// No description provided for @noMapData.
  ///
  /// In en, this message translates to:
  /// **'No map data'**
  String get noMapData;

  /// No description provided for @statDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get statDuration;

  /// No description provided for @statAvgSpeed.
  ///
  /// In en, this message translates to:
  /// **'Avg. Speed'**
  String get statAvgSpeed;

  /// No description provided for @statMaxSpeed.
  ///
  /// In en, this message translates to:
  /// **'Max Speed'**
  String get statMaxSpeed;

  /// No description provided for @speedUnitKmh.
  ///
  /// In en, this message translates to:
  /// **'km/h'**
  String get speedUnitKmh;

  /// No description provided for @gpsPointsRecorded.
  ///
  /// In en, this message translates to:
  /// **'{count} GPS points recorded'**
  String gpsPointsRecorded(int count);

  /// No description provided for @detailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load details: {message}'**
  String detailLoadFailed(String message);

  /// No description provided for @pastRoutes.
  ///
  /// In en, this message translates to:
  /// **'Ride History'**
  String get pastRoutes;

  /// No description provided for @pastRoutesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See the rides you recorded'**
  String get pastRoutesSubtitle;

  /// No description provided for @bluetoothDevicesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load Bluetooth devices. Please try again.'**
  String get bluetoothDevicesLoadFailed;

  /// No description provided for @bluetoothPermissionsHint.
  ///
  /// In en, this message translates to:
  /// **'Grant microphone and Bluetooth permissions to list devices.'**
  String get bluetoothPermissionsHint;

  /// No description provided for @privacySettingsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings updated'**
  String get privacySettingsUpdated;

  /// No description provided for @unitSettingsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Unit settings updated'**
  String get unitSettingsUpdated;

  /// No description provided for @mapSettingsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Map settings updated'**
  String get mapSettingsUpdated;

  /// No description provided for @bikeLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Your current plan allows up to {limit} motorcycles.'**
  String bikeLimitReached(int limit);

  /// No description provided for @bikeLimitReachedPlus.
  ///
  /// In en, this message translates to:
  /// **'Your Plus plan allows up to {limit} motorcycles.'**
  String bikeLimitReachedPlus(int limit);

  /// No description provided for @groupChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Group Chat'**
  String get groupChatTitle;

  /// No description provided for @groupChatHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message...'**
  String get groupChatHint;

  /// No description provided for @groupChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Start planning the ride — send the first one!'**
  String get groupChatEmpty;

  /// No description provided for @groupChatOpen.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get groupChatOpen;

  /// No description provided for @noRouteYet.
  ///
  /// In en, this message translates to:
  /// **'No route has been set for this ride yet.'**
  String get noRouteYet;

  /// No description provided for @noRouteYetOrganizer.
  ///
  /// In en, this message translates to:
  /// **'No route has been set for this ride yet. Add one so participants can see the way.'**
  String get noRouteYetOrganizer;

  /// No description provided for @createRoute.
  ///
  /// In en, this message translates to:
  /// **'Create Route'**
  String get createRoute;

  /// No description provided for @routeSaved.
  ///
  /// In en, this message translates to:
  /// **'Route saved'**
  String get routeSaved;

  /// No description provided for @bikeLimitUpgradeHint.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to {tier} for more.'**
  String bikeLimitUpgradeHint(String tier);

  /// No description provided for @bluetoothPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission required'**
  String get bluetoothPermissionRequired;

  /// No description provided for @openAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open App Settings'**
  String get openAppSettings;

  /// No description provided for @motorcycleLimitReachedTitle.
  ///
  /// In en, this message translates to:
  /// **'Motorcycle limit reached'**
  String get motorcycleLimitReachedTitle;

  /// No description provided for @bluetoothDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Devices'**
  String get bluetoothDevicesTitle;

  /// No description provided for @audioInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get audioInputLabel;

  /// No description provided for @audioOutputLabel.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get audioOutputLabel;

  /// No description provided for @noAudioDevicesFound.
  ///
  /// In en, this message translates to:
  /// **'No audio devices found. Check your Bluetooth connection.'**
  String get noAudioDevicesFound;

  /// No description provided for @unknownDevice.
  ///
  /// In en, this message translates to:
  /// **'Unknown Device'**
  String get unknownDevice;

  /// No description provided for @routeTypeForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get routeTypeForest;

  /// No description provided for @routeTypeSlope.
  ///
  /// In en, this message translates to:
  /// **'Slope'**
  String get routeTypeSlope;

  /// No description provided for @routeTypeMountain.
  ///
  /// In en, this message translates to:
  /// **'Mountain'**
  String get routeTypeMountain;

  /// No description provided for @routeTypeCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get routeTypeCity;

  /// No description provided for @routeTypeSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get routeTypeSpeed;

  /// No description provided for @routeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give your route a name.'**
  String get routeNameRequired;

  /// No description provided for @routeRatingRequired.
  ///
  /// In en, this message translates to:
  /// **'You need to rate your route.'**
  String get routeRatingRequired;

  /// No description provided for @shareRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Route'**
  String get shareRouteTitle;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @routeNameLabelRequired.
  ///
  /// In en, this message translates to:
  /// **'Route name (required)'**
  String get routeNameLabelRequired;

  /// No description provided for @routeNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Coastal ride to Şile'**
  String get routeNameHint;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// No description provided for @routeDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Road conditions, scenery, rest stops...'**
  String get routeDescriptionHint;

  /// No description provided for @rateYourRouteRequired.
  ///
  /// In en, this message translates to:
  /// **'Rate your route (required)'**
  String get rateYourRouteRequired;

  /// No description provided for @routeTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Route type'**
  String get routeTypeLabel;

  /// No description provided for @publicToggle.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get publicToggle;

  /// No description provided for @publicToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When off, only you can see it'**
  String get publicToggleSubtitle;

  /// No description provided for @showSpeedStats.
  ///
  /// In en, this message translates to:
  /// **'Show speed stats'**
  String get showSpeedStats;

  /// No description provided for @showSpeedStatsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When off, avg./max speed stays hidden from others'**
  String get showSpeedStatsSubtitle;

  /// No description provided for @sharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing...'**
  String get sharing;

  /// No description provided for @routeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Route name'**
  String get routeNameLabel;

  /// No description provided for @editRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Route'**
  String get editRouteTitle;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @gpxReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the GPX file.'**
  String get gpxReadFailed;

  /// No description provided for @discoverOnHelmove.
  ///
  /// In en, this message translates to:
  /// **'Discover it on helmove!'**
  String get discoverOnHelmove;

  /// No description provided for @gpxImport.
  ///
  /// In en, this message translates to:
  /// **'Import GPX'**
  String get gpxImport;

  /// No description provided for @startRiding.
  ///
  /// In en, this message translates to:
  /// **'Start Riding'**
  String get startRiding;

  /// No description provided for @routeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search routes (name, city)...'**
  String get routeSearchHint;

  /// No description provided for @discoverTab.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverTab;

  /// No description provided for @noSharedRoutesYet.
  ///
  /// In en, this message translates to:
  /// **'No shared routes yet'**
  String get noSharedRoutesYet;

  /// No description provided for @noSharedRoutesHint.
  ///
  /// In en, this message translates to:
  /// **'Record a route with \"Start Riding\" and be the first to share!'**
  String get noSharedRoutesHint;

  /// No description provided for @deleteCommentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Comment'**
  String get deleteCommentTitle;

  /// No description provided for @deleteCommentMessage.
  ///
  /// In en, this message translates to:
  /// **'This comment will be permanently deleted. Are you sure?'**
  String get deleteCommentMessage;

  /// No description provided for @noCommentsYetPrompt.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.\nBe the first to write one!'**
  String get noCommentsYetPrompt;

  /// No description provided for @writeCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment...'**
  String get writeCommentHint;

  /// No description provided for @photosCounter.
  ///
  /// In en, this message translates to:
  /// **'Photos ({current}/{max})'**
  String photosCounter(int current, int max);

  /// No description provided for @routeRemoved.
  ///
  /// In en, this message translates to:
  /// **'Route removed.'**
  String get routeRemoved;

  /// No description provided for @routeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the route.'**
  String get routeLoadFailed;

  /// No description provided for @removeRoute.
  ///
  /// In en, this message translates to:
  /// **'Remove Route'**
  String get removeRoute;

  /// No description provided for @planThisRoute.
  ///
  /// In en, this message translates to:
  /// **'Plan This Route'**
  String get planThisRoute;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @comment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get comment;

  /// No description provided for @routeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get routeStart;

  /// No description provided for @routeEnd.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get routeEnd;

  /// No description provided for @routeSavedToMyRoutes.
  ///
  /// In en, this message translates to:
  /// **'Route saved. You can find it under My Routes.'**
  String get routeSavedToMyRoutes;

  /// No description provided for @routeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Route updated.'**
  String get routeUpdated;

  /// No description provided for @removeRouteMessage.
  ///
  /// In en, this message translates to:
  /// **'This shared route will be permanently removed. Are you sure?'**
  String get removeRouteMessage;

  /// No description provided for @removeAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// No description provided for @pinchToZoom.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom'**
  String get pinchToZoom;

  /// No description provided for @routeOwner.
  ///
  /// In en, this message translates to:
  /// **'Route owner'**
  String get routeOwner;

  /// No description provided for @notRated.
  ///
  /// In en, this message translates to:
  /// **'Not rated'**
  String get notRated;

  /// No description provided for @yourRating.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get yourRating;

  /// No description provided for @ownerRating.
  ///
  /// In en, this message translates to:
  /// **'Owner\'s rating'**
  String get ownerRating;

  /// No description provided for @myCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'My Current Location'**
  String get myCurrentLocation;

  /// No description provided for @useGpsAsStart.
  ///
  /// In en, this message translates to:
  /// **'Use your GPS location as the starting point'**
  String get useGpsAsStart;

  /// No description provided for @typeStartPoint.
  ///
  /// In en, this message translates to:
  /// **'Type the starting point'**
  String get typeStartPoint;

  /// No description provided for @typeDestination.
  ///
  /// In en, this message translates to:
  /// **'Type where you want to go'**
  String get typeDestination;

  /// No description provided for @liveBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveBroadcast;

  /// No description provided for @unfinishedRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Unfinished Ride'**
  String get unfinishedRideTitle;

  /// No description provided for @unfinishedRideMessage.
  ///
  /// In en, this message translates to:
  /// **'An unfinished ride of {distance} was found. Would you like to save it?'**
  String unfinishedRideMessage(String distance);

  /// No description provided for @rideSaved.
  ///
  /// In en, this message translates to:
  /// **'Ride saved.'**
  String get rideSaved;

  /// No description provided for @rideSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the ride.'**
  String get rideSaveFailed;

  /// No description provided for @liveShareStopped.
  ///
  /// In en, this message translates to:
  /// **'Live location sharing stopped.'**
  String get liveShareStopped;

  /// No description provided for @liveSharePlusOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Live location sharing is for Plus members'**
  String get liveSharePlusOnlyTitle;

  /// No description provided for @liveSharePlusOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'You need Plus to share your ride via link and let friends follow you live.'**
  String get liveSharePlusOnlyMessage;

  /// No description provided for @liveShareStarted.
  ///
  /// In en, this message translates to:
  /// **'Live location sharing started — ride safe!'**
  String get liveShareStarted;

  /// No description provided for @liveShareStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start live location sharing. Check your connection and location settings.'**
  String get liveShareStartFailed;

  /// No description provided for @rideSavedSharePrompt.
  ///
  /// In en, this message translates to:
  /// **'Ride saved. Want to share your route?'**
  String get rideSavedSharePrompt;

  /// No description provided for @routeLabelSuffix.
  ///
  /// In en, this message translates to:
  /// **'{label} route'**
  String routeLabelSuffix(String label);

  /// No description provided for @clearRoute.
  ///
  /// In en, this message translates to:
  /// **'Clear route'**
  String get clearRoute;

  /// No description provided for @getReady.
  ///
  /// In en, this message translates to:
  /// **'get ready...'**
  String get getReady;

  /// No description provided for @rideSafe.
  ///
  /// In en, this message translates to:
  /// **'ride safe!'**
  String get rideSafe;

  /// No description provided for @recordingRouteWithSpeed.
  ///
  /// In en, this message translates to:
  /// **'Recording route · {speed} {unit}'**
  String recordingRouteWithSpeed(String speed, String unit);

  /// No description provided for @recordingRoute.
  ///
  /// In en, this message translates to:
  /// **'Recording route'**
  String get recordingRoute;

  /// No description provided for @finishAction.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishAction;

  /// No description provided for @locationSharingOn.
  ///
  /// In en, this message translates to:
  /// **'Location sharing on'**
  String get locationSharingOn;

  /// No description provided for @locationSharingOff.
  ///
  /// In en, this message translates to:
  /// **'Location sharing off'**
  String get locationSharingOff;

  /// No description provided for @createRouteFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a route first.'**
  String get createRouteFirst;

  /// No description provided for @routeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Route is invalid.'**
  String get routeInvalid;

  /// No description provided for @routeSentToGroup.
  ///
  /// In en, this message translates to:
  /// **'Route sent to the group.'**
  String get routeSentToGroup;

  /// No description provided for @routeSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the route.'**
  String get routeSendFailed;

  /// No description provided for @selectStartAndDestinationFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a start and destination, then create a route.'**
  String get selectStartAndDestinationFirst;

  /// No description provided for @useThisRoute.
  ///
  /// In en, this message translates to:
  /// **'Use this route'**
  String get useThisRoute;

  /// No description provided for @selectRoute.
  ///
  /// In en, this message translates to:
  /// **'Select a route'**
  String get selectRoute;

  /// No description provided for @startRecordingRide.
  ///
  /// In en, this message translates to:
  /// **'Start recording your ride'**
  String get startRecordingRide;

  /// No description provided for @selectedLocation.
  ///
  /// In en, this message translates to:
  /// **'Selected Location'**
  String get selectedLocation;

  /// No description provided for @routeBadgeFastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get routeBadgeFastest;

  /// No description provided for @routeBadgeTollFree.
  ///
  /// In en, this message translates to:
  /// **'Toll-Free'**
  String get routeBadgeTollFree;

  /// No description provided for @mapSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Map Settings'**
  String get mapSettingsTitle;

  /// No description provided for @mapTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Map Type'**
  String get mapTypeLabel;

  /// No description provided for @puckAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Bike Appearance'**
  String get puckAppearanceTitle;

  /// No description provided for @puckAppearanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your bike on the map'**
  String get puckAppearanceSubtitle;

  /// No description provided for @stopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// No description provided for @shareMyLiveLocation.
  ///
  /// In en, this message translates to:
  /// **'Share my live location'**
  String get shareMyLiveLocation;

  /// No description provided for @yourRideIsLive.
  ///
  /// In en, this message translates to:
  /// **'Your ride is live'**
  String get yourRideIsLive;

  /// No description provided for @yourRideIsLiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can follow your ride live'**
  String get yourRideIsLiveSubtitle;

  /// No description provided for @continueOnRoute.
  ///
  /// In en, this message translates to:
  /// **'Continue on route'**
  String get continueOnRoute;

  /// No description provided for @riderLabel.
  ///
  /// In en, this message translates to:
  /// **'Rider'**
  String get riderLabel;

  /// No description provided for @someoneSpeaking.
  ///
  /// In en, this message translates to:
  /// **'{name} is speaking'**
  String someoneSpeaking(String name);

  /// No description provided for @youAreSpeaking.
  ///
  /// In en, this message translates to:
  /// **'You are speaking'**
  String get youAreSpeaking;

  /// No description provided for @multipleSpeaking.
  ///
  /// In en, this message translates to:
  /// **'{first} +{others} speaking'**
  String multipleSpeaking(String first, int others);

  /// No description provided for @puckLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load bike appearances. Check your internet connection.'**
  String get puckLoadFailed;

  /// No description provided for @puckPremiumOnly.
  ///
  /// In en, this message translates to:
  /// **'This appearance is for premium members.'**
  String get puckPremiumOnly;

  /// No description provided for @puckSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the appearance, try again.'**
  String get puckSaveFailed;

  /// No description provided for @puckPickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the bike that represents you on the map.'**
  String get puckPickerSubtitle;

  /// No description provided for @puckNoneAvailable.
  ///
  /// In en, this message translates to:
  /// **'No appearance is available right now.'**
  String get puckNoneAvailable;

  /// No description provided for @onRoutePoisTitle.
  ///
  /// In en, this message translates to:
  /// **'Points Along the Route'**
  String get onRoutePoisTitle;

  /// No description provided for @mapStyleModern.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get mapStyleModern;

  /// No description provided for @mapStyleSatellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite'**
  String get mapStyleSatellite;

  /// No description provided for @mapStyleNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get mapStyleNavigation;

  /// No description provided for @map_error_select_start_end.
  ///
  /// In en, this message translates to:
  /// **'Select a start and an end.'**
  String get map_error_select_start_end;

  /// No description provided for @map_error_suggestions_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not load search suggestions.'**
  String get map_error_suggestions_failed;

  /// No description provided for @map_error_route_fetch_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch the route.'**
  String get map_error_route_fetch_failed;

  /// No description provided for @map_error_route_not_found.
  ///
  /// In en, this message translates to:
  /// **'Route not found'**
  String get map_error_route_not_found;

  /// No description provided for @map_error_create_route_first.
  ///
  /// In en, this message translates to:
  /// **'Create a route first.'**
  String get map_error_create_route_first;

  /// No description provided for @map_error_location_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get your location. Check GPS and location permission.'**
  String get map_error_location_unavailable;

  /// No description provided for @yourCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Your Current Location'**
  String get yourCurrentLocation;

  /// No description provided for @ignore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get ignore;

  /// No description provided for @gpxRouteDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get the route data.'**
  String get gpxRouteDataUnavailable;

  /// No description provided for @gpxNothingToExport.
  ///
  /// In en, this message translates to:
  /// **'This route has no data to export.'**
  String get gpxNothingToExport;

  /// No description provided for @gpxFileCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the GPX file.'**
  String get gpxFileCreateFailed;

  /// No description provided for @gpxGateTitle.
  ///
  /// In en, this message translates to:
  /// **'GPX Route Transfer'**
  String get gpxGateTitle;

  /// No description provided for @gpxGateDescription.
  ///
  /// In en, this message translates to:
  /// **'Import GPX routes into helmove and share your own rides with Garmin, Strava or your friends.'**
  String get gpxGateDescription;

  /// No description provided for @gpxSavedToMyRoutes.
  ///
  /// In en, this message translates to:
  /// **'Route saved to My Routes.'**
  String get gpxSavedToMyRoutes;

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @gpxPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'GPX Preview'**
  String get gpxPreviewTitle;

  /// No description provided for @gpxRouteNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Şile Coastal Ride'**
  String get gpxRouteNameHint;

  /// No description provided for @saveToMyRoutes.
  ///
  /// In en, this message translates to:
  /// **'Save to My Routes'**
  String get saveToMyRoutes;

  /// No description provided for @pointsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} points'**
  String pointsCount(int count);

  /// No description provided for @stopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stops'**
  String stopsCount(int count);

  /// No description provided for @gpxSimplifiedNote.
  ///
  /// In en, this message translates to:
  /// **'{raw} points were simplified to {fitted} — the shape of the route was preserved.'**
  String gpxSimplifiedNote(int raw, int fitted);

  /// No description provided for @gpxMergedSegmentsNote.
  ///
  /// In en, this message translates to:
  /// **'The file had {count} separate segments; they were merged into a single route.'**
  String gpxMergedSegmentsNote(int count);

  /// No description provided for @gpxNoTrackNote.
  ///
  /// In en, this message translates to:
  /// **'This file has no drawn track; the waypoints were connected in order.'**
  String get gpxNoTrackNote;

  /// No description provided for @gpxWaypointLimitNote.
  ///
  /// In en, this message translates to:
  /// **'The first {limit} stops were kept ({total} stops were present).'**
  String gpxWaypointLimitNote(int limit, int total);

  /// No description provided for @gpxSourceTrack.
  ///
  /// In en, this message translates to:
  /// **'Recorded track'**
  String get gpxSourceTrack;

  /// No description provided for @gpxSourceRoute.
  ///
  /// In en, this message translates to:
  /// **'Planned route'**
  String get gpxSourceRoute;

  /// No description provided for @gpxSourceWaypoints.
  ///
  /// In en, this message translates to:
  /// **'Waypoints'**
  String get gpxSourceWaypoints;

  /// No description provided for @routeFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get routeFinish;

  /// No description provided for @gpxRouteDefaultName.
  ///
  /// In en, this message translates to:
  /// **'GPX route'**
  String get gpxRouteDefaultName;

  /// No description provided for @invalidInviteInfo.
  ///
  /// In en, this message translates to:
  /// **'Invalid Invite Info'**
  String get invalidInviteInfo;

  /// No description provided for @sosPlusOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'SOS is a Plus feature'**
  String get sosPlusOnlyTitle;

  /// No description provided for @sosPlusOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'You need Plus to send an emergency SOS alert.'**
  String get sosPlusOnlyMessage;

  /// No description provided for @createRidePlusOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Creating group rides is a Plus feature'**
  String get createRidePlusOnlyTitle;

  /// No description provided for @createRidePlusOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'Free members can join group rides. Upgrade to Plus to create new groups.'**
  String get createRidePlusOnlyMessage;

  /// No description provided for @intercomPlusOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice intercom is a Plus feature'**
  String get intercomPlusOnlyTitle;

  /// No description provided for @intercomPlusOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'You need Plus for live voice chat in a group. Free members can view the group, but the microphone is Plus-only.'**
  String get intercomPlusOnlyMessage;

  /// No description provided for @noRouteSelected.
  ///
  /// In en, this message translates to:
  /// **'No Route Selected'**
  String get noRouteSelected;

  /// No description provided for @routeLabel.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get routeLabel;

  /// No description provided for @startDateAndTime.
  ///
  /// In en, this message translates to:
  /// **'Start Date & Time'**
  String get startDateAndTime;

  /// No description provided for @planRouteHint.
  ///
  /// In en, this message translates to:
  /// **'Plan the route (start + destination)'**
  String get planRouteHint;

  /// No description provided for @rideInfoNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Ride details have not loaded yet.'**
  String get rideInfoNotLoaded;

  /// No description provided for @invitedToGroupRide.
  ///
  /// In en, this message translates to:
  /// **'You have been invited to this group ride'**
  String get invitedToGroupRide;

  /// No description provided for @acceptAction.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptAction;

  /// No description provided for @startRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Start Ride'**
  String get startRideTitle;

  /// No description provided for @startRideConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start the ride? All participants will see that the ride has begun.'**
  String get startRideConfirm;

  /// No description provided for @endRideTitle.
  ///
  /// In en, this message translates to:
  /// **'End Ride'**
  String get endRideTitle;

  /// No description provided for @endRideConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark the ride as completed? This cannot be undone.'**
  String get endRideConfirm;

  /// No description provided for @cancelRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Ride'**
  String get cancelRideTitle;

  /// No description provided for @cancelRideConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel the ride? All participants will be notified. This cannot be undone.'**
  String get cancelRideConfirm;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @noIntercom.
  ///
  /// In en, this message translates to:
  /// **'No Intercom'**
  String get noIntercom;

  /// No description provided for @rideCompletedNotice.
  ///
  /// In en, this message translates to:
  /// **'This ride is completed.'**
  String get rideCompletedNotice;

  /// No description provided for @rideCancelledNotice.
  ///
  /// In en, this message translates to:
  /// **'This ride was cancelled.'**
  String get rideCancelledNotice;

  /// No description provided for @rideStatusPlanning.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get rideStatusPlanning;

  /// No description provided for @rideStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get rideStatusReady;

  /// No description provided for @rideStatusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get rideStatusLive;

  /// No description provided for @rideStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get rideStatusCompleted;

  /// No description provided for @rideStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get rideStatusCancelled;

  /// No description provided for @inspectRoute.
  ///
  /// In en, this message translates to:
  /// **'View Route'**
  String get inspectRoute;

  /// No description provided for @joinRequests.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get joinRequests;

  /// No description provided for @joinRequestsWithCount.
  ///
  /// In en, this message translates to:
  /// **'Join requests ({count})'**
  String joinRequestsWithCount(int count);

  /// No description provided for @noJoinRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No join requests yet.'**
  String get noJoinRequestsYet;

  /// No description provided for @joinVoice.
  ///
  /// In en, this message translates to:
  /// **'Join Voice'**
  String get joinVoice;

  /// No description provided for @voiceConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to voice'**
  String get voiceConnected;

  /// No description provided for @speakingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} speaking'**
  String speakingCount(int count);

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get connecting;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get reconnecting;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Connection error'**
  String get connectionError;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing...'**
  String get preparing;

  /// No description provided for @rideDetailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load ride details.'**
  String get rideDetailLoadFailed;

  /// No description provided for @shareOnFeed.
  ///
  /// In en, this message translates to:
  /// **'Share on Feed'**
  String get shareOnFeed;

  /// No description provided for @rideSharedOnFeed.
  ///
  /// In en, this message translates to:
  /// **'Ride shared on the feed!'**
  String get rideSharedOnFeed;

  /// No description provided for @participantLabel.
  ///
  /// In en, this message translates to:
  /// **'Participant'**
  String get participantLabel;

  /// No description provided for @estimatedDistance.
  ///
  /// In en, this message translates to:
  /// **'Estimated distance'**
  String get estimatedDistance;

  /// No description provided for @estimatedDuration.
  ///
  /// In en, this message translates to:
  /// **'Estimated duration'**
  String get estimatedDuration;

  /// No description provided for @organizer.
  ///
  /// In en, this message translates to:
  /// **'Organizer'**
  String get organizer;

  /// No description provided for @participantsWithCount.
  ///
  /// In en, this message translates to:
  /// **'Participants ({count})'**
  String participantsWithCount(int count);

  /// No description provided for @pendingRequestsWithCount.
  ///
  /// In en, this message translates to:
  /// **'Pending requests ({count})'**
  String pendingRequestsWithCount(int count);

  /// No description provided for @manageRide.
  ///
  /// In en, this message translates to:
  /// **'Manage Ride'**
  String get manageRide;

  /// No description provided for @joinedStatus.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joinedStatus;

  /// No description provided for @leaveAction.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveAction;

  /// No description provided for @awaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get awaitingApproval;

  /// No description provided for @withdrawRequest.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request'**
  String get withdrawRequest;

  /// No description provided for @joinRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Your join request was rejected'**
  String get joinRequestRejected;

  /// No description provided for @rideFull.
  ///
  /// In en, this message translates to:
  /// **'Ride is full'**
  String get rideFull;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sending;

  /// No description provided for @rejoin.
  ///
  /// In en, this message translates to:
  /// **'Rejoin'**
  String get rejoin;

  /// No description provided for @leaveRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave ride'**
  String get leaveRideTitle;

  /// No description provided for @leaveRideConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave this ride?'**
  String get leaveRideConfirm;

  /// No description provided for @joinRideTitle.
  ///
  /// In en, this message translates to:
  /// **'Join ride'**
  String get joinRideTitle;

  /// No description provided for @joinRideMessagePrompt.
  ///
  /// In en, this message translates to:
  /// **'You can leave a short message for the organizer if you like.'**
  String get joinRideMessagePrompt;

  /// No description provided for @messageOptional.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get messageOptional;

  /// No description provided for @typeStartPointHint.
  ///
  /// In en, this message translates to:
  /// **'Type the starting point'**
  String get typeStartPointHint;

  /// No description provided for @startSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Start typing to search for a starting point'**
  String get startSearchPrompt;

  /// No description provided for @inviteAccepted.
  ///
  /// In en, this message translates to:
  /// **'Invite accepted'**
  String get inviteAccepted;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @styleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get styleLabel;

  /// No description provided for @requirementsLabel.
  ///
  /// In en, this message translates to:
  /// **'Requirements'**
  String get requirementsLabel;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @onlineLower.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get onlineLower;

  /// No description provided for @offlineLower.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get offlineLower;

  /// No description provided for @lastSeenAt.
  ///
  /// In en, this message translates to:
  /// **'last seen: {time}'**
  String lastSeenAt(String time);

  /// No description provided for @microphonePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission required.'**
  String get microphonePermissionRequired;

  /// No description provided for @imagePickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pick the image: {error}'**
  String imagePickFailed(String error);

  /// No description provided for @clearChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Chat'**
  String get clearChatTitle;

  /// No description provided for @clearChatMessage.
  ///
  /// In en, this message translates to:
  /// **'This chat will be deleted only on your side. The other person will still see the messages. This cannot be undone.'**
  String get clearChatMessage;

  /// No description provided for @chatClearedOnYourSide.
  ///
  /// In en, this message translates to:
  /// **'The chat was cleared on your side.'**
  String get chatClearedOnYourSide;

  /// No description provided for @chatClearFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the chat. Please try again.'**
  String get chatClearFailed;

  /// No description provided for @selectFromGalleryAction.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get selectFromGalleryAction;

  /// No description provided for @e2eeNotice.
  ///
  /// In en, this message translates to:
  /// **'🔒 Messages are end-to-end encrypted. No one can read or listen to this chat.'**
  String get e2eeNotice;

  /// No description provided for @editMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Message'**
  String get editMessageTitle;

  /// No description provided for @editMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Edit message...'**
  String get editMessageHint;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @todayUpper.
  ///
  /// In en, this message translates to:
  /// **'TODAY'**
  String get todayUpper;

  /// No description provided for @yesterdayUpper.
  ///
  /// In en, this message translates to:
  /// **'YESTERDAY'**
  String get yesterdayUpper;

  /// No description provided for @userFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userFallback;

  /// No description provided for @callingStatus.
  ///
  /// In en, this message translates to:
  /// **'Calling...'**
  String get callingStatus;

  /// No description provided for @callEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'Call Ended'**
  String get callEndedTitle;

  /// No description provided for @callDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration: {duration}'**
  String callDurationLabel(String duration);

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get goBack;

  /// No description provided for @speaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get speaker;

  /// No description provided for @recordingProgress.
  ///
  /// In en, this message translates to:
  /// **'Recording... {elapsed} / {total}'**
  String recordingProgress(String elapsed, String total);

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @earpiece.
  ///
  /// In en, this message translates to:
  /// **'Earpiece'**
  String get earpiece;

  /// No description provided for @newCodeSent.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent.'**
  String get newCodeSent;

  /// No description provided for @codeSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the code.'**
  String get codeSendFailed;

  /// No description provided for @enterFullSixDigitCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter the full 6-digit code.'**
  String get enterFullSixDigitCode;

  /// No description provided for @passwordUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated successfully.'**
  String get passwordUpdatedSuccessfully;

  /// No description provided for @invalidOrExpiredCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired code.'**
  String get invalidOrExpiredCode;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to your email.'**
  String get resetPasswordSubtitle;

  /// No description provided for @codeValidTenMinutes.
  ///
  /// In en, this message translates to:
  /// **'The code is valid for 10 minutes.'**
  String get codeValidTenMinutes;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @resendCodeWithCooldown.
  ///
  /// In en, this message translates to:
  /// **'Resend code ({seconds})'**
  String resendCodeWithCooldown(String seconds);

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a 6-digit verification code.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send Code'**
  String get sendCode;

  /// No description provided for @googleIdTokenMissing.
  ///
  /// In en, this message translates to:
  /// **'Could not get the Google ID token'**
  String get googleIdTokenMissing;

  /// No description provided for @appleIdentityTokenMissing.
  ///
  /// In en, this message translates to:
  /// **'Could not get the Apple identity token'**
  String get appleIdentityTokenMissing;

  /// No description provided for @newVerificationCodeSent.
  ///
  /// In en, this message translates to:
  /// **'A new verification code has been sent.'**
  String get newVerificationCodeSent;

  /// No description provided for @accountCreatedCanLogin.
  ///
  /// In en, this message translates to:
  /// **'Your account has been created! You can log in now.'**
  String get accountCreatedCanLogin;

  /// No description provided for @verificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification failed.'**
  String get verificationFailed;

  /// No description provided for @emailVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Verification'**
  String get emailVerificationTitle;

  /// No description provided for @emailVerificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to your email.'**
  String get emailVerificationSubtitle;

  /// No description provided for @verifyAction.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyAction;

  /// No description provided for @codeExpiredRequestNew.
  ///
  /// In en, this message translates to:
  /// **'The code has expired. Request a new one.'**
  String get codeExpiredRequestNew;

  /// No description provided for @codeExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'The code will expire in {time}.'**
  String codeExpiresIn(String time);

  /// No description provided for @requestNewCode.
  ///
  /// In en, this message translates to:
  /// **'Request New Code'**
  String get requestNewCode;

  /// No description provided for @requestNewCodeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Request New Code (available when the timer ends)'**
  String get requestNewCodeDisabled;

  /// No description provided for @planVoiceIntercomTalk.
  ///
  /// In en, this message translates to:
  /// **'Talking on Voice Intercom (Microphone)'**
  String get planVoiceIntercomTalk;

  /// No description provided for @planCreateGroupRide.
  ///
  /// In en, this message translates to:
  /// **'Creating Group Rides'**
  String get planCreateGroupRide;

  /// No description provided for @planGarageUpToFive.
  ///
  /// In en, this message translates to:
  /// **'Garage for Up to 5 Motorcycles'**
  String get planGarageUpToFive;

  /// No description provided for @planListenAndView.
  ///
  /// In en, this message translates to:
  /// **'Listening to and Viewing the Group'**
  String get planListenAndView;

  /// No description provided for @perYear.
  ///
  /// In en, this message translates to:
  /// **'/year'**
  String get perYear;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed'**
  String get operationFailed;

  /// No description provided for @alreadySubscribedTo.
  ///
  /// In en, this message translates to:
  /// **'You already have a {plan} membership'**
  String alreadySubscribedTo(String plan);

  /// No description provided for @alreadySubscribedMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'re enjoying all the benefits of the {plan} plan. You can manage your subscription here.'**
  String alreadySubscribedMessage(String plan);

  /// No description provided for @manageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage Subscription'**
  String get manageSubscription;

  /// No description provided for @yourCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Your Current Plan'**
  String get yourCurrentPlan;

  /// No description provided for @startNowUpper.
  ///
  /// In en, this message translates to:
  /// **'START NOW'**
  String get startNowUpper;

  /// No description provided for @roamingSuspended.
  ///
  /// In en, this message translates to:
  /// **'Roaming suspended'**
  String get roamingSuspended;

  /// No description provided for @roamingTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off roaming mode'**
  String get roamingTurnOff;

  /// No description provided for @roamStartExplanation.
  ///
  /// In en, this message translates to:
  /// **'See nearby riders on the map, and let them see you. Your location is shared approximately (about 250 m accuracy); your exact location is never shown.'**
  String get roamStartExplanation;

  /// No description provided for @whoCanSeeYou.
  ///
  /// In en, this message translates to:
  /// **'Who can see you?'**
  String get whoCanSeeYou;

  /// No description provided for @allRoamingRiders.
  ///
  /// In en, this message translates to:
  /// **'All riders in roaming mode'**
  String get allRoamingRiders;

  /// No description provided for @onlyFriendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends Only'**
  String get onlyFriendsTitle;

  /// No description provided for @onlyFriendsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only your friend list'**
  String get onlyFriendsSubtitle;

  /// No description provided for @planSosAlert.
  ///
  /// In en, this message translates to:
  /// **'SOS Emergency Alert'**
  String get planSosAlert;

  /// No description provided for @planOneBike.
  ///
  /// In en, this message translates to:
  /// **'1 Motorcycle (Garage)'**
  String get planOneBike;

  /// No description provided for @planGpxTransfer.
  ///
  /// In en, this message translates to:
  /// **'GPX Route Import/Export'**
  String get planGpxTransfer;

  /// No description provided for @planLiveLocationShare.
  ///
  /// In en, this message translates to:
  /// **'Live Location Sharing'**
  String get planLiveLocationShare;

  /// No description provided for @upsellIncludedTitle.
  ///
  /// In en, this message translates to:
  /// **'What you get with {tier}'**
  String upsellIncludedTitle(String tier);

  /// No description provided for @upsellPriceFrom.
  ///
  /// In en, this message translates to:
  /// **'from {price}'**
  String upsellPriceFrom(String price);

  /// No description provided for @planPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planPeriodMonthly;

  /// No description provided for @planPeriodSixMonths.
  ///
  /// In en, this message translates to:
  /// **'6 Months'**
  String get planPeriodSixMonths;

  /// No description provided for @planPeriodYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get planPeriodYearly;

  /// No description provided for @planSavePercent.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String planSavePercent(int percent);

  /// No description provided for @planCurrentFree.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the Free plan'**
  String get planCurrentFree;

  /// No description provided for @planLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load plans'**
  String get planLoadError;

  /// No description provided for @perMonth.
  ///
  /// In en, this message translates to:
  /// **'/month'**
  String get perMonth;

  /// No description provided for @perSixMonths.
  ///
  /// In en, this message translates to:
  /// **'/6 months'**
  String get perSixMonths;

  /// No description provided for @changeCoverPhoto.
  ///
  /// In en, this message translates to:
  /// **'Change Cover Photo'**
  String get changeCoverPhoto;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get profilePhotoUpdated;

  /// No description provided for @coverPhotoSelectedPreview.
  ///
  /// In en, this message translates to:
  /// **'Cover photo selected (Preview)'**
  String get coverPhotoSelectedPreview;

  /// No description provided for @locationPermissionFromSettings.
  ///
  /// In en, this message translates to:
  /// **'Location permission required. Grant it from Settings.'**
  String get locationPermissionFromSettings;

  /// No description provided for @locationUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the location'**
  String get locationUpdateFailed;

  /// No description provided for @locationFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get the location'**
  String get locationFetchFailed;

  /// No description provided for @greetingHello.
  ///
  /// In en, this message translates to:
  /// **'Hello!'**
  String get greetingHello;

  /// No description provided for @removeFriend.
  ///
  /// In en, this message translates to:
  /// **'Remove Friend'**
  String get removeFriend;

  /// No description provided for @aboutInfoUpdated.
  ///
  /// In en, this message translates to:
  /// **'About info updated'**
  String get aboutInfoUpdated;

  /// No description provided for @aboutInfoDeleted.
  ///
  /// In en, this message translates to:
  /// **'About info deleted'**
  String get aboutInfoDeleted;

  /// No description provided for @noAboutInfoYet.
  ///
  /// In en, this message translates to:
  /// **'No info entered yet.'**
  String get noAboutInfoYet;

  /// No description provided for @bikeSaved.
  ///
  /// In en, this message translates to:
  /// **'Motorcycle saved'**
  String get bikeSaved;

  /// No description provided for @brandAndModel.
  ///
  /// In en, this message translates to:
  /// **'Brand and Model'**
  String get brandAndModel;

  /// No description provided for @yearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get yearLabel;

  /// No description provided for @jotSent.
  ///
  /// In en, this message translates to:
  /// **'Jot sent! 🚀'**
  String get jotSent;

  /// No description provided for @loadingProblem.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while loading'**
  String get loadingProblem;

  /// No description provided for @noJotsYet.
  ///
  /// In en, this message translates to:
  /// **'No jots yet.'**
  String get noJotsYet;

  /// No description provided for @noPostsYetShort.
  ///
  /// In en, this message translates to:
  /// **'No posts yet.'**
  String get noPostsYetShort;

  /// No description provided for @forceUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean Your Helmet!'**
  String get forceUpdateTitle;

  /// No description provided for @forceUpdateMessage.
  ///
  /// In en, this message translates to:
  /// **'A new update is here to improve ride quality and safety. You need to update the app to continue.'**
  String get forceUpdateMessage;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNow;

  /// No description provided for @cannotContinueWithoutUpdate.
  ///
  /// In en, this message translates to:
  /// **'You can\'t keep riding without updating.'**
  String get cannotContinueWithoutUpdate;

  /// No description provided for @anErrorOccurredTitle.
  ///
  /// In en, this message translates to:
  /// **'An Error Occurred'**
  String get anErrorOccurredTitle;

  /// No description provided for @errorDetailLabel.
  ///
  /// In en, this message translates to:
  /// **'Error Detail:'**
  String get errorDetailLabel;

  /// No description provided for @errorMessageCopied.
  ///
  /// In en, this message translates to:
  /// **'Error message copied'**
  String get errorMessageCopied;

  /// No description provided for @mapImageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the map image'**
  String get mapImageLoadFailed;

  /// No description provided for @rideInProgress.
  ///
  /// In en, this message translates to:
  /// **'Riding'**
  String get rideInProgress;

  /// No description provided for @currentlyOnline.
  ///
  /// In en, this message translates to:
  /// **'Online now'**
  String get currentlyOnline;

  /// No description provided for @offlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineStatus;

  /// No description provided for @lastSeenPrefix.
  ///
  /// In en, this message translates to:
  /// **'Last seen: {time}'**
  String lastSeenPrefix(String time);

  /// No description provided for @skipAction.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipAction;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get startNow;

  /// No description provided for @nextAction.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextAction;

  /// No description provided for @upgradeToTier.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to {tier}'**
  String upgradeToTier(String tier);

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get notNow;

  /// No description provided for @errorMissingData.
  ///
  /// In en, this message translates to:
  /// **'Error: Missing data'**
  String get errorMissingData;

  /// No description provided for @startNavigationAction.
  ///
  /// In en, this message translates to:
  /// **'Start Navigation'**
  String get startNavigationAction;

  /// No description provided for @noRouteDrawnForRide.
  ///
  /// In en, this message translates to:
  /// **'No route has been drawn for this ride yet'**
  String get noRouteDrawnForRide;

  /// No description provided for @shareRideOnFeedDescription.
  ///
  /// In en, this message translates to:
  /// **'The ride \"{title}\" will be shared as a post; people who see it can tap the card to join.'**
  String shareRideOnFeedDescription(String title);

  /// No description provided for @writeSomethingOptional.
  ///
  /// In en, this message translates to:
  /// **'Write something (optional)...'**
  String get writeSomethingOptional;

  /// No description provided for @livePublisherLocation.
  ///
  /// In en, this message translates to:
  /// **'{name} — Live Location'**
  String livePublisherLocation(String name);

  /// No description provided for @liveLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Location'**
  String get liveLocationTitle;

  /// No description provided for @connectingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connectingEllipsis;

  /// No description provided for @broadcastEnded.
  ///
  /// In en, this message translates to:
  /// **'The broadcast has ended.'**
  String get broadcastEnded;

  /// No description provided for @broadcastUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This broadcast was not found or has ended.'**
  String get broadcastUnavailable;

  /// No description provided for @friendRequestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Friend request accepted'**
  String get friendRequestAccepted;

  /// No description provided for @friendRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Friend request rejected'**
  String get friendRequestRejected;

  /// No description provided for @andOthersCount.
  ///
  /// In en, this message translates to:
  /// **'and {count} others'**
  String andOthersCount(int count);

  /// No description provided for @actorAndOthers.
  ///
  /// In en, this message translates to:
  /// **'{name} and {count} others'**
  String actorAndOthers(String name, int count);

  /// No description provided for @newPasswordLabelShort.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabelShort;

  /// No description provided for @searchUserOrGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Search user or group...'**
  String get searchUserOrGroupHint;

  /// No description provided for @communitiesComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Communities Page Coming Soon...'**
  String get communitiesComingSoon;

  /// No description provided for @invalidRideOrSessionId.
  ///
  /// In en, this message translates to:
  /// **'Invalid Ride or Session ID'**
  String get invalidRideOrSessionId;

  /// No description provided for @rideStatusPostponed.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get rideStatusPostponed;

  /// No description provided for @rideStartedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ride started'**
  String get rideStartedMessage;

  /// No description provided for @rideCompletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ride completed'**
  String get rideCompletedMessage;

  /// No description provided for @rideCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Ride cancelled'**
  String get rideCancelledMessage;

  /// No description provided for @kickedFromGroup.
  ///
  /// In en, this message translates to:
  /// **'You were removed from the group.'**
  String get kickedFromGroup;

  /// No description provided for @groupTerminatedByOwner.
  ///
  /// In en, this message translates to:
  /// **'The group was terminated by its owner.'**
  String get groupTerminatedByOwner;

  /// No description provided for @groupNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'The group no longer exists.'**
  String get groupNoLongerExists;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied.'**
  String get accessDenied;

  /// No description provided for @ridePostponedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ride postponed'**
  String get ridePostponedMessage;

  /// No description provided for @joinRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Your join request has been sent.'**
  String get joinRequestSent;

  /// No description provided for @leftRide.
  ///
  /// In en, this message translates to:
  /// **'You left the ride.'**
  String get leftRide;

  /// No description provided for @participantApproved.
  ///
  /// In en, this message translates to:
  /// **'Participant approved.'**
  String get participantApproved;

  /// No description provided for @participantRejected.
  ///
  /// In en, this message translates to:
  /// **'Participant rejected.'**
  String get participantRejected;

  /// No description provided for @subscriptionRestoredMessage.
  ///
  /// In en, this message translates to:
  /// **'Subscription restored successfully! ✅'**
  String get subscriptionRestoredMessage;

  /// No description provided for @noSubscriptionToRestore.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found to restore.'**
  String get noSubscriptionToRestore;

  /// No description provided for @restoreError.
  ///
  /// In en, this message translates to:
  /// **'Restore error: {error}'**
  String restoreError(String error);

  /// No description provided for @subscriptionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Subscription completed successfully'**
  String get subscriptionCompleted;

  /// No description provided for @purchaseError.
  ///
  /// In en, this message translates to:
  /// **'Purchase error: {error}'**
  String purchaseError(String error);

  /// No description provided for @purchaseSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase sync failed: {error}'**
  String purchaseSyncFailed(String error);

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications'**
  String get notificationsLoadFailed;

  /// No description provided for @notificationDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the notification'**
  String get notificationDeleteFailed;

  /// No description provided for @unexpectedError.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error'**
  String get unexpectedError;

  /// No description provided for @micPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission required'**
  String get micPermissionRequired;

  /// No description provided for @voiceSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Voice session ended.'**
  String get voiceSessionEnded;

  /// No description provided for @couldNotJoinSession.
  ///
  /// In en, this message translates to:
  /// **'Could not join the session.'**
  String get couldNotJoinSession;

  /// No description provided for @kickedFromVoiceSession.
  ///
  /// In en, this message translates to:
  /// **'You were removed from the voice session.'**
  String get kickedFromVoiceSession;

  /// No description provided for @removedFromSession.
  ///
  /// In en, this message translates to:
  /// **'You were removed from the session'**
  String get removedFromSession;

  /// No description provided for @groupGoneSafeExit.
  ///
  /// In en, this message translates to:
  /// **'The group no longer exists. Exited safely.'**
  String get groupGoneSafeExit;

  /// No description provided for @inviteAcceptError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while accepting the invite: {error}'**
  String inviteAcceptError(String error);

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the profile'**
  String get profileUpdateFailed;

  /// No description provided for @callSignalFailed.
  ///
  /// In en, this message translates to:
  /// **'Signal transmission failed: {phase}'**
  String callSignalFailed(String phase);

  /// No description provided for @callPermissionsNotGranted.
  ///
  /// In en, this message translates to:
  /// **'The permissions required for calling were not granted'**
  String get callPermissionsNotGranted;

  /// No description provided for @callStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the call: {error}'**
  String callStartFailed(String error);

  /// No description provided for @callConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not establish the connection: {error}'**
  String callConnectionFailed(String error);

  /// No description provided for @callSdpError.
  ///
  /// In en, this message translates to:
  /// **'SDP error: {error}'**
  String callSdpError(String error);

  /// No description provided for @callEndedByYou.
  ///
  /// In en, this message translates to:
  /// **'You ended the call.'**
  String get callEndedByYou;

  /// No description provided for @callEndedByRemote.
  ///
  /// In en, this message translates to:
  /// **'The call was ended by the other party.'**
  String get callEndedByRemote;

  /// No description provided for @invalidOrMissingParams.
  ///
  /// In en, this message translates to:
  /// **'Missing or invalid parameters.'**
  String get invalidOrMissingParams;

  /// No description provided for @sessionTerminatedShort.
  ///
  /// In en, this message translates to:
  /// **'Session terminated.'**
  String get sessionTerminatedShort;

  /// No description provided for @errNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get errNoConnection;

  /// No description provided for @errServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your internet connection.'**
  String get errServerUnreachable;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out. Check your internet.'**
  String get errTimeout;

  /// No description provided for @errCancelled.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled.'**
  String get errCancelled;

  /// No description provided for @errInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'Invalid data submitted.'**
  String get errInvalidInput;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired or you are not authorized.'**
  String get errUnauthorized;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested resource was not found.'**
  String get errNotFound;

  /// No description provided for @errServerError.
  ///
  /// In en, this message translates to:
  /// **'Server error. Please try again later.'**
  String get errServerError;

  /// No description provided for @errUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errUnknown;

  /// No description provided for @errWithCode.
  ///
  /// In en, this message translates to:
  /// **'{message} (code: {code})'**
  String errWithCode(String message, String code);

  /// No description provided for @errAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'This ride has already been shared as a route.'**
  String get errAlreadyExists;

  /// No description provided for @reportSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam / Unwanted'**
  String get reportSpam;

  /// No description provided for @reportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportHarassment;

  /// No description provided for @reportInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate Content'**
  String get reportInappropriate;

  /// No description provided for @reportFakeAccount.
  ///
  /// In en, this message translates to:
  /// **'Fake Account'**
  String get reportFakeAccount;

  /// No description provided for @reportViolence.
  ///
  /// In en, this message translates to:
  /// **'Violence / Threat'**
  String get reportViolence;

  /// No description provided for @reportHateSpeech.
  ///
  /// In en, this message translates to:
  /// **'Hate Speech'**
  String get reportHateSpeech;

  /// No description provided for @reportScam.
  ///
  /// In en, this message translates to:
  /// **'Scam'**
  String get reportScam;

  /// No description provided for @reportCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright Violation'**
  String get reportCopyright;

  /// No description provided for @reportStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get reportStatusPending;

  /// No description provided for @reportStatusUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under Review'**
  String get reportStatusUnderReview;

  /// No description provided for @reportStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get reportStatusResolved;

  /// No description provided for @reportStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get reportStatusRejected;

  /// No description provided for @reportStatusActionTaken.
  ///
  /// In en, this message translates to:
  /// **'Action Taken'**
  String get reportStatusActionTaken;

  /// No description provided for @reportTargetContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get reportTargetContent;

  /// No description provided for @reportTargetMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get reportTargetMessage;

  /// No description provided for @categoryPrefix.
  ///
  /// In en, this message translates to:
  /// **'Category: {name}'**
  String categoryPrefix(String name);

  /// No description provided for @planPlusMonthly.
  ///
  /// In en, this message translates to:
  /// **'Plus Monthly'**
  String get planPlusMonthly;

  /// No description provided for @planPlusSixMonths.
  ///
  /// In en, this message translates to:
  /// **'Plus 6 Months'**
  String get planPlusSixMonths;

  /// No description provided for @planPlusYearly.
  ///
  /// In en, this message translates to:
  /// **'Plus Yearly'**
  String get planPlusYearly;

  /// No description provided for @connectionLost.
  ///
  /// In en, this message translates to:
  /// **'Internet connection lost'**
  String get connectionLost;

  /// No description provided for @serverReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to the server...'**
  String get serverReconnecting;

  /// No description provided for @serverConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Lost connection to the server'**
  String get serverConnectionLost;

  /// No description provided for @voiceEngineConnecting.
  ///
  /// In en, this message translates to:
  /// **'Voice engine connecting...'**
  String get voiceEngineConnecting;

  /// No description provided for @voiceConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Lost voice connection'**
  String get voiceConnectionLost;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Ride Together, Stay Connected Anywhere'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Description.
  ///
  /// In en, this message translates to:
  /// **'Share, chat and become part of a community of riders.'**
  String get onboarding1Description;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'Plan Your Ride'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Description.
  ///
  /// In en, this message translates to:
  /// **'Create routes, organise group rides and share your route on the map.'**
  String get onboarding2Description;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'A Smarter Riding Experience'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Description.
  ///
  /// In en, this message translates to:
  /// **'Enjoy a smart, safe and fun ride with AI assistance.'**
  String get onboarding3Description;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get darkTheme;

  /// No description provided for @approveAction.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveAction;

  /// No description provided for @postponeAction.
  ///
  /// In en, this message translates to:
  /// **'Postpone'**
  String get postponeAction;

  /// No description provided for @navigationLabel.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigationLabel;

  /// No description provided for @cameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraLabel;

  /// No description provided for @galleryLabel.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get galleryLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// No description provided for @yourLocation.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get yourLocation;

  /// No description provided for @unknownStatus.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownStatus;

  /// No description provided for @reelsTab.
  ///
  /// In en, this message translates to:
  /// **'Reels'**
  String get reelsTab;

  /// No description provided for @taggedTab.
  ///
  /// In en, this message translates to:
  /// **'Tagged'**
  String get taggedTab;

  /// No description provided for @backgroundVoiceActive.
  ///
  /// In en, this message translates to:
  /// **'Voice chat is active in the background'**
  String get backgroundVoiceActive;

  /// No description provided for @connectionFailedMaxRetries.
  ///
  /// In en, this message translates to:
  /// **'Could not connect (max retries exceeded)'**
  String get connectionFailedMaxRetries;

  /// No description provided for @feedScopeGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get feedScopeGlobal;

  /// No description provided for @feedScopeCountry.
  ///
  /// In en, this message translates to:
  /// **'My Country'**
  String get feedScopeCountry;

  /// No description provided for @feedScopeFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get feedScopeFriends;

  /// No description provided for @feedScopeMine.
  ///
  /// In en, this message translates to:
  /// **'My Posts'**
  String get feedScopeMine;

  /// No description provided for @routesScopeMine.
  ///
  /// In en, this message translates to:
  /// **'My Routes'**
  String get routesScopeMine;

  /// No description provided for @voiceCallLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice Call'**
  String get voiceCallLabel;

  /// No description provided for @cropImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Image'**
  String get cropImageTitle;

  /// No description provided for @adjustCrop.
  ///
  /// In en, this message translates to:
  /// **'Adjust Crop'**
  String get adjustCrop;

  /// No description provided for @shareCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your ride'**
  String get shareCardTitle;

  /// No description provided for @shareCardShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share image'**
  String get shareCardShareAction;

  /// No description provided for @shareCardShareTextOnly.
  ///
  /// In en, this message translates to:
  /// **'Share as text only'**
  String get shareCardShareTextOnly;

  /// No description provided for @shareCardStyleTransparent.
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get shareCardStyleTransparent;

  /// No description provided for @shareCardTransparentHint.
  ///
  /// In en, this message translates to:
  /// **'Transparent PNG — save it, then add it over your story as a sticker'**
  String get shareCardTransparentHint;

  /// No description provided for @shareCardSaveToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get shareCardSaveToGallery;

  /// No description provided for @shareCardSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to your gallery'**
  String get shareCardSavedToGallery;

  /// No description provided for @shareCardSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the image'**
  String get shareCardSaveFailed;

  /// No description provided for @shareCardStyleBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get shareCardStyleBrand;

  /// No description provided for @shareCardStylePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get shareCardStylePhoto;

  /// No description provided for @shareCardFormatStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareCardFormatStory;

  /// No description provided for @shareCardFormatPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get shareCardFormatPost;

  /// No description provided for @shareCardAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get shareCardAddPhoto;

  /// No description provided for @shareCardChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get shareCardChangePhoto;

  /// No description provided for @shareCardRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get shareCardRemovePhoto;

  /// No description provided for @shareCardRenderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the image'**
  String get shareCardRenderFailed;

  /// No description provided for @shareCardNoRouteData.
  ///
  /// In en, this message translates to:
  /// **'This ride has no route data'**
  String get shareCardNoRouteData;

  /// No description provided for @rideSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Ride complete'**
  String get rideSummaryTitle;

  /// No description provided for @rideSummaryShareToFeed.
  ///
  /// In en, this message translates to:
  /// **'Share on helmove'**
  String get rideSummaryShareToFeed;

  /// No description provided for @rideSummaryNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get rideSummaryNotNow;

  /// No description provided for @durationHm.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String durationHm(int hours, int minutes);

  /// No description provided for @durationM.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String durationM(int minutes);

  /// No description provided for @deleteAccountTile.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTile;

  /// No description provided for @deleteAccountTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Freeze or permanently delete'**
  String get deleteAccountTileSubtitle;

  /// No description provided for @accountPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountPageTitle;

  /// No description provided for @accountFreezeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Try freezing first'**
  String get accountFreezeCardTitle;

  /// No description provided for @accountFreezeCardBody.
  ///
  /// In en, this message translates to:
  /// **'Freezing hides your profile, posts and routes from everyone and stops all notifications. Nothing is deleted — sign in whenever you like and pick up where you left off.'**
  String get accountFreezeCardBody;

  /// No description provided for @accountFreezeAction.
  ///
  /// In en, this message translates to:
  /// **'Freeze my account'**
  String get accountFreezeAction;

  /// No description provided for @accountDeleteSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete'**
  String get accountDeleteSectionTitle;

  /// No description provided for @accountDeleteWhatHappens.
  ///
  /// In en, this message translates to:
  /// **'What happens when you delete'**
  String get accountDeleteWhatHappens;

  /// No description provided for @accountDeleteStepFreeze.
  ///
  /// In en, this message translates to:
  /// **'Your account is frozen right away and becomes invisible to everyone.'**
  String get accountDeleteStepFreeze;

  /// No description provided for @accountDeleteStepWait.
  ///
  /// In en, this message translates to:
  /// **'You have {days} days to change your mind — just sign in and restore it.'**
  String accountDeleteStepWait(int days);

  /// No description provided for @accountDeleteStepPurge.
  ///
  /// In en, this message translates to:
  /// **'After {days} days your posts, routes, ride history, messages and photos are permanently erased.'**
  String accountDeleteStepPurge(int days);

  /// No description provided for @accountDeleteStepFinal.
  ///
  /// In en, this message translates to:
  /// **'Once erased, nothing can be recovered.'**
  String get accountDeleteStepFinal;

  /// No description provided for @accountDeleteReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Why are you leaving?'**
  String get accountDeleteReasonTitle;

  /// No description provided for @accountDeleteReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a reason'**
  String get accountDeleteReasonHint;

  /// No description provided for @accountReasonNoLongerUsing.
  ///
  /// In en, this message translates to:
  /// **'I don\'t use it anymore'**
  String get accountReasonNoLongerUsing;

  /// No description provided for @accountReasonUsingAnotherApp.
  ///
  /// In en, this message translates to:
  /// **'I switched to another app'**
  String get accountReasonUsingAnotherApp;

  /// No description provided for @accountReasonMissingFeatures.
  ///
  /// In en, this message translates to:
  /// **'It\'s missing features I need'**
  String get accountReasonMissingFeatures;

  /// No description provided for @accountReasonTechnicalIssues.
  ///
  /// In en, this message translates to:
  /// **'It\'s buggy or slow'**
  String get accountReasonTechnicalIssues;

  /// No description provided for @accountReasonTooManyNotifications.
  ///
  /// In en, this message translates to:
  /// **'Too many notifications'**
  String get accountReasonTooManyNotifications;

  /// No description provided for @accountReasonPrivacyConcerns.
  ///
  /// In en, this message translates to:
  /// **'Privacy concerns'**
  String get accountReasonPrivacyConcerns;

  /// No description provided for @accountReasonTooExpensive.
  ///
  /// In en, this message translates to:
  /// **'Subscription is too expensive'**
  String get accountReasonTooExpensive;

  /// No description provided for @accountReasonHarassmentOrSafety.
  ///
  /// In en, this message translates to:
  /// **'I ran into harassment or unsafe behaviour'**
  String get accountReasonHarassmentOrSafety;

  /// No description provided for @accountReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get accountReasonOther;

  /// No description provided for @accountDeleteFeedbackLabel.
  ///
  /// In en, this message translates to:
  /// **'Anything you want to add? (optional)'**
  String get accountDeleteFeedbackLabel;

  /// No description provided for @accountDeleteFeedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Your notes help us improve Helmove.'**
  String get accountDeleteFeedbackHint;

  /// No description provided for @accountPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get accountPasswordLabel;

  /// No description provided for @accountPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'Required to confirm it\'s really you.'**
  String get accountPasswordHelper;

  /// No description provided for @accountPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to continue.'**
  String get accountPasswordRequired;

  /// No description provided for @accountReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick a reason to continue.'**
  String get accountReasonRequired;

  /// No description provided for @accountDeleteConfirmCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I understand my data will be permanently erased after {days} days.'**
  String accountDeleteConfirmCheckbox(int days);

  /// No description provided for @accountDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get accountDeleteAction;

  /// No description provided for @accountDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get accountDeleteConfirmTitle;

  /// No description provided for @accountDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your account will be frozen now and permanently erased on {date}. You can cancel any time before then by signing in.'**
  String accountDeleteConfirmBody(String date);

  /// No description provided for @accountDeleteConfirmCta.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete it'**
  String get accountDeleteConfirmCta;

  /// No description provided for @accountFreezeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Freeze your account?'**
  String get accountFreezeConfirmTitle;

  /// No description provided for @accountFreezeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll be signed out and your profile will be hidden. Nothing gets deleted — sign in again to come back.'**
  String get accountFreezeConfirmBody;

  /// No description provided for @accountFreezeConfirmCta.
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get accountFreezeConfirmCta;

  /// No description provided for @accountSubscriptionWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'You have an active subscription'**
  String get accountSubscriptionWarningTitle;

  /// No description provided for @accountSubscriptionWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting your Helmove account does not cancel your subscription. Cancel it in your store settings first, otherwise billing continues.'**
  String get accountSubscriptionWarningBody;

  /// No description provided for @accountManageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get accountManageSubscription;

  /// No description provided for @accountFrozenTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is frozen'**
  String get accountFrozenTitle;

  /// No description provided for @accountFrozenBody.
  ///
  /// In en, this message translates to:
  /// **'Nobody can see your profile, posts or routes right now. Restore it and everything comes back exactly as you left it.'**
  String get accountFrozenBody;

  /// No description provided for @accountPendingDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is scheduled for deletion'**
  String get accountPendingDeletionTitle;

  /// No description provided for @accountPendingDeletionBody.
  ///
  /// In en, this message translates to:
  /// **'Everything will be permanently erased on {date}. Restore your account before then to keep it.'**
  String accountPendingDeletionBody(String date);

  /// No description provided for @accountDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String accountDaysLeft(int days);

  /// No description provided for @accountLastDayLeft.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get accountLastDayLeft;

  /// No description provided for @accountRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore my account'**
  String get accountRestoreAction;

  /// No description provided for @accountFreezeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account has been frozen.'**
  String get accountFreezeSuccess;

  /// No description provided for @accountDeletionRequestedSuccess.
  ///
  /// In en, this message translates to:
  /// **'We\'ve received your request. Your account will be erased on {date}.'**
  String accountDeletionRequestedSuccess(String date);

  /// No description provided for @accountRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Welcome back — your account is active again.'**
  String get accountRestoreSuccess;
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
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
