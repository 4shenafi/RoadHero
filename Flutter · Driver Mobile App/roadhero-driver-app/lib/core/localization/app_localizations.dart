import 'package:flutter/foundation.dart';

class LanguageNotifier extends ValueNotifier<String> {
  // Singleton instance
  static final LanguageNotifier _instance = LanguageNotifier._internal();
  factory LanguageNotifier() => _instance;
  LanguageNotifier._internal() : super('en');

  void setLanguage(String code) {
    value = code;
  }
}

class AppLocalizations {
  static final Map<String, Map<String, String>> _translations = {
    'en': {
      // ─── Navigation ────────────────────────────
      'home': 'Home',
      'activity': 'Activity',
      'explore': 'Explore',
      'profile': 'Profile',
      'settings': 'Settings',

      // ─── Auth ──────────────────────────────────
      'welcome_back': 'Welcome back',
      'login': 'Log In',
      'register': 'Create Account',
      'phone_number': 'Phone Number',
      'password': 'Password',
      'forgot_password': 'Forgot password?',
      'enter_otp': 'Enter OTP',
      'otp_sent_to': 'OTP sent to',
      'resend_otp': 'Resend OTP',
      'resend_in': 'Resend in',

      // ─── Home ──────────────────────────────────
      'good_morning': 'Good morning',
      'good_afternoon': 'Good afternoon',
      'good_evening': 'Good evening',
      'find_garage': 'Find a garage near you...',
      'emergency_request': 'Emergency Request',
      'emergency_assist': 'Emergency Assist',
      'schedule_service': 'Schedule Service',
      'schedule_appointment': 'Schedule Appointment',
      'ai_mechanic': 'AI Mechanic',
      'nearby_garages': 'Nearby Garages',
      'active_request': 'Active Request',
      'view_tracking': 'View Tracking',
      'choose_service': 'Choose Service Type',

      // ─── Request / Tracking ────────────────────
      'searching_providers': 'Searching for providers...',
      'provider_accepted': 'Provider accepted your request',
      'eta': 'ETA',
      'minutes': 'minutes',
      'technician_en_route': 'Technician is on the way',
      'technician_arrived': 'Technician has arrived',
      'diagnosing': 'Diagnosing your vehicle...',
      'quote_ready': 'Quote is ready for review',
      'work_in_progress': 'Repair in progress',
      'job_complete': 'Job Complete!',
      'cancel_request': 'Cancel Request',
      'cancel_reason': 'Reason for cancellation',
      'rebook': 'Rebook Request',
      'reschedule': 'Reschedule',

      // ─── Quote ─────────────────────────────────
      'review_quote': 'Review Quote',
      'parts': 'Parts',
      'labor': 'Labor',
      'subtotal': 'Subtotal',
      'total': 'Total',
      'approve_quote': 'Approve Quote',
      'reject_quote': 'Reject Quote',
      'quote_expires_in': 'Quote expires in',
      'counter_offer': 'Counter offer (optional)',
      'rejection_reason': 'Reason for rejection',

      // ─── Payment ───────────────────────────────
      'pay_with_chapa': 'Pay with Chapa',
      'pay_with_cash': 'Pay with Cash',
      'payment_processing': 'Processing payment...',
      'payment_success': 'Payment Successful!',
      'payment_failed': 'Payment Failed',
      'retry_payment': 'Retry Payment',
      'service_invoice': 'Service Invoice',

      // ─── Reviews ───────────────────────────────
      'rate_experience': 'Rate your experience',
      'write_comment': 'Write a comment...',
      'submit_review': 'Submit Review',
      'skip': 'Skip',

      // ─── Vehicles ──────────────────────────────
      'my_vehicles': 'My Vehicles',
      'add_vehicle': 'Add Vehicle',
      'vehicle_make': 'Make',
      'vehicle_model': 'Model',
      'plate_number': 'Plate Number',
      'year': 'Year',
      'delete_vehicle': 'Delete Vehicle',

      // ─── Settings ──────────────────────────────
      'push_notifications': 'Push Notifications',
      'dark_mode': 'Dark Mode',
      'app_language': 'App Language',
      'english': 'English',
      'amharic': 'አማርኛ',
      'afaan_oromoo': 'Afaan Oromoo',
      'language': 'Language',
      'notifications': 'Notifications',
      'about': 'About',
      'logout': 'Log Out',
      'logout_confirm': 'Are you sure you want to log out?',
      'privacy_policy': 'Privacy Policy',
      'terms_of_service': 'Terms of Service',
      'help_support': 'Help & Support',

      // ─── Support ───────────────────────────────
      'support': 'Support',
      'new_ticket': 'New Ticket',
      'dispute': 'Dispute',
      'subject': 'Subject',
      'describe_issue': 'Describe your issue...',
      'send': 'Send',
      'submit': 'Submit',
      'open': 'Open',
      'closed': 'Closed',
      'no_threads': 'No support tickets yet.',

      // ─── Errors & Generic ──────────────────────
      'error_generic': 'Something went wrong. Please try again.',
      'error_network': 'No internet connection.',
      'error_session': 'Session expired. Please log in again.',
      'retry': 'Retry',
      'no_results': 'No results found',
      'loading': 'Loading...',
      'confirm': 'Confirm',
      'cancel': 'Cancel',
      'save': 'Save',
      'delete': 'Delete',
      'done': 'Done',
      'back_to_home': 'Back to Home',
      'view_details': 'View Details',
    },

    'am': {
      // ─── Navigation ────────────────────────────
      'home': 'ዋና ገጽ',
      'activity': 'እንቅስቃሴ',
      'explore': 'ያስሱ',
      'profile': 'መገለጫ',
      'settings': 'ቅንብሮች',

      // ─── Auth ──────────────────────────────────
      'welcome_back': 'እንኳን ደህና መጡ',
      'login': 'ግባ',
      'register': 'አካውንት ፍጠር',
      'phone_number': 'ስልክ ቁጥር',
      'password': 'የይለፍ ቃል',
      'forgot_password': 'የይለፍ ቃል ረሱ?',
      'enter_otp': 'OTP ያስገቡ',
      'otp_sent_to': 'OTP ተልኳል ወደ',
      'resend_otp': 'OTP እንደገና ላክ',
      'resend_in': 'እንደገና ላክ በ',

      // ─── Home ──────────────────────────────────
      'good_morning': 'እንደምን አደሩ',
      'good_afternoon': 'እንደምን ዋሉ',
      'good_evening': 'እንደምን አመሹ',
      'find_garage': 'አቅራቢያዎ ጋራጅ ያግኙ...',
      'emergency_request': 'የአደጋ ጥያቄ',
      'emergency_assist': 'የአደጋ እርዳታ',
      'schedule_service': 'ቀጠሮ ማስያዝ',
      'schedule_appointment': 'ቀጠሮ ማስያዝ',
      'ai_mechanic': 'AI መካኒክ',
      'nearby_garages': 'አቅራቢያ ጋራጆች',
      'active_request': 'ንቁ ጥያቄ',
      'view_tracking': 'ክትትል ይመልከቱ',
      'choose_service': 'የአገልግሎት አይነት ይምረጡ',

      // ─── Request / Tracking ────────────────────
      'searching_providers': 'አቅራቢዎችን በመፈለግ ላይ...',
      'provider_accepted': 'አቅራቢው ጥያቄዎን ተቀብሏል',
      'eta': 'ETA',
      'minutes': 'ደቂቃዎች',
      'technician_en_route': 'ቴክኒሻኑ በመንገድ ላይ ነው',
      'technician_arrived': 'ቴክኒሻኑ ደርሷል',
      'diagnosing': 'መኪናዎን በመመርመር ላይ...',
      'quote_ready': 'ግምት ለግምገማ ዝግጁ ነው',
      'work_in_progress': 'ጥገና በሂደት ላይ',
      'job_complete': 'ሥራ ተጠናቅቋል!',
      'cancel_request': 'ጥያቄ ሰርዝ',
      'cancel_reason': 'የመሰረዝ ምክንያት',
      'rebook': 'እንደገና ጥያቄ ላክ',
      'reschedule': 'ቀጠሮ ቀይር',

      // ─── Quote ─────────────────────────────────
      'review_quote': 'ግምት ይመልከቱ',
      'parts': 'ክፍሎች',
      'labor': 'ጉልበት',
      'subtotal': 'ንዑስ ድምር',
      'total': 'ጠቅላላ',
      'approve_quote': 'ግምት ያጽድቁ',
      'reject_quote': 'ግምት ይከልክሉ',
      'quote_expires_in': 'ግምት ያበቃል በ',
      'counter_offer': 'የተቃራኒ ዋጋ (አማራጭ)',
      'rejection_reason': 'የመከልከል ምክንያት',

      // ─── Payment ───────────────────────────────
      'pay_with_chapa': 'በChapa ይክፈሉ',
      'pay_with_cash': 'በጥሬ ገንዘብ ይክፈሉ',
      'payment_processing': 'ክፍያ በማስኬድ ላይ...',
      'payment_success': 'ክፍያ ተሳክቷል!',
      'payment_failed': 'ክፍያ አልተሳካም',
      'retry_payment': 'ክፍያ ይድገሙ',
      'service_invoice': 'የአገልግሎት ደረሰኝ',

      // ─── Reviews ───────────────────────────────
      'rate_experience': 'ልምዳዎን ይገምግሙ',
      'write_comment': 'አስተያየት ይፃፉ...',
      'submit_review': 'ግምገማ ያስገቡ',
      'skip': 'ዝለል',

      // ─── Vehicles ──────────────────────────────
      'my_vehicles': 'መኪኖቼ',
      'add_vehicle': 'መኪና ጨምር',
      'vehicle_make': 'አምራች',
      'vehicle_model': 'ሞዴል',
      'plate_number': 'ሰሌዳ ቁጥር',
      'year': 'ዓመት',
      'delete_vehicle': 'መኪና ሰርዝ',

      // ─── Settings ──────────────────────────────
      'push_notifications': 'የማሳወቂያ መልዕክቶች',
      'dark_mode': 'ጨለማ ሁነታ',
      'app_language': 'የመተግበሪያ ቋንቋ',
      'english': 'English',
      'amharic': 'አማርኛ',
      'afaan_oromoo': 'Afaan Oromoo',
      'language': 'ቋንቋ',
      'notifications': 'ማሳወቂያዎች',
      'about': 'ስለ እኛ',
      'logout': 'ውጣ',
      'logout_confirm': 'እርግጠኛ ነዎት ሊወጡ ይፈልጋሉ?',
      'privacy_policy': 'የግላዊነት ፖሊሲ',
      'terms_of_service': 'የአገልግሎት ውሎች',
      'help_support': 'እርዳታ',

      // ─── Support ───────────────────────────────
      'support': 'ድጋፍ',
      'new_ticket': 'አዲስ ጥያቄ',
      'dispute': 'ክርክር',
      'subject': 'ርዕሰ ጉዳይ',
      'describe_issue': 'ችግርዎን ይግለጹ...',
      'send': 'ላክ',
      'submit': 'አስገባ',
      'open': 'ክፍት',
      'closed': 'ተዘግቷል',
      'no_threads': 'ምንም የድጋፍ ጥያቄዎች የሉም።',

      // ─── Errors & Generic ──────────────────────
      'error_generic': 'ችግር ተፈጥሯል። እባክዎ ይሞክሩ።',
      'error_network': 'የበይነመረብ ግንኙነት የለም።',
      'error_session': 'ክፍለ ጊዜው አልቋል። እባክዎ ይግቡ።',
      'retry': 'እንደገና ሞክር',
      'no_results': 'ምንም ውጤት አልተገኘም',
      'loading': 'በመጫን ላይ...',
      'confirm': 'አረጋግጥ',
      'cancel': 'ሰርዝ',
      'save': 'አስቀምጥ',
      'delete': 'ሰርዝ',
      'done': 'ተጠናቋል',
      'back_to_home': 'ወደ ዋና ገጽ',
      'view_details': 'ዝርዝር ይመልከቱ',
    },

    'om': {
      // ─── Navigation ────────────────────────────
      'home': 'Fuula Duraa',
      'activity': 'Sochii',
      'explore': 'Qoradhu',
      'profile': 'Profaayilii',
      'settings': 'Qindaa\'ina',

      // ─── Auth ──────────────────────────────────
      'welcome_back': 'Baga nagaan dhufte',
      'login': 'Seeni',
      'register': 'Herrega Banaa',
      'phone_number': 'Lakk. Bilbilaa',
      'password': 'Jecha Darbii',
      'forgot_password': 'Jecha darbii dagatte?',
      'enter_otp': 'OTP Galchi',
      'otp_sent_to': 'OTP ergameera gara',
      'resend_otp': 'OTP irra deebi\'i ergi',
      'resend_in': 'Irra deebi\'i ergi',

      // ─── Home ──────────────────────────────────
      'good_morning': 'Akkam bulte',
      'good_afternoon': 'Akkam oolte',
      'good_evening': 'Akkam galgalooftee',
      'find_garage': 'Garaajii naannoo kee barbaadi...',
      'emergency_request': 'Gaaffii Hatattamaa',
      'emergency_assist': 'Gargaarsa Hatattamaa',
      'schedule_service': 'Qoqqobbee Tajaajilaa',
      'schedule_appointment': 'Beellama Qabadhu',
      'ai_mechanic': 'Makaanika AI',
      'nearby_garages': 'Garaajota Naannoo',
      'active_request': 'Gaaffii Ka\'amaa',
      'view_tracking': 'Hordoffii Ilaali',
      'choose_service': 'Gosa Tajaajilaa Filadhu',

      // ─── Request / Tracking ────────────────────
      'searching_providers': 'Tajaajiltoota barbaacha jira...',
      'provider_accepted': 'Tajaajilaanbarbaachise gaaffii kee fudheera',
      'eta': 'ETA',
      'minutes': 'daqiiqaa',
      'technician_en_route': 'Ogeeyyiin karaa irra jira',
      'technician_arrived': 'Ogeeyyiin ga\'eera',
      'diagnosing': 'Konkolaataa qorannoo irra jira...',
      'quote_ready': 'Tilmaama ilaaluuf qophaa\'e',
      'work_in_progress': 'Suphaan hojjatamaa jira',
      'job_complete': 'Hojiin Xumurameera!',
      'cancel_request': 'Gaaffii Haquu',
      'cancel_reason': 'Sababa haquu',
      'rebook': 'Irra Deebi\'i Gaafadhu',
      'reschedule': 'Beellama Jijjiiri',

      // ─── Quote ─────────────────────────────────
      'review_quote': 'Tilmaama Ilaali',
      'parts': 'Kutaalee',
      'labor': 'Humnaa',
      'subtotal': 'Ida\'ama Xiqqaa',
      'total': 'Ida\'ama',
      'approve_quote': 'Tilmaama Mirkaneessi',
      'reject_quote': 'Tilmaama Diduu',
      'quote_expires_in': 'Tilmaama ni dhuma',
      'counter_offer': 'Gatii deebii (filanoo)',
      'rejection_reason': 'Sababa diddaa',

      // ─── Payment ───────────────────────────────
      'pay_with_chapa': 'Chapa\'n Kaffalii',
      'pay_with_cash': 'Qarshiin Kaffalii',
      'payment_processing': 'Kaffaltiin hojjatamaa jira...',
      'payment_success': 'Kaffaltiin Milkaa\'e!',
      'payment_failed': 'Kaffaltiin Hin Milkoofne',
      'retry_payment': 'Kaffaltii Irra Deebi\'i',
      'service_invoice': 'Nagahee Tajaajilaa',

      // ─── Reviews ───────────────────────────────
      'rate_experience': 'Muuxannoo kee madaali',
      'write_comment': 'Yaada barreessi...',
      'submit_review': 'Madaallii Galchi',
      'skip': 'Irra Darbi',

      // ─── Vehicles ──────────────────────────────
      'my_vehicles': 'Konkolaataawwan Koo',
      'add_vehicle': 'Konkolaataa Dabali',
      'vehicle_make': 'Omisha',
      'vehicle_model': 'Moodeela',
      'plate_number': 'Lakk. Gabatee',
      'year': 'Bara',
      'delete_vehicle': 'Konkolaataa Haqi',

      // ─── Settings ──────────────────────────────
      'push_notifications': 'Beeksisa',
      'dark_mode': 'Haala Dukkanaa',
      'app_language': 'Afaan Appii',
      'english': 'English',
      'amharic': 'አማርኛ',
      'afaan_oromoo': 'Afaan Oromoo',
      'language': 'Afaan',
      'notifications': 'Beeksisa',
      'about': 'Waa\'ee',
      'logout': 'Ba\'i',
      'logout_confirm': 'Dhugaan ba\'uu barbaaddaa?',
      'privacy_policy': 'Imaammata Dhuunfaa',
      'terms_of_service': 'Haala Tajaajilaa',
      'help_support': 'Gargaarsa',

      // ─── Support ───────────────────────────────
      'support': 'Deeggarsa',
      'new_ticket': 'Tikeetii Haaraa',
      'dispute': 'Waldhabdee',
      'subject': 'Mata Duree',
      'describe_issue': 'Rakkoo kee ibsi...',
      'send': 'Ergi',
      'submit': 'Galchi',
      'open': 'Banamaa',
      'closed': 'Cufamaa',
      'no_threads': 'Tikeetiin deeggarsa hin jiru.',

      // ─── Errors & Generic ──────────────────────
      'error_generic': 'Rakkoon uumameera. Irra deebi\'i yaali.',
      'error_network': 'Interneetiin hin jiru.',
      'error_session': 'Yeroon kee dhumeera. Irra deebi\'i seeni.',
      'retry': 'Irra Deebi\'i',
      'no_results': 'Bu\'aan hin argamne',
      'loading': 'Fe\'aa jira...',
      'confirm': 'Mirkaneessi',
      'cancel': 'Haquu',
      'save': 'Olkaa\'i',
      'delete': 'Haqi',
      'done': 'Xumurameera',
      'back_to_home': 'Gara Fuula Duraa',
      'view_details': 'Bal\'inaan Ilaali',
    },
  };

  static String tr(String key) {
    final langCode = LanguageNotifier().value;
    return _translations[langCode]?[key] ?? _translations['en']?[key] ?? key;
  }
}
