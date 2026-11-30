import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  bool get isArabic => locale.languageCode == 'ar';

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
  ];

  String t(String key) {
    final map = isArabic ? _ar : _en;
    return map[key] ?? _en[key] ?? key;
  }

  String weekdayShort(int weekday) {
    if (isArabic) {
      const days = {
        1: 'ن',
        2: 'ث',
        3: 'ر',
        4: 'خ',
        5: 'ج',
        6: 'س',
        7: 'ح',
      };
      return days[weekday] ?? '';
    }
    const days = {
      1: 'M',
      2: 'T',
      3: 'W',
      4: 'T',
      5: 'F',
      6: 'S',
      7: 'S',
    };
    return days[weekday] ?? '';
  }

  String weekdayName(int weekday) {
    if (isArabic) {
      const names = {
        1: 'الإثنين',
        2: 'الثلاثاء',
        3: 'الأربعاء',
        4: 'الخميس',
        5: 'الجمعة',
        6: 'السبت',
        7: 'الأحد',
      };
      return names[weekday] ?? '';
    }
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return names[weekday] ?? '';
  }

  static const Map<String, String> _en = {
    'app_name': 'Galarmy',
    'settings': 'Settings',
    'refresh_gps': 'Refresh GPS & permissions',
    'new_alarm': 'New Alarm',
    'location_alarms': 'Location Alarms',
    'gps_off_title': 'Device GPS is turned off',
    'gps_off_sub': 'Enable Location Services so Galarmy can detect arrivals.',
    'perm_needed_title': 'Location permission needed',
    'perm_needed_sub': 'Allow location access so Galarmy can trigger arrival alarms.',
    'radar_active_title': 'Location Radar Active',
    'radar_active_sub_ready': 'Monitoring enabled zones when you travel.',
    'radar_idle_title': 'Radar Ready',
    'radar_idle_sub': 'Enable a location alarm below to start monitoring.',
    'open_gps_settings': 'Open GPS Settings',
    'enable_permissions': 'Allow Location',
    'empty_title': 'Wake up at the right place',
    'empty_sub':
        'Set a target pin and radius on the map. When you arrive, your phone rings and vibrates until you finish your custom dismissal tasks.',
    'create_first_alarm': 'Create First Location Alarm',
    'dismiss_tap': 'Dismiss: Standard tap',
    'test': 'Test',
    'inside_zone': 'Inside zone',
    'away': 'away',
    'every_day': 'Every day',
    'weekdays': 'Weekdays',
    'weekends': 'Weekends',
    'radius': 'Radius',
    'edit_alarm': 'Edit Location Alarm',
    'new_location_alarm': 'New Location Alarm',
    'delete_alarm': 'Delete alarm',
    'alarm_name': 'Alarm Name',
    'alarm_name_hint': 'e.g., Central Station Stop, Gym, Office',
    'target_location': 'Target Location & Radius',
    'tap_pick_map': 'Tap to pick on map',
    'near_current_loc': 'Near current location',
    'trigger_within': 'Trigger within',
    'dismissal_tasks': 'Dismissal Tasks (Alarmy Missions)',
    'add_task': 'Add Task',
    'no_tasks_hint':
        'No tasks added yet. Tap "Add Task" to require Math, Shake, Typing, or Memory tasks to stop this alarm.',
    'schedule_behavior': 'Schedule & Trigger Behavior',
    'active_days_hint': 'Active days (leave all unselected for every day)',
    'recurring': 'Recurring',
    'once_only': 'Once only',
    'sound_vibration_snooze': 'Sound, Vibration & Snooze',
    'upload_ringtone': 'Upload Your Own Ringtone',
    'custom_ringtone': 'Custom Ringtone',
    'pick_audio_hint': 'Choose an audio file (MP3, WAV, M4A, AAC, OGG)',
    'ringtone_saved': 'Custom ringtone selected',
    'ringtone_error': 'Could not load selected audio file.',
    'gradual_volume': 'Gradual volume fade-in',
    'strong_vibration': 'Strong vibration',
    'allow_snooze': 'Allow snooze',
    'snooze_for': 'Snooze for',
    'strict_mode': 'Strict mode — must finish tasks',
    'minutes': 'min',
    'save_changes': 'Save Changes',
    'create_alarm': 'Create Location Alarm',
    'choose_zone': 'Choose Alarm Zone',
    'use_my_gps': 'Use my GPS',
    'search_hint': 'Search station, address, or landmark...',
    'resolving_address': 'Resolving address...',
    'trigger_radius': 'Trigger radius',
    'confirm_zone': 'Confirm Alarm Zone',
    'gps_fetch_error': 'Could not fetch current GPS location.',
    'configure_task': 'Configure Dismissal Task',
    'try_task': 'Try Task',
    'save_task': 'Save Task',
    'preview': 'Preview',
    'preview_passed': 'Mission preview passed!',
    'difficulty': 'Difficulty',
    'easy': 'Easy',
    'medium': 'Medium',
    'hard': 'Hard',
    'num_problems': 'Number of problems',
    'target_shakes': 'Target shakes',
    'shake_sensitivity': 'Shake sensitivity',
    'light': 'Light',
    'normal': 'Normal',
    'phrases_to_type': 'Phrases to type',
    'custom_phrase_label': 'Custom phrase (optional)',
    'custom_phrase_hint': 'Leave empty for random wake-up phrases',
    'case_sensitive': 'Case sensitive',
    'grid_size': 'Grid size',
    'rounds': 'Rounds',
    'arrived_header': 'ARRIVED AT DESTINATION',
    'task_progress': 'Task',
    'of': 'of',
    'entered_zone': 'You entered your alarm zone!',
    'stop_alarm': 'Stop Alarm',
    'problem': 'Problem',
    'wrong_answer': 'Wrong answer — try again!',
    'check_answer': 'Check Answer',
    'shake_instruction': 'Shake your phone vigorously',
    'shakes_left': 'shakes',
    'shake_meter': 'Shake intensity meter',
    'no_accel': 'No accelerometer detected — tap to shake',
    'sim_shake': 'Debug: Simulate Shake',
    'phrase': 'Phrase',
    'type_hint': 'Type the exact phrase above...',
    'round': 'Round',
    'memorize_tiles': 'Memorize the highlighted tiles...',
    'tap_tiles': 'Tap all remembered tiles',
    'math_title': 'Math Problems',
    'shake_title': 'Shake Phone',
    'typing_title': 'Typing Challenge',
    'memory_title': 'Memory Pattern',
    'sound_classic': 'Classic Siren',
    'sound_digital': 'Digital Pulse',
    'sound_gentle': 'Gentle Chime',
    'appearance': 'Appearance',
    'theme_mode': 'App Theme',
    'theme_system': 'Match Device',
    'theme_light': 'Light',
    'theme_dark': 'Dark',
    'language': 'Language',
    'lang_en': 'English',
    'lang_ar': 'العربية',
    'google_backup': 'Google Account Backup',
    'google_backup_sub': 'Sign in with Google to save and restore your alarms & settings in Google Drive.',
    'sign_in_google': 'Sign in with Google',
    'sign_out': 'Sign out',
    'backup_now': 'Backup Now',
    'restore_backup': 'Restore from Google',
    'auto_sync': 'Auto-sync changes',
    'last_synced': 'Last synced',
    'not_synced': 'Not synced yet',
    'backup_success': 'Alarms & settings saved to your Google Account!',
    'restore_success': 'Restored alarms & settings from Google Drive!',
    'no_backup_found': 'No Galarmy backup found on this Google Account yet.',
    'google_signin_failed': 'Google Sign-In unavailable or cancelled. Make sure OAuth client ID / SHA-1 is configured for this app.',
  };

  static const Map<String, String> _ar = {
    'app_name': 'جالارمي',
    'settings': 'الإعدادات',
    'refresh_gps': 'تحديث الموقع والأذونات',
    'new_alarm': 'منبّه جديد',
    'location_alarms': 'منبّهات الموقع',
    'gps_off_title': 'خدمة الموقع (GPS) متوقفة',
    'gps_off_sub': 'فعّل خدمات الموقع ليتمكن جالارمي من اكتشاف وصولك.',
    'perm_needed_title': 'مطلوب إذن الوصول للموقع',
    'perm_needed_sub': 'اسمح بالوصول للموقع لتشغيل منبّهات الوصول.',
    'radar_active_title': 'رادار الموقع نشط',
    'radar_active_sub_ready': 'يتم مراقبة المناطق المفعّلة أثناء تنقلك.',
    'radar_idle_title': 'الرادار جاهز',
    'radar_idle_sub': 'فعّل أحد منبّهات الموقع بالأسفل لبدء المراقبة.',
    'open_gps_settings': 'فتح إعدادات الموقع',
    'enable_permissions': 'السماح بالموقع',
    'empty_title': 'استيقظ في المكان الصحيح',
    'empty_sub':
        'حدد الموقع ونطاق المسافة على الخريطة. عند وصولك سيرن الهاتف ويهتز حتى تُنهي مهام الإغلاق المخصصة.',
    'create_first_alarm': 'إنشاء أول منبّه موقع',
    'dismiss_tap': 'الإغلاق: ضغطة عادية',
    'test': 'تجربة',
    'inside_zone': 'داخل النطاق',
    'away': 'يبعد',
    'every_day': 'كل يوم',
    'weekdays': 'أيام العمل',
    'weekends': 'عطلة نهاية الأسبوع',
    'radius': 'النطاق',
    'edit_alarm': 'تعديل منبّه الموقع',
    'new_location_alarm': 'منبّه موقع جديد',
    'delete_alarm': 'حذف المنبّه',
    'alarm_name': 'اسم المنبّه',
    'alarm_name_hint': 'مثال: محطة القطار، العمل، المنزل',
    'target_location': 'الموقع المستهدف والنطاق',
    'tap_pick_map': 'اضغط للاختيار من الخريطة',
    'near_current_loc': 'بالقرب من موقعك الحالي',
    'trigger_within': 'التنبيه ضمن نطاق',
    'dismissal_tasks': 'مهام إغلاق المنبّه (مثل Alarmy)',
    'add_task': 'إضافة مهمة',
    'no_tasks_hint':
        'لا توجد مهام بعد. اضغط "إضافة مهمة" لاشتراط حل الرياضيات أو الهز أو الكتابة أو الذاكرة لإيقاف المنبّه.',
    'schedule_behavior': 'الجدول وطريقة التكرار',
    'active_days_hint': 'الأيام النشطة (اتركها فارغة للتفعيل كل يوم)',
    'recurring': 'متكرر',
    'once_only': 'مرة واحدة',
    'sound_vibration_snooze': 'الصوت والاهتزاز والغفوة',
    'upload_ringtone': 'رفع نغمة رنين خاصة بك',
    'custom_ringtone': 'نغمة مخصصة',
    'pick_audio_hint': 'اختر ملف صوتي (MP3, WAV, M4A, AAC, OGG)',
    'ringtone_saved': 'تم اختيار النغمة المخصصة',
    'ringtone_error': 'تعذّر تحميل الملف الصوتي المختار.',
    'gradual_volume': 'رفع الصوت تدريجياً',
    'strong_vibration': 'اهتزاز قوي',
    'allow_snooze': 'السماح بالغفوة',
    'snooze_for': 'غفوة لمدة',
    'strict_mode': 'وضع صارم — يجب إكمال المهام',
    'minutes': 'دقائق',
    'save_changes': 'حفظ التعديلات',
    'create_alarm': 'إنشاء منبّه الموقع',
    'choose_zone': 'تحديد منطقة المنبّه',
    'use_my_gps': 'استخدام موقعي',
    'search_hint': 'ابحث عن محطة أو عنوان أو مكان...',
    'resolving_address': 'جارٍ تحديد العنوان...',
    'trigger_radius': 'نطاق التفعيل',
    'confirm_zone': 'تأكيد منطقة المنبّه',
    'gps_fetch_error': 'تعذّر الحصول على موقع GPS الحالي.',
    'configure_task': 'إعداد مهمة الإغلاق',
    'try_task': 'تجربة المهمة',
    'save_task': 'حفظ المهمة',
    'preview': 'معاينة',
    'preview_passed': 'تم اجتياز المعاينة بنجاح!',
    'difficulty': 'مستوى الصعوبة',
    'easy': 'سهل',
    'medium': 'متوسط',
    'hard': 'صعب',
    'num_problems': 'عدد المسائل',
    'target_shakes': 'عدد الهزّات المطلوبة',
    'shake_sensitivity': 'حساسية الهز',
    'light': 'خفيف',
    'normal': 'عادي',
    'phrases_to_type': 'عدد الجمل للكتابة',
    'custom_phrase_label': 'جملة مخصصة (اختياري)',
    'custom_phrase_hint': 'اتركه فارغاً لاستخدام جمل عشوائية',
    'case_sensitive': 'حساس لحالة الأحرف',
    'grid_size': 'حجم الشبكة',
    'rounds': 'الجولات',
    'arrived_header': 'لقد وصلت إلى الوجهة',
    'task_progress': 'المهمة',
    'of': 'من',
    'entered_zone': 'لقد دخلت نطاق المنبّه!',
    'stop_alarm': 'إيقاف المنبّه',
    'problem': 'مسألة',
    'wrong_answer': 'إجابة خاطئة — حاول مرة أخرى!',
    'check_answer': 'تحقق من الإجابة',
    'shake_instruction': 'هز هاتفك بقوة',
    'shakes_left': 'هزّة',
    'shake_meter': 'مؤشر قوة الهز',
    'no_accel': 'لا يوجد مستشعر حركة — اضغط لمحاكاة الهز',
    'sim_shake': 'تجربة: محاكاة هزّة',
    'phrase': 'الجملة',
    'type_hint': 'اكتب الجملة المطابقة أعلاه...',
    'round': 'الجولة',
    'memorize_tiles': 'احفظ المربعات المضيئة...',
    'tap_tiles': 'اضغط على جميع المربعات الصحيحة',
    'math_title': 'مسائل حسابية',
    'shake_title': 'هز الهاتف',
    'typing_title': 'تحدي الكتابة',
    'memory_title': 'لعبة الذاكرة',
    'sound_classic': 'صفارة كلاسيكية',
    'sound_digital': 'نبض رقمي',
    'sound_gentle': 'رنين هادئ',
    'appearance': 'المظهر',
    'theme_mode': 'مظهر التطبيق',
    'theme_system': 'مطابق للجهاز',
    'theme_light': 'فاتح',
    'theme_dark': 'داكن',
    'language': 'اللغة',
    'lang_en': 'English',
    'lang_ar': 'العربية',
    'google_backup': 'النسخ الاحتياطي عبر حساب Google',
    'google_backup_sub': 'سجّل الدخول بحساب Google لحفظ واستعادة المنبّهات والإعدادات على Google Drive.',
    'sign_in_google': 'تسجيل الدخول بحساب Google',
    'sign_out': 'تسجيل الخروج',
    'backup_now': 'نسخ احتياطي الآن',
    'restore_backup': 'استعادة من Google',
    'auto_sync': 'مزامنة تلقائية عند التعديل',
    'last_synced': 'آخر مزامنة',
    'not_synced': 'لم تتم المزامنة بعد',
    'backup_success': 'تم حفظ المنبّهات والإعدادات في حساب Google!',
    'restore_success': 'تمت استعادة المنبّهات والإعدادات من Google Drive!',
    'no_backup_found': 'لا توجد نسخة احتياطية لجالارمي في هذا الحساب بعد.',
    'google_signin_failed': 'تعذّر تسجيل الدخول بحساب Google. تأكد من إعداد معرف OAuth / SHA-1 للتطبيق.',
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
